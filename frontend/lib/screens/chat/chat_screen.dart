import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/message.dart';
import '../../models/report_group.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../services/block_service.dart';
import '../../services/chat_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/more_menu.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/text_validation.dart';
import '../bookings/booking_detail_screen.dart';
import '../moderation/block_actions.dart';
import '../moderation/report_sheet.dart';
import '../profile/user_profile_screen.dart';
import 'chat_bar.dart';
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
      unawaited(state.refreshCounters());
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

  /// Taraflardan biri ötekini engelledi mi? Engelliyse sohbete yazılamaz.
  bool _isBlocked = false;

  /// Engeli oturumdaki kullanıcı mı koydu? İki taraf da koymuş olabilir.
  bool _isBlockedByMe = false;
  bool _unblocking = false;

  /// Engel her okunduğunda ve değiştiğinde artar; eski yanıtlar böylece atılır.
  int _blockVersion = 0;

  /// Engel denetiminin yapıldığı son mesaj.
  String? _checkedId;

  /// Karşı taraf, engel ve ilk mesajlar okundu mu?
  bool _loaded = false;
  AppException? _error;

  /// Üstünde başka ekran var mı?
  bool _isCovered = false;

  /// Okundu işaretlenen son mesaj.
  String? _readId;
  bool _marking = false;

  ChatService get _chat => widget.services.chat;
  BlockService get _blocks => widget.services.blocks;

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
    _lifecycle = AppLifecycleListener(onResume: _onResume);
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
      await Future.wait([
        _loadHeader().then((_) => _loadBlock()),
        _messages.load(),
      ]);
      if (!mounted) return;
      setState(() => _loaded = true);
      _checkedId = _messages.readThrough;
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
    final version = ++_blockVersion;
    final [isBlocked, isBlockedByMe] = await Future.wait([
      _chat.isBlocked(widget.conversationId),
      _blocks.isBlockedByMe(_header!.otherUserId),
    ]);
    if (version == _blockVersion) _setBlock(isBlocked, byMe: isBlockedByMe);
  }

  void _setBlock(bool isBlocked, {required bool byMe}) {
    _blockVersion++;
    if (!mounted) return;
    setState(() {
      _isBlocked = isBlocked;
      _isBlockedByMe = byMe;
    });
  }

  /// Engeli yeniden okur. Okunamazsa ekran değişmez; engeli sunucu da denetler.
  Future<void> _refreshBlock() async {
    try {
      await _loadBlock();
    } on AppException {
      return;
    }
  }

  Future<void> _block() async {
    if (await blockUser(context, _blocks, _header!.otherUserId)) {
      _setBlock(true, byMe: true);
    }
  }

  Future<void> _unblock() async {
    if (_unblocking) return;
    setState(() => _unblocking = true);
    if (await unblockUser(context, _blocks, _header!.otherUserId)) {
      try {
        // Öteki taraf da engellemiş olabilir.
        await _loadBlock();
      } on AppException {
        // Okunamazsa alan açılır; engel sürüyorsa sunucu mesajı reddeder.
        _setBlock(false, byMe: false);
      }
    }
    if (mounted) setState(() => _unblocking = false);
  }

  void _onResume() {
    unawaited(_messages.sync());
    if (_loaded) unawaited(_refreshBlock());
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
    final newest = _messages.readThrough;
    if (newest == null || newest == _checkedId) return;
    _checkedId = newest;
    // Kapalı sohbete mesaj geldiyse engel kalkmış olabilir.
    if (_isBlocked) unawaited(_refreshBlock());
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
    unawaited(widget.state.refreshCounters());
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
    UserProfileScreen(
      services: widget.services,
      state: widget.state,
      userId: _header!.otherUserId,
    ),
  );

  void _report(ReportTarget targetType, String targetId) => showReportSheet(
    context,
    widget.services.moderation,
    targetType,
    targetId,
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
      actions: [
        if (_header case final header?)
          MoreMenu({
            'Şikâyet et': () => _report(ReportTarget.user, header.otherUserId),
            if (_loaded)
              if (_isBlockedByMe)
                'Engeli kaldır': _unblock
              else
                'Engelle': _block,
          }),
      ],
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
                    now: widget.now,
                    itemBuilder: _item,
                  ),
                ),
                _bottomBar(),
              ],
            ),
    );
  }

  Widget _item(Message message) => message.kind == MessageKind.system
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
      : _bubble(message);

  Widget _bubble(Message message) {
    final isMine = message.senderId == _messages.userId;
    return MessageBubble(
      message: message,
      isMine: isMine,
      author: isMine ? 'Sen' : _header!.otherName,
      onLongPress: message.hasText && message.sendState == MessageSendState.sent
          ? () => isMine
                ? _delete(message)
                : _report(ReportTarget.message, message.id)
          : null,
      onRetry: message.sendState == MessageSendState.failed
          ? () => _messages.retry(message)
          : null,
    );
  }

  /// Yazma çubuğu; engel varsa yerinde nedeni.
  Widget _bottomBar() {
    if (_isBlocked) {
      return ChatNoticeBar(
        'Bu sohbete mesaj yazılamıyor.',
        action: _isBlockedByMe
            ? SecondaryButton(
                label: 'Engeli kaldır',
                onPressed: _unblocking ? null : _unblock,
              )
            : null,
      );
    }
    return ChatBar(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.xl,
          chatBarPadding,
          AppSpace.md,
          chatBarPadding,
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
                onPressed: codePointLength(value.text) == 0 ? null : _send,
                tooltip: 'Gönder',
                icon: const Icon(Icons.send),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
