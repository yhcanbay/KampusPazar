import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../widgets/format.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Oturumdaki kullanıcının bildirimleri.
class NotificationService {
  NotificationService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  /// [offset]. satırdan başlayan sayfa, en yeni üstte.
  Future<List<AppNotification>> fetch(int offset) => _guard(() async {
    final rows = await _client
        .from('notifications')
        .select(AppNotification.columns)
        .eq('user_id', _userId)
        .order('created_at')
        // Aynı işlemde yazılan bildirimlerin saati aynıdır.
        .order('id')
        .range(offset, offset + _pageSize - 1);
    final [bookings, conversations, reviews] = await Future.wait([
      _related(rows, 'booking_id', _fetchBookings),
      _related(rows, 'conversation_id', _fetchConversations),
      _related(rows, 'review_id', _fetchReviews),
    ]);
    return [
      for (final row in rows)
        AppNotification.fromJson(
          row,
          subtitle: _subtitle(
            row['type'] as String,
            row['payload'] as Map<String, dynamic>,
            bookings: bookings,
            conversations: conversations,
            reviews: reviews,
          ),
        ),
    ];
  });

  /// Bildirimlerin [key] bilgisindeki kayıtları birden okur ve kimlikleriyle
  /// eşler. Kullanıcının göremediği kayıt gelmez.
  Future<Map<String, Map<String, dynamic>>> _related(
    List<Map<String, dynamic>> rows,
    String key,
    Future<List<Map<String, dynamic>>> Function(List<String> ids) fetch,
  ) async {
    final ids = {
      for (final row in rows)
        if ((row['payload'] as Map<String, dynamic>)[key] case final String id)
          id,
    };
    if (ids.isEmpty) return const {};
    return {
      for (final related in await fetch(ids.toList()))
        related['id'] as String: related,
    };
  }

  Future<List<Map<String, dynamic>>> _fetchBookings(List<String> ids) => _client
      .from('bookings')
      .select(
        'id, listing:listings(title), '
        'applicant:profiles!applicant_id(full_name)',
      )
      .inFilter('id', ids);

  Future<List<Map<String, dynamic>>> _fetchConversations(List<String> ids) =>
      _client
          .from('conversations')
          .select(
            'id, user_a_id, user_a:profiles!user_a_id(full_name), '
            'user_b:profiles!user_b_id(full_name)',
          )
          .inFilter('id', ids);

  Future<List<Map<String, dynamic>>> _fetchReviews(List<String> ids) => _client
      .from('reviews')
      .select('id, reviewer:profiles!reviewer_id(full_name)')
      .inFilter('id', ids);

  String? _subtitle(
    String type,
    Map<String, dynamic> payload, {
    required Map<String, Map<String, dynamic>> bookings,
    required Map<String, Map<String, dynamic>> conversations,
    required Map<String, Map<String, dynamic>> reviews,
  }) {
    switch (type) {
      case 'streak_bonus':
        return '${creditText(payload['amount'] as int)} hesabına geçti';
      case 'new_message':
        final conversation = conversations[payload['conversation_id']];
        if (conversation == null) return null;
        final other = conversation['user_a_id'] == _userId
            ? 'user_b'
            : 'user_a';
        return _field(conversation[other], 'full_name');
      case 'review_received':
        return _field(reviews[payload['review_id']]?['reviewer'], 'full_name');
      default:
        final booking = bookings[payload['booking_id']];
        final title = _field(booking?['listing'], 'title');
        if (type != 'booking_requested' && type != 'booking_withdrawn') {
          return title;
        }
        final applicant = _field(booking?['applicant'], 'full_name');
        return title == null || applicant == null ? null : '$applicant, $title';
    }
  }

  static String? _field(dynamic row, String column) =>
      (row as Map<String, dynamic>?)?[column] as String?;

  Future<int> fetchUnreadCount() => _guard(
    () => _client
        .from('notifications')
        .count()
        .eq('user_id', _userId)
        .isFilter('read_at', null),
  );

  Future<void> markRead(String id) =>
      _guard(() => _markUnreadAsRead().eq('id', id));

  /// Saati [through]'u geçmeyen bütün bildirimleri okundu yapar.
  Future<void> markAllRead(DateTime through) => _guard(
    () => _markUnreadAsRead().lte(
      'created_at',
      // Mikrosaniyesiyle birlikte; veritabanındaki saatle aynı olur.
      through.toUtc().toIso8601String(),
    ),
  );

  PostgrestFilterBuilder<dynamic> _markUnreadAsRead() => _client
      .from('notifications')
      // Postgres 'now'u kendi saatine çevirir; telefonun saati kullanılmaz.
      .update({'read_at': 'now'})
      .eq('user_id', _userId)
      .isFilter('read_at', null);

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
