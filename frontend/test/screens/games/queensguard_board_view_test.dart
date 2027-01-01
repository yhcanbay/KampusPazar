import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/queensguard_board.dart';
import 'package:kampusmentor/screens/games/queensguard_board_view.dart';
import 'package:kampusmentor/theme/app_colors.dart';

import '../../support/fake_game_service.dart';

/// Tahtanın çizimini nokta nokta denetler. 8 × 8 tahta 316 birimdir: 2 birim
/// çerçeve ve 39 birimlik kareler.
void main() {
  const cell = 39;
  const frame = 2;
  final puzzle = queensguardPuzzle();

  late ByteData pixels;
  late int width;

  Future<void> draw(WidgetTester tester, QueensguardBoard board) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 320,
            child: UnconstrainedBox(
              constrainedAxis: Axis.horizontal,
              child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                  color: const Color(0xFFFF00FF),
                  child: QueensguardBoardView(board: board, onTap: (_) {}),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      width = image.width;
      pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      ))!;
      image.dispose();
    });
  }

  /// Tahtanın sol üst köşesine göre noktanın rengi. Tahta ortalı olduğu için
  /// solunda 2 birim boşluk vardır.
  Color at(int x, int y) {
    final offset = (y * width + x + 2) * 4;
    return Color.fromARGB(
      pixels.getUint8(offset + 3),
      pixels.getUint8(offset),
      pixels.getUint8(offset + 1),
      pixels.getUint8(offset + 2),
    );
  }

  /// [row] ve [column] karesinin sol üst köşesinden ([dx], [dy]) uzaktaki nokta.
  Color inCell(int row, int column, int dx, int dy) =>
      at(frame + column * cell + dx, frame + row * cell + dy);

  testWidgets('bölge zeminleri, kareler tam birleşir', (tester) async {
    await draw(
      tester,
      QueensguardBoard(size: puzzle.size, regions: puzzle.regions),
    );
    const tones = [
      AppColors.surface,
      AppColors.grid,
      AppColors.navBorder,
      AppColors.surface,
      AppColors.grid,
      AppColors.divider,
      AppColors.grid,
      AppColors.surface,
    ];
    for (var row = 0; row < 8; row++) {
      for (var column = 0; column < 8; column++) {
        final tone = tones[puzzle.regions[row * 8 + column]];
        expect(inCell(row, column, 3, 3), tone, reason: '$row, $column');
        expect(inCell(row, column, 35, 35), tone, reason: '$row, $column');
      }
    }
  });

  testWidgets('dış çerçeve 2 birimdir', (tester) async {
    await draw(
      tester,
      QueensguardBoard(size: puzzle.size, regions: puzzle.regions),
    );
    for (final edge in [0, 1, 314, 315]) {
      expect(at(edge, 20), AppColors.primary, reason: 'x $edge');
      expect(at(20, edge), AppColors.primary, reason: 'y $edge');
    }
    for (final inner in [2, 313]) {
      expect(at(inner, 20), isNot(AppColors.primary));
      expect(at(20, inner), isNot(AppColors.primary));
    }
    expect(at(-1, 20), const Color(0xFFFF00FF));
  });

  testWidgets('[D-127] kare çizgisi 1 birimdir, en koyu bölgede beyazdır', (
    tester,
  ) async {
    await draw(
      tester,
      QueensguardBoard(size: puzzle.size, regions: puzzle.regions),
    );
    // Beyaz bölgede (0,0)–(0,1) ve (0,0)–(1,0).
    expect(inCell(0, 0, 38, 10), AppColors.divider);
    expect(inCell(0, 0, 37, 10), AppColors.surface);
    expect(inCell(0, 0, 10, 38), AppColors.divider);
    expect(inCell(0, 0, 10, 37), AppColors.surface);
    // En koyu bölgede (5,3)–(5,4) ve (5,3)–(6,3).
    expect(inCell(5, 3, 38, 10), AppColors.surface);
    expect(inCell(5, 3, 37, 10), AppColors.divider);
    expect(inCell(5, 3, 10, 38), AppColors.surface);
    expect(inCell(5, 3, 10, 37), AppColors.divider);
  });

  testWidgets('bölge çizgisi 2 birimdir ve köşede kesilmez', (tester) async {
    await draw(
      tester,
      QueensguardBoard(size: puzzle.size, regions: puzzle.regions),
    );
    // (0,5)–(0,6) ve (1,3)–(2,3).
    for (final depth in [37, 38]) {
      expect(inCell(0, 5, depth, 10), AppColors.primary);
      expect(inCell(1, 3, 10, depth), AppColors.primary);
    }
    expect(inCell(0, 5, 36, 10), AppColors.surface);
    expect(inCell(0, 6, 0, 10), AppColors.grid);
    // (6,4), üç komşusu başka bölgede olan bir köşedir; iki çizgi (5,3)
    // karesinin sağ alt köşesinde birleşir.
    for (final (dx, dy) in [(37, 37), (38, 37), (37, 38), (38, 38)]) {
      expect(inCell(5, 3, dx, dy), AppColors.primary, reason: '$dx, $dy');
    }
  });

  testWidgets('çarpı iki ince çizgidir; taç ortalıdır', (tester) async {
    final board = QueensguardBoard(size: puzzle.size, regions: puzzle.regions)
      ..cells[0] = QueensguardMark.cross
      ..cells[10] = QueensguardMark.crown;
    await draw(tester, board);
    final cross = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == '1. satır, 1. sütun, 1. bölge, çarpı',
    );
    const start = cell * 0.35;
    const end = cell * 0.65;
    expect(
      tester.renderObject(
        find.descendant(of: cross, matching: find.byType(CustomPaint)),
      ),
      paints
        ..line(
          p1: const Offset(start, start),
          p2: const Offset(end, end),
          color: AppColors.textSecondary,
          strokeWidth: 1,
        )
        ..line(
          p1: const Offset(start, end),
          p2: const Offset(end, start),
          color: AppColors.textSecondary,
          strokeWidth: 1,
        ),
    );
    expect(inCell(1, 2, 19, 19), AppColors.primary);
    expect(inCell(1, 2, 19, 30), AppColors.surface);
  });
}
