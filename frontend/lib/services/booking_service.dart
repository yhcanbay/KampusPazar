import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking.dart';
import '../models/listing.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Oturumdaki kullanıcının tarafı olduğu rezervasyonlar.
class BookingService {
  BookingService(this._client, this._auth);

  static const _pageSize = 20;

  /// [Booking.fromJson]'ın beklediği sütunlar. `my_review`, sorguda yazanıyla
  /// süzülür.
  static const _columns =
      'id, listing_id, price_snapshot, fee_percent_snapshot, status, note, '
      'created_at, status_changed_at, accepted_at, delivered_at, '
      'completed_at, cancelled_at, dispute_reason, '
      'listing:listings(title, type, owner_id, capacity), '
      'applicant:profiles!applicant_id(${ListingOwner.columns}), '
      'buyer:profiles!buyer_id(${ListingOwner.columns}), '
      'seller:profiles!seller_id(${ListingOwner.columns}), '
      'escrow:escrows(amount, fee_amount, status, resolution_note), '
      'my_review:reviews(id, rating, comment, created_at, '
      'reviewer:profiles!reviewer_id(full_name))';

  final SupabaseClient _client;
  final AuthService _auth;

  /// Süren işlerin hepsi; durumu en son değişen üstte.
  Future<List<Booking>> fetchOngoing() => _guard(() async {
    final rows = await _mine(BookingStatus.open)
        .order('status_changed_at')
        .order('id');
    return rows.map(_booking).toList();
  });

  /// Biten işlerin [offset]. satırdan başlayan sayfası; en son biten üstte.
  Future<List<Booking>> fetchPast(int offset) => _guard(() async {
    final rows = await _mine(BookingStatus.closed)
        .order('status_changed_at')
        .order('id')
        .range(offset, offset + _pageSize - 1);
    return rows.map(_booking).toList();
  });

  /// Kullanıcı rezervasyonun tarafı değilse `null` döner.
  Future<Booking?> fetchBooking(String id) => _guard(() async {
    final row = await _mine(BookingStatus.values).eq('id', id).maybeSingle();
    return row == null ? null : _booking(row);
  });

  /// Kullanıcının tarafı olduğu, durumu [statuses]'tan biri olan rezervasyonlar.
  PostgrestFilterBuilder<PostgrestList> _mine(List<BookingStatus> statuses) =>
      _client
          .from('bookings')
          .select(_columns)
          // Moderatör ve admin başkalarının itirazlı işini de okuyabilir; bu
          // ekranlarda yalnız kendisininkiler var.
          .or('buyer_id.eq.$_userId,seller_id.eq.$_userId')
          .inFilter('status', [for (final status in statuses) status.name])
          .eq('my_review.reviewer_id', _userId);

  /// Kullanıcının bir işte en çok bir değerlendirmesi olur; liste tek nesneye
  /// indirilir.
  Booking _booking(Map<String, dynamic> row) => Booking.fromJson({
    ...row,
    'my_review': (row['my_review'] as List<dynamic>).firstOrNull,
  });

  /// İlana başvurur ve rezervasyonun kimliğini döner. [price], başvuranın
  /// ekranda gördüğü kredidir; ilanınki değiştiyse `priceChanged` hatası verir.
  /// [note] boş olabilir.
  Future<String> apply(String listingId, int price, String note) => _guard(
    () => _client.rpc<String>(
      'apply_booking',
      params: {'p_listing_id': listingId, 'p_price': price, 'p_note': note},
    ),
  );

  Future<void> accept(String id) => _call('accept_booking', id);

  Future<void> reject(String id) => _call('reject_booking', id);

  /// Kabulden önce başvuran vazgeçer, kabulden sonra yardım eden iptal eder.
  Future<void> cancel(String id) => _call('cancel_booking', id);

  Future<void> markDelivered(String id) => _call('mark_delivered', id);

  Future<void> confirmReceived(String id) => _call('confirm_received', id);

  Future<void> openDispute(String id, String reason) =>
      _call('open_dispute', id, {'p_reason': reason});

  /// Tamamlanan işin karşı tarafını değerlendirir. [comment] boş olabilir. Daha
  /// önce değerlendirildiyse `alreadyExists` hatası verir.
  Future<void> addReview(
    String bookingId,
    String revieweeId,
    int rating,
    String comment,
  ) => _guard(
    () => _client.from('reviews').insert({
      'booking_id': bookingId,
      'reviewer_id': _userId,
      'reviewee_id': revieweeId,
      'rating': rating,
      'comment': comment.isEmpty ? null : comment,
    }),
  );

  Future<void> _call(
    String function,
    String id, [
    Map<String, Object> params = const {},
  ]) => _guard(
    () => _client.rpc<void>(function, params: {'p_id': id, ...params}),
  );

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
