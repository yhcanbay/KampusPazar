import 'dart:async';

import 'package:flutter/material.dart';

import '../screens/notifications/notifications_screen.dart';
import '../services/app_services.dart';
import '../state/app_state.dart';
import 'count_badge.dart';

/// Bildirimler ekranını açan zil; üzerinde okunmamış bildirimlerin sayısı durur.
class NotificationBell extends StatelessWidget {
  const NotificationBell({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  void _open(BuildContext context) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(services: services, state: state),
      ),
    ).whenComplete(state.refreshCounters),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final unread = state.unreadNotifications;
        return IconButton(
          onPressed: () => _open(context),
          tooltip: unread == 0
              ? 'Bildirimler'
              : 'Bildirimler, $unread okunmamış',
          // Sayıyı düğmenin adı söyler.
          icon: ExcludeSemantics(
            child: CountBadge.over(
              unread,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
        );
      },
    );
  }
}
