import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/daily_puzzle.dart';

Map<String, dynamic> row(String difficulty, Map<String, dynamic> data) => {
  'id': 'p1',
  'puzzle_date': '2026-12-20',
  'difficulty': difficulty,
  'puzzle_data': data,
};

void main() {
  for (final game in [Game.sudoku, Game.sudokuMini]) {
    test('${game.code} satırından verilen rakamlar okunur', () {
      final puzzle = DailyPuzzle.fromJson(
        game,
        'Sudoku',
        row('medium', {
          'givens': [5, 3, 0],
        }),
      );
      expect(puzzle, isA<SudokuPuzzle>());
      expect((puzzle as SudokuPuzzle).givens, [5, 3, 0]);
      expect(
        (puzzle.id, puzzle.gameName, puzzle.date, puzzle.difficulty),
        ('p1', 'Sudoku', '2026-12-20', Difficulty.medium),
      );
    });
  }

  test('queensguard satırından boyut ve bölgeler okunur', () {
    final puzzle = DailyPuzzle.fromJson(
      Game.queensguard,
      'Queensguard',
      row('expert', {
        'size': 2,
        'regions': [0, 0, 1, 1],
      }),
    );
    expect(puzzle, isA<QueensguardPuzzle>());
    puzzle as QueensguardPuzzle;
    expect(puzzle.size, 2);
    expect(puzzle.regions, [0, 0, 1, 1]);
    expect(puzzle.difficulty.label, 'Uzman');
  });
}
