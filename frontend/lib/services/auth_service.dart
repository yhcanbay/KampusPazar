import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/department.dart';
import '../models/profile.dart';
import '../models/university.dart';
import '../widgets/format.dart';
import '../widgets/text_validation.dart';
import 'app_exception.dart';
import 'auth_session_storage.dart';
import 'supabase_call.dart';

/// Kayıt, giriş, şifre ve oturumdaki kullanıcının bilgileri.
class AuthService {
  AuthService(this._client, this._storage);

  final SupabaseClient _client;
  final AuthSessionStorage _storage;

  GoTrueClient get _auth => _client.auth;

  /// Hesabın askıda olduğu bir çağrıda anlaşılınca çalışır. `AppState` bağlar;
  /// veriye erişen her servis `guard()`'a bunu verir.
  void Function()? onAccountSuspended;

  bool get hasSession => _auth.currentSession != null;

  /// Oturum, uygulama kapatmadan kaybolunca olay verir; ör. şifre başka bir
  /// telefonda değişince. Geçici oturumun kaybı bildirilmez.
  Stream<void> get sessionLost => _auth.onAuthStateChange
      // Bağlantı hataları da bu akıştan gelir; oturumu kapatmazlar.
      .handleError((_) {})
      .where(
        (state) =>
            state.event == AuthChangeEvent.signedOut &&
            state.signOutReason != SignOutReason.userInitiated &&
            !_storage.isTemporary,
      );

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String universityId,
    required String departmentId,
    required int classYear,
  }) => guard(() async {
    final response = await _auth.signUp(
      email: normalizeEmail(email),
      password: password,
      data: {
        'full_name': trimAsciiSpace(fullName),
        'university_id': universityId,
        'department_id': departmentId,
        'class_year': classYear,
      },
    );
    // Doğrulanmış hesabı olan e-postada Supabase hata vermez.
    if (response.user?.identities?.isEmpty ?? false) {
      throw const AppException(AppErrorCode.emailTaken);
    }
  }, onAuthError: _errorCode);

  Future<void> signIn(String email, String password) => guard(
    () => _auth.signInWithPassword(
      email: normalizeEmail(email),
      password: password,
    ),
    onAuthError: _errorCode,
  );

  /// Hesabı kodla doğrular ve oturum açar. [temporary] ise oturum,
  /// [applySignupForm] bitene kadar telefona yazılmaz.
  Future<void> verifySignup(
    String email,
    String code, {
    required bool temporary,
  }) => _verify(email, code, OtpType.signup, temporary: temporary);

  Future<void> resendSignup(String email) => guard(
    () => _auth.resend(type: OtpType.signup, email: normalizeEmail(email)),
    onAuthError: _errorCode,
  );

  /// Son kayıt formunu hesaba yazar, sonra geçici oturumu kalıcı yapar.
  /// Doğrulanmamış bir e-postayla yeniden kayıtta Supabase ilk formu saklar.
  Future<void> applySignupForm({
    required String password,
    required String fullName,
    required String departmentId,
    required int classYear,
  }) async {
    await guard(
      () => _ignoring(
        'same_password',
        () => _auth.updateUser(UserAttributes(password: password)),
      ),
    );
    await guard(
      () => _client
          .from('profiles')
          .update({
            'full_name': trimAsciiSpace(fullName),
            'department_id': departmentId,
            'class_year': classYear,
          })
          .eq('id', _userId),
      onAccountSuspended: _reportSuspended,
    );
    await guard(_storage.keepTemporary);
  }

  /// Şifre kodunu gönderir. Sık istek hatası yalnız var olan hesapta oluştuğu
  /// için gizlenir; yoksa hesabın var olduğu anlaşılırdı.
  Future<void> requestReset(String email) => guard(
    () => _ignoring(
      'over_email_send_rate_limit',
      () => _auth.resetPasswordForEmail(normalizeEmail(email)),
    ),
  );

  /// Şifre kodunu doğrular. Açılan oturum geçicidir; [signOut] ile biter.
  Future<void> verifyReset(String email, String code) =>
      _verify(email, code, OtpType.recovery, temporary: true);

  Future<void> saveNewPassword(String password) => guard(
    () => _auth.updateUser(UserAttributes(password: password)),
    onAuthError: _errorCode,
  );

  /// Oturumu telefondan siler ve sunucuda kapatır. Sunucuya ulaşılamasa da
  /// telefondaki oturum kapanır. Geçici oturum da böyle biter.
  Future<void> signOut() async {
    try {
      await guard(_auth.signOut);
    } on AppException {
      // Yerel oturum, sunucuya gitmeden önce silinmiştir.
    }
    _storage.endTemporary();
  }

  /// Kayıt olunabilen üniversiteler, ada göre.
  Future<List<University>> fetchUniversities() => guard(() async {
    final rows = await _client
        .from('universities')
        .select('id, name, email_domain')
        .eq('is_active', true);
    return rows.map(University.fromJson).toList()
      ..sort((a, b) => compareTurkish(a.name, b.name));
  });

  /// Üniversitenin bölümleri, ada göre; "Diğer" en sondadır.
  Future<List<Department>> fetchDepartments(String universityId) =>
      guard(() async {
        final rows = await _client
            .from('departments')
            .select('id, name')
            .eq('university_id', universityId);
        return sortDepartments(rows.map(Department.fromJson));
      });

  Future<Profile> fetchProfile() => guard(() async {
    final row = await _client
        .from('profiles')
        .select(
          'id, full_name, class_year, bio, avatar_url, rating_avg, '
          'rating_count, current_streak, last_play_date, signup_bonus_given, '
          'university:universities(id, name, email_domain), '
          'department:departments(id, name)',
        )
        .eq('id', _userId)
        .single();
    return Profile.fromJson(row);
  }, onAccountSuspended: _reportSuspended);

  /// Oturumdaki kullanıcının rol kodları, ör. "student".
  Future<List<String>> fetchRoles() => guard(() async {
    final rows = await _client
        .from('user_roles')
        .select('role:roles(code)')
        .eq('user_id', _userId);
    return [
      for (final row in rows)
        (row['role'] as Map<String, dynamic>)['code'] as String,
    ];
  }, onAccountSuspended: _reportSuspended);

  /// Oturumdaki hesabın hâlâ etkin olduğunu denetler.
  Future<void> checkSession() => guard(
    () => _client.rpc<void>('check_session'),
    onAccountSuspended: _reportSuspended,
  );

  String get _userId {
    final id = _auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  void _reportSuspended() => onAccountSuspended?.call();

  Future<void> _verify(
    String email,
    String code,
    OtpType type, {
    required bool temporary,
  }) async {
    if (temporary) _storage.startTemporary();
    final request = _auth.verifyOTP(
      email: normalizeEmail(email),
      token: code,
      type: type,
    );
    try {
      await guard(() => request, onAuthError: _errorCode);
    } on AppException {
      if (temporary) unawaited(_closeWhenOpened(request));
      rethrow;
    }
  }

  /// Zaman aşımından sonra yine de açılan geçici oturumu kapatır.
  Future<void> _closeWhenOpened(Future<AuthResponse> request) async {
    try {
      await request;
    } catch (_) {
      // Hatayı [_verify] bildirmiştir.
      return;
    }
    await signOut();
  }

  /// [code] hatasını başarı sayar.
  static Future<void> _ignoring(
    String code,
    Future<void> Function() call,
  ) async {
    try {
      await call();
    } on AuthException catch (error) {
      if (error.code != code) rethrow;
    }
  }

  static AppErrorCode? _errorCode(AuthException error) => switch (error.code) {
    'user_already_exists' => AppErrorCode.emailTaken,
    'invalid_credentials' => AppErrorCode.invalidCredentials,
    'email_not_confirmed' => AppErrorCode.emailNotConfirmed,
    'otp_expired' => AppErrorCode.invalidCode,
    'same_password' => AppErrorCode.samePassword,
    'over_email_send_rate_limit' => AppErrorCode.tooManyRequests,
    _ => null,
  };
}

/// Bölümleri ada göre sıralar; "Diğer" en sona gelir.
List<Department> sortDepartments(Iterable<Department> departments) {
  int byName(Department a, Department b) => compareTurkish(a.name, b.name);
  final others = [
    for (final d in departments)
      if (d.name == 'Diğer') d,
  ];
  final named = [
    for (final d in departments)
      if (d.name != 'Diğer') d,
  ]..sort(byName);
  return [...named, ...others];
}
