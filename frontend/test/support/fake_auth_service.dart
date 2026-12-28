import 'dart:async';

import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/models/university.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/auth_service.dart';

const university = University(
  id: 'u1',
  name: 'Örnek Üniversitesi',
  emailDomain: 'ogr.ornekuni.edu.tr',
);
const otherUniversity = University(
  id: 'u2',
  name: 'Kuzey Üniversitesi',
  emailDomain: 'ogr.kuzey.edu.tr',
);

const elifEmail = 'elif.aydin@ogr.ornekuni.edu.tr';

const elif = Profile(
  id: 'elif',
  fullName: 'Elif Aydın',
  university: university,
  department: Department(id: 'd1', name: 'Bilgisayar Mühendisliği'),
  classYear: 3,
  bio: null,
  avatarUrl: null,
  ratingAvg: 4.8,
  ratingCount: 5,
  currentStreak: 2,
  lastPlayDate: '2026-12-19',
  signupBonusGiven: true,
);

/// Ağa bağlanmayan [AuthService]. Çağrıları [calls]'a yazar.
class FakeAuthService implements AuthService {
  FakeAuthService({this.hasSession = false});

  final calls = <String>[];

  /// Adı verilen çağrının bir sonraki çalışmasında vereceği hata.
  final failures = <String, AppErrorCode>{};

  /// Adı verilen çağrı, buradaki işlem bitene kadar bekler.
  final pending = <String, Completer<void>>{};

  Profile profile = elif;
  List<String> roles = ['student'];
  List<University> universities = [otherUniversity, university];
  Map<String, List<Department>> departments = {
    'u1': const [
      Department(id: 'd1', name: 'Bilgisayar Mühendisliği'),
      Department(id: 'd2', name: 'Matematik'),
      Department(id: 'd9', name: 'Diğer'),
    ],
    'u2': const [Department(id: 'k1', name: 'Fizik')],
  };

  final _sessionLost = StreamController<void>.broadcast();

  @override
  bool hasSession;

  @override
  void Function()? onAccountSuspended;

  @override
  Stream<void> get sessionLost => _sessionLost.stream;

  /// Oturumu sunucuda geçersiz kılar.
  void loseSession() {
    hasSession = false;
    _sessionLost.add(null);
  }

  Future<void> _call(String name, [String arguments = '']) async {
    calls.add(arguments.isEmpty ? name : '$name $arguments');
    await pending[name]?.future;
    final failure = failures.remove(name);
    if (failure == null) return;
    if (failure == AppErrorCode.accountSuspended) onAccountSuspended?.call();
    throw AppException(failure);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String universityId,
    required String departmentId,
    required int classYear,
  }) => _call(
    'signUp',
    [
      email,
      password,
      fullName,
      universityId,
      departmentId,
      classYear,
    ].join('|'),
  );

  @override
  Future<void> signIn(String email, String password) async {
    await _call('signIn', '$email|$password');
    hasSession = true;
  }

  @override
  Future<void> verifySignup(
    String email,
    String code, {
    required bool temporary,
  }) async {
    await _call('verifySignup', '$email|$code|${temporary ? 'geçici' : ''}');
    hasSession = true;
  }

  @override
  Future<void> resendSignup(String email) => _call('resendSignup', email);

  @override
  Future<void> applySignupForm({
    required String password,
    required String fullName,
    required String departmentId,
    required int classYear,
  }) => _call(
    'applySignupForm',
    [password, fullName, departmentId, classYear].join('|'),
  );

  @override
  Future<void> requestReset(String email) => _call('requestReset', email);

  @override
  Future<void> verifyReset(String email, String code) async {
    await _call('verifyReset', '$email|$code');
    hasSession = true;
  }

  @override
  Future<void> saveNewPassword(String password) =>
      _call('saveNewPassword', password);

  @override
  Future<void> signOut() {
    hasSession = false;
    return _call('signOut');
  }

  @override
  Future<List<University>> fetchUniversities() async {
    await _call('fetchUniversities');
    return universities;
  }

  @override
  Future<List<Department>> fetchDepartments(String universityId) async {
    await _call('fetchDepartments', universityId);
    return departments[universityId]!;
  }

  @override
  Future<Profile> fetchProfile() async {
    await _call('fetchProfile');
    return profile;
  }

  @override
  Future<List<String>> fetchRoles() async {
    await _call('fetchRoles');
    return roles;
  }

  @override
  Future<void> checkSession() => _call('checkSession');
}
