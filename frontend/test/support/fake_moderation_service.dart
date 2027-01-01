import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/models/report_group.dart';
import 'package:kampusmentor/models/review.dart';
import 'package:kampusmentor/services/moderation_service.dart';

import 'fake_booking_service.dart';
import 'fake_calls.dart';
import 'fake_listing_service.dart';

Report report({
  String id = 'r1',
  String reporter = 'Can Demir',
  ReportReason reason = ReportReason.spam,
  String? details,
  DateTime? at,
}) => Report(
  id: id,
  reporterName: reporter,
  reason: reason,
  details: details,
  createdAt: at ?? DateTime(2026, 12, 20, 12, 10),
);

ReportGroup reportGroup({
  ReportTarget targetType = ReportTarget.listing,
  String targetId = 'a',
  String title = 'Calculus 1-2 eğitimi veriyorum',
  List<ReportReason> reasons = const [ReportReason.academicDishonesty],
  int count = 1,
  DateTime? at,
}) => ReportGroup(
  targetType: targetType,
  targetId: targetId,
  title: title,
  reasons: reasons,
  count: count,
  firstReportedAt: at ?? DateTime(2026, 12, 20, 12, 10),
);

/// İtiraz edilen örnek iş: yardım alan Elif, yardım eden Selin.
Booking dispute({
  String id = 'a',
  int price = 30,
  int feePercent = 10,
  DateTime? deliveredAt,
  DateTime? statusChangedAt,
}) => booking(
  id: id,
  price: price,
  feePercent: feePercent,
  status: BookingStatus.disputed,
  acceptedAt: DateTime(2026, 12, 19, 12, 40),
  deliveredAt: deliveredAt,
  statusChangedAt: statusChangedAt,
  disputeReason: 'Ders yapılmadı.',
);

/// İtiraz incelemesindeki mesaj. [from] boşsa sistem mesajıdır.
Message disputeMessage(
  String id, {
  String? from = 'selin',
  String? body,
  DateTime? at,
  DateTime? deletedAt,
  DateTime? removedAt,
}) => Message.fromDispute({
  'id': id,
  'sender_id': from,
  'sender_name': switch (from) {
    'selin' => selinOwner.fullName,
    'elif' => elifOwner.fullName,
    _ => null,
  },
  'kind': from == null ? 'system' : 'text',
  'body': body ?? 'Mesaj $id',
  'listing_title': from == null ? 'Calculus 1-2 eğitimi veriyorum' : null,
  'created_at': (at ?? DateTime(2026, 12, 20, 14, 10)).toIso8601String(),
  'deleted_at': deletedAt?.toIso8601String(),
  'removed_at': removedAt?.toIso8601String(),
});

/// Ağa bağlanmayan [ModerationService].
class FakeModerationService with FakeCalls implements ModerationService {
  void Function()? onSuspended;

  @override
  void Function()? get onAccountSuspended => onSuspended;

  List<ReportGroup> openReports = [];
  List<Booking> disputes = [];

  /// İncelenen içeriğin açık şikâyetleri.
  List<Report> reports = [];

  /// Kaldırıldıysa `null`.
  ReportedContent? content = ReportedListing(calculus());
  ReportedAccount account = const ReportedAccount(
    isSuspended: false,
    roles: {'student'},
  );

  /// Yeniden eskiye.
  List<Message> disputeMessages = [];

  /// Karar verilirken, yanıttan önce çalışır.
  void Function()? onResolve;

  @override
  Future<void> createReport(
    ReportTarget targetType,
    String targetId,
    ReportReason reason,
    String details,
  ) => record(
    'createReport',
    '${targetType.name}|$targetId|${reason.name}|$details',
  );

  @override
  Future<List<ReportGroup>> fetchOpenReports() async {
    // Yanıt, isteğin gönderildiği andaki listedir.
    final rows = [...openReports];
    await record('fetchOpenReports');
    return rows;
  }

  @override
  Future<List<Booking>> fetchDisputes() async {
    final rows = [...disputes];
    await record('fetchDisputes');
    return rows;
  }

  @override
  Future<Booking?> fetchDispute(String bookingId) async {
    final row = disputes.where((row) => row.id == bookingId).firstOrNull;
    await record('fetchDispute', bookingId);
    return row;
  }

  @override
  Future<List<Report>> fetchReportsOf(
    ReportTarget targetType,
    String targetId,
  ) async {
    final rows = [...reports];
    await record('fetchReportsOf', '${targetType.name}|$targetId');
    return rows;
  }

  @override
  Future<ReportedContent?> fetchContent(
    ReportTarget targetType,
    String targetId,
    String reportId,
  ) async {
    await record('fetchContent', '${targetType.name}|$targetId|$reportId');
    return content;
  }

  @override
  Future<ReportedMessage> fetchReportedMessage(String reportId) =>
      throw UnimplementedError();

  @override
  Future<ReportedAccount> fetchAccount(String userId) async {
    await record('fetchAccount', userId);
    return account;
  }

  @override
  Future<List<Message>> fetchDisputeMessages(
    String bookingId,
    Message? before,
  ) async {
    final start = before == null
        ? 0
        : disputeMessages.indexWhere((row) => row.id == before.id) + 1;
    await record('fetchDisputeMessages', before?.id ?? '');
    return disputeMessages
        .skip(start)
        .take(ModerationService.messagePageSize)
        .toList();
  }

  @override
  Future<void> resolveReport(String reportId, ReportDecision decision) {
    onResolve?.call();
    return record('resolveReport', '$reportId|${decision.name}');
  }

  @override
  Future<void> resolveDispute(
    String bookingId,
    BookingStatus outcome,
    String note,
  ) {
    onResolve?.call();
    return record('resolveDispute', '$bookingId|${outcome.name}|$note');
  }
}

/// Elif'in Selin hakkındaki değerlendirmesi.
Review review({int rating = 4, String? comment = 'Geç geldi.'}) => Review(
  id: 'review',
  rating: rating,
  comment: comment,
  reviewerId: 'elif',
  reviewerName: 'Elif Aydın',
  createdAt: DateTime(2026, 12, 20, 9),
);
