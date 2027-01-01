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

SudokuPuzzle sudokuPuzzle({
  String id = 'p-sudoku',
  String date = '2026-12-20',
  Difficulty difficulty = Difficulty.medium,
}) => SudokuPuzzle(
  id: id,
  gameName: 'Sudoku',
  date: date,
  difficulty: difficulty,
  givens: digits(
    '530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / '
    '060000280 / 000419005 / 000080079',
  ),
);

SudokuPuzzle miniPuzzle({String id = 'p-mini', String date = '2026-12-20'}) =>
    SudokuPuzzle(
      id: id,
      gameName: 'Mini Sudoku',
      date: date,
      difficulty: Difficulty.easy,
      givens: digits('100406 / 050120 / 204060 / 060200 / 305010 / 012045'),
    );

/// [regions] verilmezse 8 × 8 tahta.
QueensguardPuzzle queensguardPuzzle({
  String id = 'p-queens',
  String date = '2026-12-20',
  int size = 8,
  List<int>? regions,
}) => QueensguardPuzzle(
  id: id,
  gameName: 'Queensguard',
  date: date,
  difficulty: Difficulty.hard,
  size: size,
  regions:
      regions ??
      digits(
        '00000011 / 00000111 / 00022211 / 00222333 / 44422333 / 44455566 / '
        '44556666 / 77556666',
      ),
);

/// Her satırı bir bölge olan boş tahta.
QueensguardPuzzle rowPuzzle(int size) => queensguardPuzzle(
  size: size,
  regions: [for (var i = 0; i < size * size; i++) i ~/ size],
);

/// Ağa bağlanmayan [GameService].
class FakeGameService with FakeCalls implements GameService {
  DailyPuzzle? sudoku = sudokuPuzzle();
  DailyPuzzle? mini = miniPuzzle();
  DailyPuzzle? queensguard = queensguardPuzzle();

  /// Etkin oyunlar.
  Set<Game> active = {...Game.values};

  /// Kazanılan bulmacaların kimlikleri.
  Set<String> solved = {};
  int rewardedCount = 0;

  /// Sunucu her çözümü yanlış bulur. Dolu ve hatasız bir tahta gerçekte yanlış
  /// olamaz.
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
      Game.queensguard => ('Queensguard', queensguard),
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
    final expected = switch (solution.length) {
      81 => sudokuSolution,
      36 => miniSolution,
      // Queensguard'ı istemci de sunucudaki kurallarla denetler.
      _ => solution,
    };
    if (rejects || solution.join() != expected.join()) return null;
    solved.add(puzzleId);
    return result;
  }
}
