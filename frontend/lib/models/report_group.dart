import 'listing.dart';
import 'profile.dart';
import 'review.dart';

/// Şikâyet edilebilenler. Adlar veritabanındakiyle aynıdır.
enum ReportTarget {
  listing('İlan'),
  message('Mesaj'),
  review('Değerlendirme'),
  user('Kullanıcı');

  const ReportTarget(this.label);

  /// Ekrandaki adı.
  final String label;
}

/// Şikâyetin nedeni; penceredeki sırayla.
enum ReportReason {
  spam('spam', 'Spam ya da reklam'),
  abuse('abuse', 'Hakaret ya da uygunsuz içerik'),
  fraud('fraud', 'Dolandırıcılık ya da yanıltıcı bilgi'),
  academicDishonesty('academic_dishonesty', 'Akademik dürüstlüğe aykırı'),

  /// Ayrıntısı zorunludur.
  other('other', 'Diğer');

  const ReportReason(this.code, this.label);

  /// Veritabanındaki adı.
  final String code;

  /// Ekrandaki adı.
  final String label;

  static ReportReason byCode(String code) =>
      values.singleWhere((reason) => reason.code == code);
}

/// Moderatörün şikâyet hakkındaki kararı.
enum ReportDecision {
  removeContent('remove_content'),

  /// İçeriği kaldırır ve sahibini askıya alır.
  removeAndSuspend('remove_and_suspend'),

  /// Yalnız kullanıcı şikâyetinde.
  suspend('suspend'),

  /// Şikâyeti reddeder.
  dismiss('dismiss'),

  /// İçeriği kalkmış ya da hesabı zaten askıda olan şikâyeti kapatır.
  close('close');

  const ReportDecision(this.code);

  /// Veritabanındaki adı.
  final String code;
}

/// Aynı içerik hakkındaki açık şikâyetler; listenin bir satırı.
class ReportGroup {
  const ReportGroup({
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.reasons,
    required this.count,
    required this.firstReportedAt,
  });

  factory ReportGroup.fromJson(Map<String, dynamic> json) => ReportGroup(
    targetType: ReportTarget.values.byName(json['target_type'] as String),
    targetId: json['target_id'] as String,
    title: json['title'] as String,
    reasons: [
      for (final code in (json['reasons'] as List<dynamic>).cast<String>())
        ReportReason.byCode(code),
    ],
    count: json['report_count'] as int,
    firstReportedAt: DateTime.parse(json['first_reported_at'] as String),
  );

  final ReportTarget targetType;
  final String targetId;

  /// İlanın başlığı; mesaj ve değerlendirmede yazanın, kullanıcıda kendi adı.
  final String title;

  /// Yazıldıkları sırayla, yinelenmeden.
  final List<ReportReason> reasons;
  final int count;
  final DateTime firstReportedAt;
}

/// Tek bir şikâyet.
class Report {
  const Report({
    required this.id,
    required this.reporterName,
    required this.reason,
    required this.details,
    required this.createdAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) => Report(
    id: json['id'] as String,
    reporterName:
        (json['reporter'] as Map<String, dynamic>)['full_name'] as String,
    reason: ReportReason.byCode(json['reason'] as String),
    details: json['details'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
  );

  /// [Report.fromJson]'ın beklediği sütunlar.
  static const columns =
      'id, reason, details, created_at, '
      'reporter:profiles!reporter_id(full_name)';

  final String id;
  final String reporterName;
  final ReportReason reason;
  final String? details;
  final DateTime createdAt;
}

/// Şikâyet edilen içerik ve sorumlusu.
sealed class ReportedContent {
  const ReportedContent();

  /// İçeriğin sahibi; askı kararı ona uygulanır.
  String get authorId;
  String get authorName;
}

class ReportedListing extends ReportedContent {
  const ReportedListing(this.listing);

  final Listing listing;

  @override
  String get authorId => listing.ownerId;

  @override
  String get authorName => listing.owner.fullName;
}

class ReportedMessage extends ReportedContent {
  const ReportedMessage({
    required this.authorId,
    required this.authorName,
    required this.body,
    required this.isRemoved,
  });

  factory ReportedMessage.fromJson(Map<String, dynamic> json) =>
      ReportedMessage(
        authorId: json['sender_id'] as String,
        authorName: json['sender_name'] as String,
        body: json['body'] as String,
        isRemoved: json['removed_at'] != null,
      );

  @override
  final String authorId;

  @override
  final String authorName;

  /// Gönderen silmiş olsa da mesajın metni.
  final String body;

  /// Moderatör kaldırdı mı?
  final bool isRemoved;
}

class ReportedReview extends ReportedContent {
  const ReportedReview(this.review);

  final Review review;

  @override
  String get authorId => review.reviewerId;

  @override
  String get authorName => review.reviewerName;
}

class ReportedUser extends ReportedContent {
  const ReportedUser(this.profile);

  final Profile profile;

  @override
  String get authorId => profile.id;

  @override
  String get authorName => profile.fullName;
}

/// Şikâyet edilen kişinin hesabı; askı seçeneğini belirler.
class ReportedAccount {
  const ReportedAccount({required this.isSuspended, required this.roles});

  factory ReportedAccount.fromJson(Map<String, dynamic> json) =>
      ReportedAccount(
        isSuspended: json['status'] == 'suspended',
        roles: {
          for (final row
              in (json['user_roles'] as List<dynamic>)
                  .cast<Map<String, dynamic>>())
            (row['role'] as Map<String, dynamic>)['code'] as String,
        },
      );

  /// [ReportedAccount.fromJson]'ın beklediği sütunlar.
  static const columns = 'status, user_roles!user_id(role:roles(code))';

  final bool isSuspended;

  /// Rol kodları.
  final Set<String> roles;
}
