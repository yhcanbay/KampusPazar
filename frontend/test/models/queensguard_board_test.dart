import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/queensguard_board.dart';

import '../support/fake_game_service.dart';

const empty = QueensguardMark.empty;
const cross = QueensguardMark.cross;
const crown = QueensguardMark.crown;

QueensguardBoard boardOf(String regions) {
  final labels = digits(regions);
  var size = 1;
  while (size * size < labels.length) {
    size++;
  }
  return QueensguardBoard(size: size, regions: labels);
}

/// Her satırı bir bölge olan tahta; [crowns], satır satır taçların sütunları.
QueensguardBoard rowBoard(int size, [List<int> crowns = const []]) {
  final board = QueensguardBoard(size: size, regions: rowPuzzle(size).regions);
  for (final (row, column) in crowns.indexed) {
    board.cells[row * size + column] = crown;
  }
  return board;
}

/// Bölge etiketlerinin artan sırasıyla tonları.
List<int> tonesOf(QueensguardBoard board) {
  final labels = board.regions.toSet().toList()..sort();
  return [for (final label in labels) board.tone(board.regions.indexOf(label))];
}

void main() {
  const solved = [3, 0, 6, 4, 7, 5, 2, 8, 1, 9];

  test('Dokundukça çarpı, taç ve boş; yalnız taç değişince bildirir', () {
    final board = rowBoard(5);
    expect(board.isStarted, isFalse);
    expect(board.tap(7), isFalse);
    expect(board.cells[7], cross);
    expect(board.isStarted, isTrue);
    expect(board.tap(7), isTrue);
    expect(board.cells[7], crown);
    expect(board.tap(7), isTrue);
    expect(board.cells[7], empty);
    expect(board.isStarted, isFalse);
  });

  group('hatalı taç', () {
    final board = boardOf(
      '00000011 / 00000111 / 00022211 / 00222333 / 44422333 / 44455566 / '
      '44556666 / 77556666',
    );
    int cell(int row, int column) => row * 8 + column;

    Set<int> conflictsOf(List<int> crowns) {
      board.clear();
      for (final index in crowns) {
        board.cells[index] = crown;
      }
      return board.conflicts;
    }

    test('aynı satır, sütun ve bölgedeki taçların hepsi', () {
      final row = [cell(0, 0), cell(0, 3), cell(0, 7)];
      expect(conflictsOf([...row, cell(4, 5)]), row.toSet());
      final column = [cell(0, 7), cell(7, 7)];
      expect(conflictsOf(column), column.toSet());
      final region = [cell(0, 5), cell(3, 0)];
      expect(conflictsOf(region), region.toSet());
    });

    test('[FR-062 AC2] çapraz komşu taçların ikisi de', () {
      for (final diagonal in [
        [cell(2, 2), cell(3, 3)],
        [cell(1, 5), cell(2, 4)],
      ]) {
        final [a, b] = diagonal;
        expect(board.regions[a], isNot(board.regions[b]));
        expect(conflictsOf(diagonal), diagonal.toSet());
      }
    });

    test('tahtanın iki kenarındaki kareler komşu değildir', () {
      expect(conflictsOf([cell(0, 7), cell(2, 0)]), isEmpty);
      expect(conflictsOf([cell(1, 7), cell(3, 1)]), isEmpty);
    });

    test('kurala uyan taçlar ve çarpılar hatalı değildir', () {
      expect(conflictsOf([cell(0, 0), cell(1, 6), cell(4, 5)]), isEmpty);
      board.cells[cell(0, 1)] = cross;
      expect(board.conflicts, isEmpty);
    });
  });

  group('tamamlanma', () {
    test('Her satır, sütun ve bölgede bir taç varsa gönderilir', () {
      final board = rowBoard(10, solved);
      expect(board.canSubmit, isTrue);
      expect(board.solution, solved);
    });

    test('Eksik ya da fazla taç varsa gönderilmez', () {
      final board = rowBoard(10, solved)..cells[99] = empty;
      expect(board.conflicts, isEmpty);
      expect(board.canSubmit, isFalse);

      final extra = rowBoard(10, solved)..cells[0] = crown;
      expect(extra.canSubmit, isFalse);
    });

    test('[FR-062 AC2] Çapraz komşu iki taç varken gönderilmez', () {
      final board = rowBoard(10, [3, 0, 6, 5, 7, 4, 2, 8, 1, 9]);
      expect(board.conflicts, {26, 35});
      expect(board.canSubmit, isFalse);
    });

    test('Çarpılar sonucu değiştirmez', () {
      final board = rowBoard(10, solved)..cells[0] = cross;
      expect(board.canSubmit, isTrue);
      expect(board.solution, solved);
    });
  });

  test('Temizlenince bütün işaretler silinir', () {
    final board = rowBoard(5, [0, 2])..cells[24] = cross;
    board.clear();
    expect(board.isStarted, isFalse);
  });

  test('Saklanan tahta 0 boş, 1 çarpı, 2 taç yazar ve aynen okunur', () {
    final board = rowBoard(5, [0, 2])..cells[24] = cross;
    final json = jsonEncode(board.toJson());
    expect(json, '{"cells":[2,0,0,0,0,0,0,2,${'0,' * 16}1]}');
    final copy = QueensguardBoard.fromJson(
      size: 5,
      regions: board.regions,
      json: jsonDecode(json) as Map<String, dynamic>,
    );
    expect(copy.cells, board.cells);
    expect(copy.tap(24), isTrue, reason: 'Okunan tahta değiştirilebilir');
  });

  test('Bölge numaraları etiketlerin artan sırasıyla 1\'den başlar', () {
    final board = QueensguardBoard(size: 2, regions: const [40, 7, 40, 12]);
    expect([for (var i = 0; i < 4; i++) board.regionNumber(i)], [3, 1, 3, 2]);
  });

  group('tonlar', () {
    test('komşu bölgeler farklı tonda olan ilk dizi seçilir', () {
      expect(
        tonesOf(
          boardOf(
            '00000011 / 00000111 / 00022211 / 00222333 / 44422333 / '
            '44455566 / 44556666 / 77556666',
          ),
        ),
        [0, 1, 2, 0, 1, 3, 1, 0],
      );
    });

    test('yalnız sıradaki tona bakarak bulunamayan dizi de bulunur', () {
      expect(
        tonesOf(boardOf('443333 / 455333 / 455333 / 401123 / 411123 / 411122')),
        [0, 1, 2, 0, 2, 3],
      );
    });

    test('dört ton yetmezse komşularda en az kullanılan ton verilir', () {
      expect(tonesOf(boardOf('32012 / 13144 / 04441 / 31411 / 44410')), [
        0,
        1,
        2,
        3,
        0,
      ]);
    });
  });
}
