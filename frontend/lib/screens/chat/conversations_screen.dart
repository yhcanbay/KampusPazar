import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/conversation_summary.dart';
import '../../models/message.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/count_badge.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import 'chat_screen.dart';
import 'message_bubble.dart';

/// SCR-013: kullanıcının sohbetleri.
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen>
    with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<ConversationSummary>>();

  @override
  Future<void> reload() async => _list.currentState?.reload();

  @override
  Widget build(BuildContext context) {
    final chat = widget.services.chat;
    return PageScaffold.list(
      title: 'Sohbet',
      actions: [
        NotificationBell(services: widget.services, state: widget.state),
      ],
      body: PagedList<ConversationSummary>(
        key: _list,
        load: (_) => chat.fetchConversations(null, null),
        loadAfter: (last) =>
            chat.fetchConversations(last.lastMessageAt, last.id),
        idOf: (conversation) => conversation.id,
        empty: MarginRow.empty(
          child: EmptyView(
            icon: Icons.chat_bubble_outline,
            text: 'Henüz sohbetin yok. İlk başvuruyla birlikte sohbet açılır.',
            actionLabel: 'İlanlara göz at',
            onAction: () => widget.state.selectTab(AppState.listingsTab),
          ),
        ),
        itemBuilder: (context, conversation, index) => _ConversationItem(
          conversation: conversation,
          divider: index > 0,
          now: widget.now,
          onTap: () => openChat(
            context,
            services: widget.services,
            state: widget.state,
            conversationId: conversation.id,
          ),
        ),
      ),
    );
  }
}

/// Bir sohbet: karşı tarafın adı, son mesaj ve okunmamış mesaj sayısı.
class _ConversationItem extends StatelessWidget {
  const _ConversationItem({
    required this.conversation,
    required this.divider,
    required this.now,
    required this.onTap,
  });

  final ConversationSummary conversation;

  /// Önceki satırla arasındaki çizgi.
  final bool divider;
  final Clock now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = conversation.unreadCount;
    final item = Material(
      type: MaterialType.transparency,
      shape: divider
          ? const Border(
              top: BorderSide(color: AppColors.divider, width: AppSize.line),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      conversation.otherName,
                      style: unread > 0
                          ? AppText.item.copyWith(color: AppColors.primary)
                          : AppText.item.copyWith(
                              color: AppColors.text,
                              fontWeight: FontWeight.w400,
                            ),
                    ),
                    Text(
                      _lastMessage,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (unread > 0)
                CountBadge(unread, label: unreadMessagesText(unread)),
            ],
          ),
        ),
      ),
    );
    final date = conversation.lastMessageAt;
    return date == null
        ? MarginRow.empty(child: item)
        : MarginRow(date: date, now: now, child: item);
  }

  String get _lastMessage {
    switch (conversation.lastMessageState) {
      case ConversationSummary.removed:
        return removedMessageText;
      case ConversationSummary.deleted:
        return deletedMessageText;
    }
    final text = (conversation.lastMessageBody ?? '').replaceAll('\n', ' ');
    final isMine =
        conversation.lastMessageMine &&
        conversation.lastMessageKind == MessageKind.text;
    return isMine ? 'Sen: $text' : text;
  }
}
