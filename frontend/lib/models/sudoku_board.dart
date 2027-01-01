import 'package:flutter/foundation.dart';

import 'puzzle_board.dart';

/// Sudoku (9 × 9) ve Mini Sudoku (6 × 6) tahtası ile kuralları.
///
/// Hücrenin sırası: satır × boyut + sütun.
class SudokuBoard implements PuzzleBoard {
  SudokuBoard(this.givens)
    : cells = [...givens],
      notes = [for (final _ in givens) {}];

  /// Yarım kalan tahta; [toJson]'ın yazdığı biçimden okunur.
  SudokuBoard.fromJson(this.givens, Map<String, dynamic> json)
    : cells = List<int>.from(json['cells'] as List),
      notes = [
        for (final digits in json['notes'] as List)
          Set<int>.from(digits as List),
      ],
      _rejected = json['rejected'] == true;

  static const int boxWidth = 3;

  /// Bulmacanın verdiği rakamlar; 0 boştur ve bunlar değiştirilemez.
  final List<int> givens;

  /// Hücrelerdeki rakamlar; 0 boştur.
  final List<int> cells;

  /// Hücrelerdeki aday rakamlar.
  final List<Set<int>> notes;

  bool _rejected = false;

  late final int size = givens.length == 81 ? 9 : 6;
  int get boxHeight => size ~/ boxWidth;

  /// Sunucu bu tahtayı yanlış buldu ve o zamandan beri rakamı değişmedi.
  bool get isRejected => _rejected;

  bool isGiven(int index) => givens[index] != 0;

  /// Rakamı yazar ve hücrenin notlarını siler; hücrede aynı rakam varsa onu
  /// siler. Tahta değiştiyse `true` döner.
  bool enterDigit(int index, int digit) {
    if (isGiven(index)) return false;
    notes[index].clear();
    cells[index] = cells[index] == digit ? 0 : digit;
    _rejected = false;
    return true;
  }

  /// Aday rakamı ekler, varsa kaldırır. Dolu hücreye not yazılmaz.
  void toggleNote(int index, int digit) {
    if (cells[index] != 0) return;
    final digits = notes[index];
    if (!digits.remove(digit)) digits.add(digit);
  }

  /// Hücrenin rakamını ve notlarını siler.
  void erase(int index) {
    if (isGiven(index)) return;
    notes[index].clear();
    if (cells[index] == 0) return;
    cells[index] = 0;
    _rejected = false;
  }

  void reject() => _rejected = true;

  /// İki hücre aynı satırda, sütunda ya da kutuda mı?
  bool sharesUnit(int a, int b) {
    final (rowA, columnA) = (a ~/ size, a % size);
    final (rowB, columnB) = (b ~/ size, b % size);
    return rowA == rowB ||
        columnA == columnB ||
        (rowA ~/ boxHeight == rowB ~/ boxHeight &&
            columnA ~/ boxWidth == columnB ~/ boxWidth);
  }

  /// Aynı satır, sütun ya da kutuda tekrar eden rakamların hücreleri.
  Set<int> get conflicts => {
    for (var a = 0; a < cells.length; a++)
      if (cells[a] != 0)
        for (var b = a + 1; b < cells.length; b++)
          if (cells[b] == cells[a] && sharesUnit(a, b)) ...[a, b],
  };

  /// Tahta dolu ve tekrar eden rakam yok.
  bool get isComplete => !cells.contains(0) && conflicts.isEmpty;

  /// Yanlış olduğu bilinen tahta yeniden gönderilmez.
  @override
  bool get canSubmit => isComplete && !_rejected;

  @override
  List<int> get solution => cells;

  /// Kullanıcının en az bir rakamı ya da notu var.
  @override
  bool get isStarted =>
      !listEquals(cells, givens) || notes.any((digits) => digits.isNotEmpty);

  /// İlk boş hücre; tahta doluysa ilk hücre.
  int get firstEmpty {
    final index = cells.indexOf(0);
    return index < 0 ? 0 : index;
  }

  @override
  Map<String, Object?> toJson() => {
    'cells': cells,
    'notes': [for (final digits in notes) digits.toList()],
    if (_rejected) 'rejected': true,
  };
}
