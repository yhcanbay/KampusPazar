import 'package:flutter/material.dart';

import '../../models/queensguard_board.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/crown_icon.dart';

/// Queensguard tahtası. Genişliğe sığan en büyük karedir; kareleri, 8 × 8'de
/// tam sayı ölçüde olacak kadar küçülür. Bütün boyutlar aynı dış ölçüyü
/// paylaşır.
class QueensguardBoardView extends StatelessWidget {
  const QueensguardBoardView({
    super.key,
    required this.board,
    required this.onTap,
  });

  /// Dış çerçevenin ve bölgeler arasındaki çizginin kalınlığı.
  static const double _regionLine = 2;

  final QueensguardBoard board;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final size = board.size;
    final conflicts = board.conflicts;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 2 * _regionLine;
        final cellSize = (width / 8).floor() * 8 / size;
        return Center(
          heightFactor: 1,
          child: CustomPaint(
            painter: _BoardPainter(board, cellSize),
            child: Padding(
              padding: const EdgeInsets.all(_regionLine),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var row = 0; row < size; row++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var column = 0; column < size; column++)
                          _cell(row, column, cellSize, conflicts),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _cell(int row, int column, double cellSize, Set<int> conflicts) {
    final index = row * board.size + column;
    final mark = board.cells[index];
    final hasConflict = conflicts.contains(index);
    void tap() => onTap(index);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${row + 1}. satır, ${column + 1}. sütun, '
          '${board.regionNumber(index)}. bölge, '
          '${mark.label}${hasConflict ? ', hatalı' : ''}',
      onTap: tap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        child: SizedBox.square(
          dimension: cellSize,
          child: switch (mark) {
            QueensguardMark.empty => null,
            QueensguardMark.cross => const CustomPaint(
              painter: _CrossPainter(),
            ),
            QueensguardMark.crown => Center(
              child: CrownIcon(
                size: cellSize * 0.6,
                color: hasConflict ? AppColors.note : AppColors.primary,
                isUnderlined: hasConflict,
              ),
            ),
          },
        ),
      ),
    );
  }
}

/// Bölgelerin zemini, kare ve bölge çizgileri, dış çerçeve.
class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.board, this.cellSize);

  static const double _line = QueensguardBoardView._regionLine;

  /// [QueensguardBoard.tone] sırasıyla.
  static const _tones = [
    AppColors.surface,
    AppColors.grid,
    AppColors.navBorder,
    AppColors.divider,
  ];

  final QueensguardBoard board;
  final double cellSize;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(_line, _line);
    for (var index = 0; index < board.cells.length; index++) {
      _paintGround(canvas, index);
    }
    // Bölge çizgileri, kare çizgileriyle kesiştikleri yerde kesilmesin diye
    // onların üstüne çizilir.
    for (final ofRegions in [false, true]) {
      for (var index = 0; index < board.cells.length; index++) {
        _paintLines(canvas, index, ofRegions: ofRegions);
      }
    }
    canvas
      ..restore()
      ..drawRect(
        (Offset.zero & size).deflate(_line / 2),
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = _line,
      );
  }

  Rect _rect(int index) =>
      Offset(index % board.size * cellSize, index ~/ board.size * cellSize) &
      Size.square(cellSize);

  Color _ground(int index) => _tones[board.tone(index)];

  void _paintGround(Canvas canvas, int index) => canvas.drawRect(
    _rect(index),
    Paint()
      ..color = _ground(index)
      // Yan yana karelerin arasından kâğıt görünmesin.
      ..isAntiAlias = false,
  );

  /// Karenin sağ ve alt çizgisi. Son satır ve sütunda yerini dış çerçeve alır.
  void _paintLines(Canvas canvas, int index, {required bool ofRegions}) {
    final rect = _rect(index);
    final thickness = ofRegions ? _line : AppSize.line;
    // Bölge çizgileri köşelerde birleşsin diye başından uzatılır.
    final lead = ofRegions ? _line : 0.0;
    final paint = Paint()..color = ofRegions ? AppColors.primary : _thin(index);

    bool isDrawn(int next) =>
        (board.regions[index] != board.regions[next]) == ofRegions;

    if (index % board.size < board.size - 1 && isDrawn(index + 1)) {
      canvas.drawRect(
        Rect.fromLTRB(
          rect.right - thickness,
          rect.top - lead,
          rect.right,
          rect.bottom,
        ),
        paint,
      );
    }
    final below = index + board.size;
    if (below < board.cells.length && isDrawn(below)) {
      canvas.drawRect(
        Rect.fromLTRB(
          rect.left - lead,
          rect.bottom - thickness,
          rect.right,
          rect.bottom,
        ),
        paint,
      );
    }
  }

  /// Zeminiyle aynı renkteki çizgi görünmez; orada beyazı kullanılır.
  Color _thin(int index) => _ground(index) == AppColors.divider
      ? AppColors.surface
      : AppColors.divider;

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.board != board || old.cellSize != cellSize;
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = size.width * 0.35;
    final end = size.width * 0.65;
    final paint = Paint()
      ..color = AppColors.textSecondary
      ..strokeWidth = AppSize.line;
    canvas
      ..drawLine(Offset(start, start), Offset(end, end), paint)
      ..drawLine(Offset(start, end), Offset(end, start), paint);
  }

  @override
  bool shouldRepaint(_CrossPainter old) => false;
}
