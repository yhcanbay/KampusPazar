import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Engellenen kişi ve engellendiği an.
typedef BlockedUser = ({
  String id,
  String fullName,
  String departmentName,
  DateTime blockedAt,
});

/// Oturumdaki kullanıcının koyduğu engeller. Kendisine konan engeli okuyamaz.
class BlockService {
  BlockService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Engellenenlerin [offset]. satırdan başlayan sayfası, en son engellenen
  /// üstte.
  Future<List<BlockedUser>> fetchBlocked(int offset) => _guard(() async {
    final rows = await _client
        .from('blocks')
        .select(
          'created_at, '
          'user:profiles!blocked_id(id, full_name, '
          'department:departments(name))',
        )
        .eq('blocker_id', _userId)
        .order('created_at')
        .order('blocked_id')
        .range(offset, offset + _pageSize - 1);
    return rows.map(_blockedUser).toList();
  });

  static BlockedUser _blockedUser(Map<String, dynamic> row) {
    final user = row['user'] as Map<String, dynamic>;
    final department = user['department'] as Map<String, dynamic>;
    return (
      id: user['id'] as String,
      fullName: user['full_name'] as String,
      departmentName: department['name'] as String,
      blockedAt: DateTime.parse(row['created_at'] as String),
    );
  }

  Future<bool> isBlockedByMe(String userId) => _guard(() async {
    final row = await _client
        .from('blocks')
        .select('blocked_id')
        .eq('blocker_id', _userId)
        .eq('blocked_id', userId)
        .maybeSingle();
    return row != null;
  });

  /// Kişi zaten engelliyse de başarılıdır.
  Future<void> block(String userId) async {
    try {
      await _guard(
        () => _client.from('blocks').insert({
          'blocker_id': _userId,
          'blocked_id': userId,
        }),
      );
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
    }
  }

  /// Engel zaten kalkmışsa da başarılıdır.
  Future<void> unblock(String userId) => _guard(
    () => _client
        .from('blocks')
        .delete()
        .eq('blocker_id', _userId)
        .eq('blocked_id', userId),
  );

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
