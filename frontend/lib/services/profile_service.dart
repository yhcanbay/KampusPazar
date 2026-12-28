import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../models/review.dart';
import '../widgets/text_validation.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Profiller ve değerlendirmeler.
class ProfileService {
  ProfileService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  Future<Profile> fetchProfile(String userId) => _guard(() async {
    final row = await _client
        .from('profiles')
        .select(Profile.columns)
        .eq('id', userId)
        .single();
    return Profile.fromJson(row);
  });

  /// Oturumdaki kullanıcının profilini yazar ve güncel hâlini döner.
  Future<Profile> updateProfile({
    required String fullName,
    required String departmentId,
    required int classYear,
    required String bio,
    required String? avatarUrl,
  }) => _guard(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AppException(AppErrorCode.unexpected);
    final trimmedBio = trimAsciiSpace(bio);
    final row = await _client
        .from('profiles')
        .update({
          'full_name': trimAsciiSpace(fullName),
          'department_id': departmentId,
          'class_year': classYear,
          'bio': trimmedBio.isEmpty ? null : trimmedBio,
          'avatar_url': avatarUrl,
        })
        .eq('id', userId)
        .select(Profile.columns)
        .single();
    return Profile.fromJson(row);
  });

  /// Kullanıcının aldığı değerlendirmelerin [offset]. satırdan başlayan
  /// sayfası, en yeni üstte.
  Future<List<Review>> fetchReviews(String userId, int offset) =>
      _guard(() async {
        final rows = await _client
            .from('reviews')
            .select(
              'id, rating, comment, created_at, '
              'reviewer:profiles!reviewer_id(full_name)',
            )
            .eq('reviewee_id', userId)
            .isFilter('removed_at', null)
            .order('created_at')
            .order('id')
            .range(offset, offset + _pageSize - 1);
        return rows.map(Review.fromJson).toList();
      });

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
