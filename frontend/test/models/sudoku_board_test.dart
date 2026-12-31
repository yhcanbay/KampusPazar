import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/sudoku_board.dart';

import '../support/fake_game_service.dart';

/// Tahtayı çözümüyle doldurur; [except] hücresi boş kalır.
void fill(SudokuBoard board, List<int> solution, {int? except}) {
  for (var i = 0; i < solution.length; i++) {
    if (!board.isGiven(i) && i != except) board.enterDigit(i, solution[i]);
  }
}

/// Telefonda saklanıp yeniden okunan tahta.
SudokuBoard restored(SudokuBoard board) => SudokuBoard.fromJson(
  board.givens,
  jsonDecode(jsonEncode(board.toJson())) as Map<String, dynamic>,
);

void main() {
  late SudokuBoard board;
  late SudokuBoard mini;

  setUp(() {
    board = SudokuBoard(sudokuPuzzle().givens);
    mini = SudokuBoard(miniPuzzle().givens);
  });

  test('Boyut ve kutular verilen rakamların sayısından anlaşılır', () {
    expect((board.size, board.boxHeight), (9, 3));
    expect((mini.size, mini.boxHeight), (6, 2));
  });

  test('9 × 9 tahtada satır, sütun ve 3 × 3 kutu', () {
    int cell(int row, int column) => row * 9 + column;
    expect(board.sharesUnit(cell(4, 0), cell(4, 8)), isTrue);
    expect(board.sharesUnit(cell(0, 4), cell(8, 4)), isTrue);
    expect(board.sharesUnit(cell(3, 3), cell(5, 5)), isTrue);
    expect(board.sharesUnit(cell(2, 3), cell(3, 4)), isFalse);
    expect(board.sharesUnit(cell(3, 2), cell(4, 3)), isFalse);
  });

  test('6 × 6 tahtanın kutusu 3 sütun × 2 satırdır', () {
    int cell(int row, int column) => row * 6 + column;
    expect(mini.sharesUnit(cell(2, 0), cell(3, 2)), isTrue);
    expect(mini.sharesUnit(cell(1, 0), cell(2, 1)), isFalse);
    expect(mini.sharesUnit(cell(2, 2), cell(3, 3)), isFalse);
  });

  test('Rakam yazılır, başka rakamla değişir, aynı rakamla silinir', () {
    expect(board.enterDigit(2, 4), isTrue);
    expect(board.cells[2], 4);
    expect(board.enterDigit(2, 6), isTrue);
    expect(board.cells[2], 6);
    expect(board.enterDigit(2, 6), isTrue);
    expect(board.cells[2], 0);
  });

  test('Verilen hücre değişmez', () {
    expect(board.enterDigit(0, 4), isFalse);
    expect(board.enterDigit(0, 5), isFalse);
    board
      ..toggleNote(0, 4)
      ..erase(0);
    expect(board.cells[0], 5);
    expect(board.isStarted, isFalse);
    expect(sudokuPuzzle().givens, board.givens);
  });

  test('Not eklenir, kaldırılır; rakam yazılınca silinir', () {
    board
      ..toggleNote(2, 7)
      ..toggleNote(2, 1)
      ..toggleNote(2, 7);
    expect(board.notes[2], {1});
    board.enterDigit(2, 4);
    expect(board.notes[2], isEmpty);
    board.toggleNote(2, 1);
    expect(board.notes[2], isEmpty, reason: 'Dolu hücreye not yazılmaz');
  });

  test('Silme, rakamı ve notları siler', () {
    board
      ..enterDigit(2, 4)
      ..erase(2)
      ..toggleNote(3, 1)
      ..erase(3);
    expect(board.cells[2], 0);
    expect(board.notes[3], isEmpty);
    expect(board.isStarted, isFalse);
  });

  test('Tekrar eden rakamın bütün hücreleri bulunur', () {
    expect(board.conflicts, isEmpty);
    // Verilen 5'lerden biri aynı satırda (0), öteki aynı kutudadır (14).
    board.enterDigit(3, 5);
    expect(board.conflicts, {0, 3, 14});
    board.enterDigit(2, 5);
    expect(board.conflicts, {0, 2, 3, 14});
    board
      ..erase(2)
      ..erase(3);
    expect(board.conflicts, isEmpty);
  });

  test('Tahta dolunca ve tekrar yokken tamamlanır', () {
    fill(board, sudokuSolution, except: 80 - 2);
    expect(board.isComplete, isFalse);
    expect(board.firstEmpty, 78);
    board.enterDigit(78, 2);
    expect(board.isComplete, isFalse, reason: '2 tekrar ediyor');
    board.enterDigit(78, sudokuSolution[78]);
    expect(board.isComplete, isTrue);
    expect(board.firstEmpty, 0);

    fill(mini, miniSolution);
    expect(mini.isComplete, isTrue);
  });

  test('Bir rakam ya da not yazılınca başlanmış sayılır', () {
    expect(board.isStarted, isFalse);
    board.toggleNote(2, 1);
    expect(board.isStarted, isTrue);
    board
      ..toggleNote(2, 1)
      ..enterDigit(2, 1);
    expect(board.isStarted, isTrue);
  });

  test('Saklanan tahta rakamları ve notlarıyla geri gelir', () {
    board
      ..enterDigit(2, 4)
      ..toggleNote(3, 7)
      ..toggleNote(3, 1);
    final copy = restored(board);
    expect(copy.cells, board.cells);
    expect(copy.notes, board.notes);
    expect(copy.isRejected, isFalse);
    expect(copy.isGiven(0), isTrue);
    expect(board.toJson().keys, ['cells', 'notes']);
  });

  test('Yanlış bulunduğu, bir rakam değişene kadar saklanır', () {
    fill(board, sudokuSolution);
    board.reject();
    expect(restored(board).isRejected, isTrue);

    board
      ..enterDigit(0, 1)
      ..toggleNote(2, 1)
      ..erase(0);
    expect(board.isRejected, isTrue, reason: 'Hiçbir rakam değişmedi');

    final erased = restored(board)..erase(2);
    expect(erased.isRejected, isFalse);
    expect(restored(erased).isRejected, isFalse);
    final changed = restored(board)..enterDigit(2, 1);
    expect(changed.isRejected, isFalse);
  });
}
