import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Yarım kalan bulmaca tahtaları; yalnız bu telefonda saklanır.
class PuzzleStore {
  const PuzzleStore();

  static const _prefix = 'puzzle_';

  static String _key(String userId, String puzzleId) =>
      '$_prefix${userId}_$puzzleId';

  /// Saklanan tahta; yoksa `null`.
  Future<Map<String, dynamic>?> load(String userId, String puzzleId) async {
    final storage = await SharedPreferences.getInstance();
    final board = storage.getString(_key(userId, puzzleId));
    return board == null ? null : jsonDecode(board) as Map<String, dynamic>;
  }

  Future<void> save(
    String userId,
    String puzzleId,
    Map<String, Object?> board,
  ) async {
    final storage = await SharedPreferences.getInstance();
    await storage.setString(_key(userId, puzzleId), jsonEncode(board));
  }

  Future<void> remove(String userId, String puzzleId) async {
    final storage = await SharedPreferences.getInstance();
    await storage.remove(_key(userId, puzzleId));
  }

  /// [puzzleIds] dışındaki bulmacaların tahtalarını siler. Telefonu paylaşan
  /// öteki kullanıcıların bu bulmacalardaki tahtaları kalır.
  Future<void> removeOthers(Iterable<String> puzzleIds) async {
    final storage = await SharedPreferences.getInstance();
    for (final key in storage.getKeys()) {
      if (key.startsWith(_prefix) && !puzzleIds.any(key.endsWith)) {
        await storage.remove(key);
      }
    }
  }
}
