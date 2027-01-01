import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../models/message.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../services/moderation_service.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import 'chat_bar.dart';
import 'message_bubble.dart';
import 'message_list.dart';
import 'message_source.dart';
import 'system_message_card.dart';

/// SCR-014: itirazı inceleyen moderatörün gördüğü sohbet. Yalnız okunur ve
/// canlı değildir.
class DisputeChatScreen extends StatefulWidget {
  const DisputeChatScreen({
    super.key,
    required this.services,
    required this.booking,
    this.now = DateTime.now,
  });

  final AppServices services;

  /// İtiraz edilen iş; mesajların hangi yanda duracağını tarafları belirler.
  final Booking booking;
  final Clock now;

  @override
  State<DisputeChatScreen> createState() => _DisputeChatScreenState();
}

class _DisputeChatScreenState extends State<DisputeChatScreen>
    implements MessageSource {
  final _list = GlobalKey<MessageListState>();
  bool _hasOlder = false;
  AppException? _error;

  @override
  List<Message> items = [];

  @override
  bool isLoadingOlder = false;

  @override
  bool olderFailed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final page = await _fetch(null);
      if (mounted) setState(() => _add(page));
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_load());
  }

  Future<List<Message>> _fetch(Message? before) => widget.services.moderation
      .fetchDisputeMessages(widget.booking.id, before);

  void _add(List<Message> page) {
    items = [...page.reversed, ...items];
    _hasOlder = page.length == ModerationService.messagePageSize;
  }

  @override
  Future<void> loadOlder() async {
    if (!_hasOlder || isLoadingOlder) return;
    isLoadingOlder = true;
    olderFailed = false;
    _list.currentState?.update();
    try {
      _add(await _fetch(items.first));
    } on AppException {
      olderFailed = true;
    }
    isLoadingOlder = false;
    _list.currentState?.update();
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Sohbet incelemesi',
      body: _error != null
          ? ErrorView(error: _error!, onRetry: _retry)
          : items.isEmpty
          ? const LoadingView()
          : Column(
              children: [
                Expanded(
                  child: MessageList(
                    key: _list,
                    messages: this,
                    now: widget.now,
                    itemBuilder: _item,
                  ),
                ),
                const ChatNoticeBar('Bu sohbeti yalnız okuyabilirsin.'),
              ],
            ),
    );
  }

  Widget _item(Message message) {
    if (message.kind == MessageKind.system) {
      return SystemMessageCard(message: message);
    }
    return MessageBubble(
      message: message,
      isMine: message.senderId == widget.booking.seller.id,
      author: message.senderName!,
      showsAuthor: true,
      text: '${_prefix(message)}${message.body!}',
    );
  }

  static String _prefix(Message message) {
    if (message.removedAt != null) return 'Kaldırıldı: ';
    if (message.deletedAt != null) return 'Silindi: ';
    return '';
  }
}
