import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/daily_puzzle.dart';
import '../models/game_result.dart';
import '../widgets/format.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Günün bulmacaları.
class GameService {
  GameService(this._client, this._auth);

  final SupabaseClient _client;
  final AuthService _auth;

  /// Etkin oyunlar, bugünün bulmacaları ve kullanıcının kazandıkları.
  Future<TodayGames> fetchToday() => _guard(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AppException(AppErrorCode.unexpected);
    final today = turkeyToday();
    final [games, plays] = await Future.wait([
      _client
          .from('games')
          .select('code, name, daily_puzzles(${DailyPuzzle.columns})')
          .eq('is_active', true)
          .inFilter('code', [for (final game in Game.values) game.code])
          .eq('daily_puzzles.puzzle_date', today),
      _client
          .from('game_plays')
          .select('puzzle_id, rewarded, daily_puzzles!inner(puzzle_date)')
          .eq('user_id', userId)
          .eq('daily_puzzles.puzzle_date', today),
    ]);
    final rows = {for (final row in games) row['code'] as String: row};
    final solved = {for (final play in plays) play['puzzle_id'] as String};
    return TodayGames(
      games: [
        for (final game in Game.values)
          if (rows[game.code] case final row?) _todayGame(game, row, solved),
      ],
      rewardedCount: plays.where((play) => play['rewarded'] as bool).length,
    );
  });

  static TodayGame _todayGame(
    Game game,
    Map<String, dynamic> row,
    Set<String> solved,
  ) {
    final name = row['name'] as String;
    final puzzle = (row['daily_puzzles'] as List).firstOrNull;
    if (puzzle == null) {
      return TodayGame(game: game, name: name, puzzle: null, solved: false);
    }
    final daily = DailyPuzzle.fromJson(
      game,
      name,
      puzzle as Map<String, dynamic>,
    );
    return TodayGame(
      game: game,
      name: name,
      puzzle: daily,
      solved: solved.contains(daily.id),
    );
  }

  /// Çözümü gönderir. Çözüm yanlışsa `null` döner ve hiçbir şey yazılmaz.
  Future<GameResult?> submit(String puzzleId, List<int> solution) =>
      _guard(() async {
        final result = await _client.rpc<Map<String, dynamic>>(
          'submit_game',
          params: {'p_puzzle_id': puzzleId, 'p_solution': solution},
        );
        return result['correct'] as bool ? GameResult.fromJson(result) : null;
      });

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
