import 'package:kampusmentor/services/block_service.dart';

import 'fake_calls.dart';

/// Varsayılanı çizimdeki en yeni engel: Onur Tekin.
BlockedUser blockedUser({
  String id = 'onur',
  String name = 'Onur Tekin',
  String department = 'Makine Mühendisliği',
  DateTime? at,
}) => (
  id: id,
  fullName: name,
  departmentName: department,
  blockedAt: at ?? DateTime(2026, 12, 20, 12, 10),
);

/// Ağa bağlanmayan [BlockService].
class FakeBlockService with FakeCalls implements BlockService {
  /// Oturumdaki kullanıcının engelledikleri, en son engellenen başta.
  List<BlockedUser> blocked = [];

  @override
  Future<List<BlockedUser>> fetchBlocked(int offset) async {
    // Yanıt, isteğin gönderildiği andaki listedir.
    final page = blocked.skip(offset).take(20).toList();
    await record('fetchBlocked', '$offset');
    return page;
  }

  @override
  Future<bool> isBlockedByMe(String userId) async {
    await record('isBlockedByMe', userId);
    return blocked.any((user) => user.id == userId);
  }

  @override
  Future<void> block(String userId) async {
    await record('block', userId);
    blocked = [blockedUser(id: userId), ...blocked];
  }

  @override
  Future<void> unblock(String userId) async {
    await record('unblock', userId);
    blocked = [
      for (final user in blocked)
        if (user.id != userId) user,
    ];
  }
}
