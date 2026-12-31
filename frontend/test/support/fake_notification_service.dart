import 'package:kampusmentor/models/app_notification.dart';
import 'package:kampusmentor/services/notification_service.dart';

import 'fake_calls.dart';

AppNotification notification(
  String id,
  String type, {
  Map<String, Object?> payload = const {'booking_id': 'b1'},
  String? subtitle = 'Calculus 1-2 eğitimi veriyorum',
  DateTime? at,
  bool read = false,
}) {
  final createdAt = at ?? DateTime(2026, 12, 20, 12, 10);
  return AppNotification(
    id: id,
    type: type,
    payload: payload,
    readAt: read ? createdAt : null,
    createdAt: createdAt,
    subtitle: subtitle,
  );
}

/// Selin'in mesajının bildirimi.
AppNotification messageNotification({
  String id = 'n-message',
  DateTime? at,
  bool read = false,
}) => notification(
  id,
  'new_message',
  payload: const {'conversation_id': 'c1'},
  subtitle: 'Selin Koç',
  at: at ?? DateTime(2026, 12, 20, 14, 30),
  read: read,
);

/// Ağa bağlanmayan [NotificationService]. Bildirimleri bellekte tutar.
class FakeNotificationService with FakeCalls implements NotificationService {
  /// En yeni bildirim başta.
  List<AppNotification> stored = [];

  void _read(bool Function(AppNotification notification) test) => stored = [
    for (final other in stored)
      other.readAt == null && test(other)
          ? AppNotification(
              id: other.id,
              type: other.type,
              payload: other.payload,
              readAt: DateTime(2026, 12, 20, 14, 31),
              createdAt: other.createdAt,
              subtitle: other.subtitle,
            )
          : other,
  ];

  /// Sohbette okunmamış mesaj kalmayınca sunucu, bildirimini okundu yapar.
  void readConversation(String id) =>
      _read((other) => other.payload['conversation_id'] == id);

  @override
  Future<List<AppNotification>> fetch(int offset) async {
    // Yanıt, isteğin gönderildiği andaki listedir.
    final page = stored.skip(offset).take(20).toList();
    await record('fetch', '$offset');
    return page;
  }

  @override
  Future<int> fetchUnreadCount() async {
    final count = stored.where((other) => other.readAt == null).length;
    await record('fetchUnreadCount');
    return count;
  }

  @override
  Future<void> markRead(String id) async {
    await record('markRead', id);
    _read((other) => other.id == id);
  }

  @override
  Future<void> markAllRead(DateTime through) async {
    await record('markAllRead');
    _read((other) => !other.createdAt.isAfter(through));
  }
}
