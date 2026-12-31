import 'package:kampusmentor/models/daily_puzzle.dart';
import 'package:kampusmentor/models/game_result.dart';
import 'package:kampusmentor/services/game_service.dart';

import 'fake_calls.dart';

/// "530 / 600" yazımını [5,3,0,6,0,0] dizisine çevirir.
List<int> digits(String text) => [
  for (final match in RegExp(r'\d').allMatches(text)) int.parse(match[0]!),
];

final sudokuSolution = digits(
  '534678912 / 672195348 / 198342567 / 859761423 / 426853791 / 713924856 / '
  '961537284 / 287419635 / 345286179',
);
final miniSolution = digits(
  '123456 / 456123 / 234561 / 561234 / 345612 / 612345',
);

DailyPuzzle sudokuPuzzle({
  String id = 'p-sudoku',
  String date = '2026-12-20',
  Difficulty difficulty = Difficulty.medium,
}) => DailyPuzzle(
  id: id,
  gameName: 'Sudoku',
  date: date,
  difficulty: difficulty,
  givens: digits(
    '530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / '
    '060000280 / 000419005 / 000080079',
  ),
);

DailyPuzzle miniPuzzle({String id = 'p-mini', String date = '2026-12-20'}) =>
    DailyPuzzle(
      id: id,
      gameName: 'Mini Sudoku',
      date: date,
      difficulty: Difficulty.easy,
      givens: digits('100406 / 050120 / 204060 / 060200 / 305010 / 012045'),
    );

/// Ağa bağlanmayan [GameService].
class FakeGameService with FakeCalls implements GameService {
  DailyPuzzle? sudoku = sudokuPuzzle();
  DailyPuzzle? mini = miniPuzzle();

  /// Etkin oyunlar.
  Set<Game> active = {...Game.values};

  /// Kazanılan bulmacaların kimlikleri.
  Set<String> solved = {};
  int rewardedCount = 0;

  /// Sunucu her çözümü yanlış bulur. Bulmacaların tek çözümü olduğundan dolu ve
  /// tekrarsız bir tahta gerçekte yanlış olamaz.
  bool rejects = false;

  /// [submit]'in doğru çözümde döndüreceği sonuç.
  GameResult result = const GameResult(
    rewarded: true,
    rewardAmount: 2,
    limitReached: false,
    streak: 5,
    streakCompleted: false,
    streakBonus: 0,
    streakDays: 7,
  );

  @override
  Future<TodayGames> fetchToday() async {
    await record('fetchToday');
    return TodayGames(
      games: [
        for (final game in Game.values)
          if (active.contains(game)) _today(game),
      ],
      rewardedCount: rewardedCount,
    );
  }

  TodayGame _today(Game game) {
    final (name, puzzle) = switch (game) {
      Game.sudoku => ('Sudoku', sudoku),
      Game.sudokuMini => ('Mini Sudoku', mini),
    };
    return TodayGame(
      game: game,
      name: name,
      puzzle: puzzle,
      solved: solved.contains(puzzle?.id),
    );
  }

  @override
  Future<GameResult?> submit(String puzzleId, List<int> solution) async {
    await record('submit', '$puzzleId|${solution.join()}');
    final expected = solution.length == 81 ? sudokuSolution : miniSolution;
    if (rejects || solution.join() != expected.join()) return null;
    solved.add(puzzleId);
    return result;
  }
}
