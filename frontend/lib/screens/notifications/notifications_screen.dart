import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/app_notification.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import '../bookings/booking_detail_screen.dart';
import '../chat/chat_screen.dart';
import '../games/games_screen.dart';
import '../profile/user_profile_screen.dart';

/// SCR-022: kullanıcının bildirimleri.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen>
    with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<AppNotification>>();

  /// Dokunulan bildirimler. Okundu bilgisi arkada gönderilir; satır onu
  /// beklemeden okunmuş görünür.
  final _opened = <String>{};

  /// Listedeki en yeni bildirimin saati; liste boşsa ya da gelmediyse `null`.
  DateTime? _newest;

  /// Gönderilen ilk sayfa isteklerinin sayısı; [_newest] yalnız sonuncusundan
  /// alınır.
  int _requests = 0;
  bool _markingAll = false;

  @override
  Future<void> reload() async => _list.currentState?.reload();

  Future<List<AppNotification>> _load(int offset) async {
    final notifications = widget.services.notifications;
    if (offset > 0) return notifications.fetch(offset);

    final request = ++_requests;
    unawaited(widget.state.refreshCounters());
    final page = await notifications.fetch(0);
    if (mounted && request == _requests) {
      setState(() => _newest = page.firstOrNull?.createdAt);
    }
    return page;
  }

  Future<void> _markAllRead(DateTime through) async {
    setState(() => _markingAll = true);
    try {
      await widget.services.notifications.markAllRead(through);
      await Future.wait([reload(), widget.state.refreshCounters()]);
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  void _open(AppNotification notification) {
    final payload = notification.payload;
    final services = widget.services;
    final state = widget.state;
    // Sohbetin bildirimini, okunan mesajlar okundu yapar.
    if (notification.type == 'new_message') {
      openChat(
        context,
        services: services,
        state: state,
        conversationId: payload['conversation_id']! as String,
      );
      return;
    }
    if (!_isRead(notification)) unawaited(_markRead(notification.id));
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => switch (notification.type) {
            'review_received' => UserProfileScreen(
              services: services,
              state: state,
              userId: state.profile!.id,
            ),
            'streak_bonus' => GamesScreen(services: services, state: state),
            _ => BookingDetailScreen(
              services: services,
              state: state,
              bookingId: payload['booking_id']! as String,
            ),
          },
        ),
      ),
    );
  }

  Future<void> _markRead(String id) async {
    setState(() => _opened.add(id));
    try {
      await widget.services.notifications.markRead(id);
      await widget.state.refreshCounters();
    } on AppException {
      if (mounted) setState(() => _opened.remove(id));
    }
  }

  bool _isRead(AppNotification notification) =>
      notification.readAt != null || _opened.contains(notification.id);

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Bildirimler',
      actions: [
        ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) {
            final newest = _newest;
            final isEnabled =
                newest != null &&
                !_markingAll &&
                widget.state.unreadNotifications > 0;
            return IconButton(
              onPressed: isEnabled ? () => _markAllRead(newest) : null,
              tooltip: 'Hepsini okundu işaretle',
              icon: const Icon(Icons.done_all),
            );
          },
        ),
      ],
      body: PagedList<AppNotification>(
        key: _list,
        load: _load,
        idOf: (notification) => notification.id,
        empty: const MarginRow.empty(
          child: EmptyView(
            icon: Icons.notifications_none,
            text: 'Henüz bildirimin yok.',
          ),
        ),
        itemBuilder: (context, notification, index) => _NotificationItem(
          notification: notification,
          isRead: _isRead(notification),
          divider: index > 0,
          now: widget.now,
          onTap: () => _open(notification),
        ),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  const _NotificationItem({
    required this.notification,
    required this.isRead,
    required this.divider,
    required this.now,
    required this.onTap,
  });

  final AppNotification notification;
  final bool isRead;

  /// Önceki satırla arasındaki çizgi.
  final bool divider;
  final Clock now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = notification.title;
    final subtitle = notification.subtitle;
    final name = [title, ?subtitle].join(', ');
    return MarginRow(
      date: notification.createdAt,
      now: now,
      child: Semantics(
        container: true,
        button: true,
        label: isRead ? name : 'Okunmamış: $name',
        onTap: onTap,
        excludeSemantics: true,
        child: ListItem(
          title: title,
          titleStyle: isRead
              ? AppText.item.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w400,
                )
              : null,
          lines: [?subtitle],
          divider: divider,
          onTap: onTap,
        ),
      ),
    );
  }
}
