import '../widgets/format.dart';
import 'department.dart';
import 'university.dart';

/// Kullanıcının herkese açık profil bilgisi.
class Profile {
  const Profile({
    required this.id,
    required this.fullName,
    required this.university,
    required this.department,
    required this.classYear,
    required this.bio,
    required this.avatarUrl,
    required this.ratingAvg,
    required this.ratingCount,
    required this.currentStreak,
    required this.lastPlayDate,
    required this.signupBonusGiven,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    university: University.fromJson(json['university'] as Map<String, dynamic>),
    department: Department.fromJson(json['department'] as Map<String, dynamic>),
    classYear: json['class_year'] as int,
    bio: json['bio'] as String?,
    avatarUrl: json['avatar_url'] as String?,
    ratingAvg: (json['rating_avg'] as num?)?.toDouble() ?? 0,
    ratingCount: json['rating_count'] as int,
    currentStreak: json['current_streak'] as int,
    lastPlayDate: json['last_play_date'] as String?,
    signupBonusGiven: json['signup_bonus_given'] as bool,
  );

  /// [Profile.fromJson]'ın beklediği sütunlar.
  static const columns =
      'id, full_name, class_year, bio, avatar_url, rating_avg, rating_count, '
      'current_streak, last_play_date, signup_bonus_given, '
      'university:universities(id, name, email_domain), '
      'department:departments(id, name)';

  final String id;
  final String fullName;
  final University university;
  final Department department;

  /// 1–5 sınıf, 6 yüksek lisans ya da diğer.
  final int classYear;
  final String? bio;

  /// Supabase Storage dosya yolu.
  final String? avatarUrl;

  /// Hiç değerlendirme yoksa ([ratingCount] 0 ise) 0'dır.
  final double ratingAvg;
  final int ratingCount;
  final int currentStreak;

  /// En son kazanılan bulmacanın günü, `YYYY-AA-GG`.
  final String? lastPlayDate;
  final bool signupBonusGiven;

  /// Süren seri. Dün ve bugün bulmaca kazanılmadıysa seri bozulmuştur ve 0'dır.
  int activeStreak({Clock now = DateTime.now}) {
    final yesterday = turkeyToday(
      now: () => now().subtract(const Duration(days: 1)),
    );
    final played = lastPlayDate;
    return played == null || played.compareTo(yesterday) < 0
        ? 0
        : currentStreak;
  }

  /// Seri bugün mü tamamlandı? Tamamlanınca sayaç sıfırlanır.
  bool streakCompletedToday({Clock now = DateTime.now}) =>
      currentStreak == 0 && lastPlayDate == turkeyToday(now: now);
}
