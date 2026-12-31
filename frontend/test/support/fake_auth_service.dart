import 'dart:async';

import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/models/university.dart';
import 'package:kampusmentor/services/auth_service.dart';

import 'fake_calls.dart';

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

/// Elif'in serisi [streak] gün olan hâli.
Profile withStreak(int streak, String? lastPlayDate) => Profile(
  id: elif.id,
  fullName: elif.fullName,
  university: elif.university,
  department: elif.department,
  classYear: elif.classYear,
  bio: elif.bio,
  avatarUrl: elif.avatarUrl,
  ratingAvg: elif.ratingAvg,
  ratingCount: elif.ratingCount,
  currentStreak: streak,
  lastPlayDate: lastPlayDate,
  signupBonusGiven: true,
);

/// Başlangıç bonusu verilmemiş kullanıcı.
const newcomer = Profile(
  id: 'elif',
  fullName: 'Elif Aydın',
  university: university,
  department: Department(id: 'd1', name: 'Bilgisayar Mühendisliği'),
  classYear: 3,
  bio: null,
  avatarUrl: null,
  ratingAvg: 0,
  ratingCount: 0,
  currentStreak: 0,
  lastPlayDate: null,
  signupBonusGiven: false,
);

/// Ağa bağlanmayan [AuthService].
class FakeAuthService with FakeCalls implements AuthService {
  FakeAuthService({this.hasSession = false});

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
  String get email => elifEmail;

  @override
  void Function()? onAccountSuspended;

  @override
  Stream<void> get sessionLost => _sessionLost.stream;

  /// Oturumu sunucuda geçersiz kılar.
  void loseSession() {
    hasSession = false;
    _sessionLost.add(null);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required String universityId,
    required String departmentId,
    required int classYear,
  }) => record(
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
    await record('signIn', '$email|$password');
    hasSession = true;
  }

  @override
  Future<void> verifySignup(
    String email,
    String code, {
    required bool temporary,
  }) async {
    await record('verifySignup', '$email|$code|${temporary ? 'geçici' : ''}');
    hasSession = true;
  }

  @override
  Future<void> resendSignup(String email) => record('resendSignup', email);

  @override
  Future<void> applySignupForm({
    required String password,
    required String fullName,
    required String departmentId,
    required int classYear,
  }) => record(
    'applySignupForm',
    [password, fullName, departmentId, classYear].join('|'),
  );

  @override
  Future<void> requestReset(String email) => record('requestReset', email);

  @override
  Future<void> verifyReset(String email, String code) async {
    await record('verifyReset', '$email|$code');
    hasSession = true;
  }

  @override
  Future<void> saveNewPassword(String password) =>
      record('saveNewPassword', password);

  @override
  Future<void> signOut() {
    hasSession = false;
    return record('signOut');
  }

  @override
  Future<List<University>> fetchUniversities() async {
    await record('fetchUniversities');
    return universities;
  }

  @override
  Future<List<Department>> fetchDepartments(String universityId) async {
    await record('fetchDepartments', universityId);
    return departments[universityId]!;
  }

  @override
  Future<Profile> fetchProfile() async {
    await record('fetchProfile');
    return profile;
  }

  @override
  Future<List<String>> fetchRoles() async {
    await record('fetchRoles');
    return roles;
  }

  @override
  Future<void> checkSession() => record('checkSession');
}
