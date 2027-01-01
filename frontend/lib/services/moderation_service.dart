import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/booking.dart';
import '../models/listing.dart';
import '../models/message.dart';
import '../models/profile.dart';
import '../models/report_group.dart';
import '../models/review.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Şikâyet yazma; moderatör ve adminin incelemeleri ve kararları.
class ModerationService {
  ModerationService(this._client, this._auth);

  /// İtiraz incelemesinde sohbetin bir sayfası.
  static const messagePageSize = 30;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Oturumdaki kullanıcının şikâyetini yazar. [details] boş olabilir. Aynı
  /// içerik hakkındaki şikâyeti açıksa `alreadyExists` hatası verir.
  Future<void> createReport(
    ReportTarget targetType,
    String targetId,
    ReportReason reason,
    String details,
  ) => _guard(
    // Şikâyet eden yazdığını okuyamaz; eklenen satır geri istenmez.
    () => _client.from('reports').insert({
      'reporter_id': _userId,
      'target_type': targetType.name,
      'target_id': targetId,
      'reason': reason.code,
      'details': details.isEmpty ? null : details,
    }),
  );

  /// Açık şikâyetler, içerik başına tek satır; ilk şikâyeti en eski olan üstte.
  Future<List<ReportGroup>> fetchOpenReports() => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>('get_open_reports');
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ReportGroup.fromJson(row),
    ];
  });

  /// Kullanıcının tarafı olmadığı itirazlı işler; itirazı en eski olan üstte.
  Future<List<Booking>> fetchDisputes() => _guard(() async {
    final rows = await _disputes()
        .order('status_changed_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(Booking.fromJson).toList();
  });

  /// İtiraz çözüldüyse `null` döner.
  Future<Booking?> fetchDispute(String bookingId) => _guard(() async {
    final row = await _disputes().eq('id', bookingId).maybeSingle();
    return row == null ? null : Booking.fromJson(row);
  });

  PostgrestFilterBuilder<PostgrestList> _disputes() => _client
      .from('bookings')
      .select(Booking.columns)
      .eq('status', BookingStatus.disputed.name)
      .neq('buyer_id', _userId)
      .neq('seller_id', _userId);

  /// Aynı içeriğin açık şikâyetleri, en eskisi üstte.
  Future<List<Report>> fetchReportsOf(
    ReportTarget targetType,
    String targetId,
  ) => _guard(() async {
    final rows = await _client
        .from('reports')
        .select(Report.columns)
        .eq('target_type', targetType.name)
        .eq('target_id', targetId)
        .eq('status', 'open')
        .order('created_at', ascending: true)
        .order('id', ascending: true);
    return rows.map(Report.fromJson).toList();
  });

  /// Şikâyet edilen içerik; kaldırıldıysa `null`. Mesaj, yalnız açık şikâyetin
  /// kimliğiyle okunur.
  Future<ReportedContent?> fetchContent(
    ReportTarget targetType,
    String targetId,
    String reportId,
  ) => _guard(() async {
    switch (targetType) {
      case ReportTarget.listing:
        final row = await _client
            .from('listings')
            .select(Listing.columns)
            .eq('id', targetId)
            .neq('status', ListingStatus.removed.name)
            .maybeSingle();
        return row == null ? null : ReportedListing(Listing.fromJson(row));
      case ReportTarget.message:
        final message = await fetchReportedMessage(reportId);
        return message.isRemoved ? null : message;
      case ReportTarget.review:
        final row = await _client
            .from('reviews')
            .select(Review.columns)
            .eq('id', targetId)
            .isFilter('removed_at', null)
            .maybeSingle();
        return row == null ? null : ReportedReview(Review.fromJson(row));
      case ReportTarget.user:
        final row = await _client
            .from('profiles')
            .select(Profile.columns)
            .eq('id', targetId)
            .single();
        return ReportedUser(Profile.fromJson(row));
    }
  });

  Future<ReportedMessage> fetchReportedMessage(String reportId) =>
      _guard(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'get_reported_message',
          params: {'p_report_id': reportId},
        );
        return ReportedMessage.fromJson(rows.single as Map<String, dynamic>);
      });

  Future<ReportedAccount> fetchAccount(String userId) => _guard(() async {
    final row = await _client
        .from('profiles')
        .select(ReportedAccount.columns)
        .eq('id', userId)
        .single();
    return ReportedAccount.fromJson(row);
  });

  /// İtirazlı işin iki tarafı arasındaki sohbet, yeniden eskiye. [before]
  /// verilirse ondan eski mesajlar gelir.
  Future<List<Message>> fetchDisputeMessages(
    String bookingId,
    Message? before,
  ) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_dispute_messages',
      params: {
        'p_booking_id': bookingId,
        'p_before': before?.createdAt.toUtc().toIso8601String(),
        'p_before_id': before?.id,
      },
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        Message.fromDispute(row),
    ];
  });

  /// Kararı uygular ve aynı içeriğin bütün açık şikâyetlerini kapatır.
  Future<void> resolveReport(String reportId, ReportDecision decision) =>
      _guard(
        () => _client.rpc<void>(
          'resolve_report',
          params: {'p_report_id': reportId, 'p_decision': decision.code},
        ),
      );

  /// [outcome], [BookingStatus.completed] ya da [BookingStatus.refunded]'dır.
  Future<void> resolveDispute(
    String bookingId,
    BookingStatus outcome,
    String note,
  ) => _guard(
    () => _client.rpc<void>(
      'resolve_dispute',
      params: {'p_id': bookingId, 'p_outcome': outcome.name, 'p_note': note},
    ),
  );

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
