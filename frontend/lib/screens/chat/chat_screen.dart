import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/message.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../services/chat_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/text_validation.dart';
import '../bookings/booking_detail_screen.dart';
import '../profile/user_profile_screen.dart';
import 'chat_messages.dart';
import 'message_bubble.dart';
import 'message_list.dart';
import 'system_message_card.dart';

/// Açık sohbet ekranları; kimlikleri sohbetinkidir.
final _openChats = <String, Route<void>>{};

/// Sohbeti açar. Aynı sohbet altta açıksa üstündeki ekranları kapatıp ona
/// döner.
void openChat(
  BuildContext context, {
  required AppServices services,
  required AppState state,
  required String conversationId,
}) {
  final open = _openChats[conversationId];
  if (open != null && open.isActive) {
    Navigator.popUntil(context, (route) => route == open);
    return;
  }
  final route = MaterialPageRoute<void>(
    builder: (_) => ChatScreen(
      services: services,
      state: state,
      conversationId: conversationId,
    ),
  );
  _openChats[conversationId] = route;
  unawaited(
    Navigator.push(context, route).whenComplete(() {
      if (_openChats[conversationId] == route) {
        _openChats.remove(conversationId);
      }
      return state.refreshUnreadMessages();
    }),
  );
}

/// SCR-014: iki kullanıcının sohbeti. [openChat] ile açılır.
class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.services,
    required this.state,
    required this.conversationId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final String conversationId;
  final Clock now;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with ReloadOnReturn {
  static const _maxLength = 2000;

  final _list = GlobalKey<MessageListState>();
  final _text = TextEditingController();
  final _limit = CodePointLimitFormatter(_maxLength);
  late final AppLifecycleListener _lifecycle;
  late final ChatMessages _messages;

  ConversationHeader? _header;
  bool _isBlocked = false;

  /// Karşı taraf, engel ve ilk mesajlar okundu mu?
  bool _loaded = false;
  AppException? _error;

  /// Üstünde başka ekran var mı?
  bool _isCovered = false;

  /// Okundu işaretlenen son mesaj.
  String? _readId;
  bool _marking = false;

  ChatService get _chat => widget.services.chat;

  @override
  void initState() {
    super.initState();
    _messages = ChatMessages(
      chat: _chat,
      auth: widget.services.auth,
      conversationId: widget.conversationId,
      userId: widget.state.profile!.id,
      onChanged: _onMessagesChanged,
      onForbidden: _refreshBlock,
      now: widget.now,
    );
    _lifecycle = AppLifecycleListener(onResume: _messages.sync);
    unawaited(_load());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _messages.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await Future.wait([_loadHeader(), _loadBlock(), _messages.load()]);
      if (!mounted) return;
      setState(() => _loaded = true);
      _markReadAfterFrame();
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _loadHeader() async {
    final header = await _chat.fetchHeader(widget.conversationId);
    if (mounted) setState(() => _header = header);
  }

  Future<void> _loadBlock() async {
    final isBlocked = await _chat.isBlocked(widget.conversationId);
    if (mounted) setState(() => _isBlocked = isBlocked);
  }

  /// Engeli yeniden okur. Okunamazsa ekran değişmez; engeli sunucu da denetler.
  Future<void> _refreshBlock() async {
    try {
      await _loadBlock();
    } on AppException {
      return;
    }
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_load());
  }

  @override
  void didPushNext() => _isCovered = true;

  @override
  void didPopNext() {
    _isCovered = false;
    super.didPopNext();
  }

  /// Mesajlar canlı geldiği için geri dönünce yeniden okunmaz.
  @override
  Future<void> reload() async {
    if (!_loaded) return;
    unawaited(_markRead());
    await _refreshBlock();
  }

  void _onMessagesChanged() {
    if (!_loaded) return;
    _list.currentState?.update();
    _markReadAfterFrame();
  }

  void _markReadAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  /// Ekrandaki mesajları okundu yapar. Başaramazsa sonraki değişiklikte yeniden
  /// denenir.
  Future<void> _markRead() async {
    final id = _messages.readThrough;
    if (!mounted || _isCovered || !_isAppOpen) return;
    if (_marking || id == null || id == _readId) return;
    _marking = true;
    try {
      await _chat.markRead(widget.conversationId, id);
      _readId = id;
    } on AppException {
      return;
    } finally {
      _marking = false;
    }
    unawaited(widget.state.refreshUnreadMessages());
    // Bu sırada yeni mesaj gelmiş olabilir.
    unawaited(_markRead());
  }

  bool get _isAppOpen => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed => true,
    _ => false,
  };

  void _open(Widget screen) {
    // Geri dönünce klavye kendiliğinden açılmasın.
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
    );
  }

  void _openProfile() => _open(
    UserProfileScreen(services: widget.services, userId: _header!.otherUserId),
  );

  void _send() {
    _messages.send(trimAsciiSpace(_text.text));
    _text.clear();
    _list.currentState?.update(toEnd: true);
  }

  Future<void> _delete(Message message) async {
    final confirmed = await confirmAction(
      context,
      question: 'Mesaj silinsin mi?',
      detail: 'Mesaj iki tarafta da silinir.',
      confirmLabel: 'Sil',
    );
    if (!confirmed) return;
    try {
      await _messages.delete(message);
    } on AppException catch (error) {
      if (!mounted) return;
      showError(context, error);
      if (error.code == AppErrorCode.stateChanged) unawaited(_messages.sync());
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: _header?.otherName ?? 'Sohbet',
      onTitleTap: _header == null ? null : _openProfile,
      body: _error != null
          ? ErrorView(error: _error!, onRetry: _retry)
          : !_loaded
          ? const LoadingView()
          : Column(
              children: [
                Expanded(
                  child: MessageList(
                    key: _list,
                    messages: _messages,
                    itemBuilder: _item,
                  ),
                ),
                _bottomBar(),
              ],
            ),
    );
  }

  /// Mesaj ve, günün ilk mesajıysa, üstünde günü.
  Widget _item(BuildContext context, Message message, Message? older) {
    final now = widget.now();
    final day = dayText(message.createdAt, now: () => now);
    final startsDay =
        older == null || dayText(older.createdAt, now: () => now) != day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (startsDay)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 12),
            child: Semantics(
              header: true,
              child: Text(
                day,
                textAlign: TextAlign.center,
                style: AppText.note.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ),
        message.kind == MessageKind.system
            ? SystemMessageCard(
                message: message,
                onTap: () => _open(
                  BookingDetailScreen(
                    services: widget.services,
                    state: widget.state,
                    bookingId: message.bookingId!,
                  ),
                ),
              )
            : _bubble(message),
      ],
    );
  }

  Widget _bubble(Message message) {
    final isMine = message.senderId == _messages.userId;
    return MessageBubble(
      message: message,
      isMine: isMine,
      author: isMine ? 'Sen' : _header!.otherName,
      onLongPress:
          isMine &&
              message.hasText &&
              message.sendState == MessageSendState.sent
          ? () => _delete(message)
          : null,
      onRetry: message.sendState == MessageSendState.failed
          ? () => _messages.retry(message)
          : null,
    );
  }

  /// Yazma çubuğu; engel varsa yerinde nedeni.
  Widget _bottomBar() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.navBorder, width: AppSize.line),
        ),
      ),
      child: SafeArea(
        top: false,
        child: _isBlocked
            ? Padding(
                padding: const EdgeInsets.all(AppSpace.xl),
                child: Text(
                  'Bu sohbete mesaj yazılamıyor.',
                  style: AppText.body.copyWith(color: AppColors.text),
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.xl,
                  10,
                  AppSpace.md,
                  10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpace.sm,
                  children: [
                    Expanded(
                      child: AppInput(
                        controller: _text,
                        hint: 'Mesaj yaz',
                        inputFormatters: [_limit],
                        minLines: 1,
                        maxLines: 5,
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: _text,
                      builder: (context, value, _) => IconButton(
                        onPressed: codePointLength(value.text) == 0
                            ? null
                            : _send,
                        tooltip: 'Gönder',
                        style: IconButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          disabledForegroundColor: AppColors.primary.withValues(
                            alpha: 0.4,
                          ),
                        ),
                        icon: const Icon(Icons.send),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
