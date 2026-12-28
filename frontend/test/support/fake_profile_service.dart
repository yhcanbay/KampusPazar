import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/models/review.dart';
import 'package:kampusmentor/services/profile_service.dart';

import 'fake_auth_service.dart';
import 'fake_calls.dart';

const selin = Profile(
  id: 'selin',
  fullName: 'Selin Koç',
  university: university,
  department: Department(id: 'd2', name: 'Matematik'),
  classYear: 4,
  bio: 'Analiz ve lineer cebir anlatmayı seviyorum.',
  avatarUrl: null,
  ratingAvg: 4.8,
  ratingCount: 12,
  currentStreak: 0,
  lastPlayDate: null,
  signupBonusGiven: true,
);

/// Ağa bağlanmayan [ProfileService]. [auth] verilirse kaydedilen profil
/// oturumdaki kullanıcının profili olur.
class FakeProfileService with FakeCalls implements ProfileService {
  FakeProfileService({this.auth});

  final FakeAuthService? auth;
  Map<String, Profile> profiles = {'elif': elif, 'selin': selin};
  List<Review> reviews = [];

  @override
  Future<Profile> fetchProfile(String userId) async {
    await record('fetchProfile', userId);
    return profiles[userId]!;
  }

  @override
  Future<Profile> updateProfile({
    required String fullName,
    required String departmentId,
    required int classYear,
    required String bio,
    required String? avatarUrl,
  }) async {
    await record(
      'updateProfile',
      [fullName, departmentId, classYear, bio, avatarUrl].join('|'),
    );
    final current = auth!.profile;
    return auth!.profile = Profile(
      id: current.id,
      fullName: fullName,
      university: current.university,
      department: auth!.departments[current.university.id]!.firstWhere(
        (department) => department.id == departmentId,
      ),
      classYear: classYear,
      bio: bio.isEmpty ? null : bio,
      avatarUrl: avatarUrl,
      ratingAvg: current.ratingAvg,
      ratingCount: current.ratingCount,
      currentStreak: current.currentStreak,
      lastPlayDate: current.lastPlayDate,
      signupBonusGiven: current.signupBonusGiven,
    );
  }

  @override
  Future<List<Review>> fetchReviews(String userId, int offset) async {
    await record('fetchReviews', '$userId|$offset');
    return reviews.skip(offset).take(20).toList();
  }
}
