/// Kullanıcılar ekranındaki bir hesap.
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.departmentName,
    required this.classYear,
    required this.universityName,
    required this.avatarUrl,
    required this.suspended,
    required this.roles,
    required this.balance,
  });

  factory ManagedUser.fromJson(Map<String, dynamic> json) => ManagedUser(
    id: json['id'] as String,
    fullName: json['full_name'] as String,
    email: json['email'] as String?,
    departmentName: json['department_name'] as String,
    classYear: json['class_year'] as int,
    universityName: json['university_name'] as String,
    avatarUrl: json['avatar_url'] as String?,
    suspended: json['suspended'] as bool,
    roles: (json['roles'] as List<dynamic>).cast<String>(),
    balance: json['balance'] as int?,
  );

  final String id;
  final String fullName;

  /// Yalnız admine gelir.
  final String? email;
  final String departmentName;

  /// 1–5 sınıf, 6 yüksek lisans ya da diğer.
  final int classYear;
  final String universityName;

  /// Supabase Storage dosya yolu.
  final String? avatarUrl;
  final bool suspended;

  /// Rol kodları.
  final List<String> roles;

  /// Yalnız admine gelir.
  final int? balance;

  bool get isAdmin => roles.contains('admin');
  bool get isModerator => roles.contains('moderator');

  /// En yetkili rolünün adı.
  String get roleName => isAdmin
      ? 'Admin'
      : isModerator
      ? 'Moderatör'
      : 'Öğrenci';

  ManagedUser copyWith({bool? suspended, List<String>? roles, int? balance}) =>
      ManagedUser(
        id: id,
        fullName: fullName,
        email: email,
        departmentName: departmentName,
        classYear: classYear,
        universityName: universityName,
        avatarUrl: avatarUrl,
        suspended: suspended ?? this.suspended,
        roles: roles ?? this.roles,
        balance: balance ?? this.balance,
      );
}
