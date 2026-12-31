import 'package:flutter/material.dart';

import '../../models/sudoku_board.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';

/// Sudoku tahtası. Genişliğe sığan en büyük karedir; hücreleri, 9 × 9'da tam
/// sayı ölçüde olacak kadar küçülür. Mini Sudoku aynı dış ölçüyü paylaşır.
class SudokuBoardView extends StatelessWidget {
  const SudokuBoardView({
    super.key,
    required this.board,
    required this.selected,
    required this.onSelect,
  });

  /// Dış çerçevenin ve kutular arasındaki çizginin kalınlığı.
  static const double _boxLine = 2;

  final SudokuBoard board;

  /// Seçili hücrenin sırası.
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final size = board.size;
    final conflicts = board.conflicts;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - 2 * _boxLine;
        final cellSize = (width / 9).floor() * 9 / size;
        return Center(
          heightFactor: 1,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.primary, width: _boxLine),
            ),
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
        );
      },
    );
  }

  Widget _cell(int row, int column, double cellSize, Set<int> conflicts) {
    final index = row * board.size + column;
    final hasConflict = conflicts.contains(index);
    void select() => onSelect(index);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${row + 1}. satır, ${column + 1}. sütun, '
          '${_content(index, hasConflict: hasConflict)}',
      selected: index == selected,
      onTap: select,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: select,
        child: Container(
          width: cellSize,
          height: cellSize,
          decoration: BoxDecoration(
            color: index == selected
                ? AppColors.divider
                : board.sharesUnit(index, selected)
                ? AppColors.grid
                : AppColors.surface,
            border: Border(
              right: _cellLine(column + 1),
              bottom: _cellLine(row + 1),
            ),
          ),
          // Kutu çizgisi, hücre çizgisiyle kesiştiği yerde kesilmesin diye
          // onun üstüne ayrıca çizilir.
          foregroundDecoration: BoxDecoration(
            border: Border(
              right: _boxBorder(column + 1, SudokuBoard.boxWidth),
              bottom: _boxBorder(row + 1, board.boxHeight),
            ),
          ),
          child: board.cells[index] == 0
              ? _Notes(
                  digits: board.notes[index],
                  highest: board.size,
                  cellSize: cellSize,
                )
              : _Digit(
                  digit: board.cells[index],
                  isGiven: board.isGiven(index),
                  hasConflict: hasConflict,
                  cellSize: cellSize,
                ),
        ),
      ),
    );
  }

  /// [position] sıra ya da sütunun bitişindeki ince çizgi. Son sıra ve sütunda
  /// yerini dış çerçeve alır.
  BorderSide _cellLine(int position) => position == board.size
      ? BorderSide.none
      : const BorderSide(color: AppColors.divider, width: AppSize.line);

  /// [position] sıra ya da sütunun bitişindeki kutu çizgisi.
  BorderSide _boxBorder(int position, int boxLength) =>
      position == board.size || position % boxLength != 0
      ? BorderSide.none
      : const BorderSide(color: AppColors.primary, width: _boxLine);

  String _content(int index, {required bool hasConflict}) {
    final digit = board.cells[index];
    if (digit != 0) return hasConflict ? '$digit, hatalı' : '$digit';
    final notes = board.notes[index].toList()..sort();
    return notes.isEmpty ? 'boş' : 'notlar ${notes.join(', ')}';
  }
}

/// Tahtadaki yazıların, 35 birimlik hücreye göre ölçüsü. Hücreyle orantılıdır,
/// telefonun yazı boyutuyla büyümez.
double _fontSize(double size, double cellSize) => size * cellSize / 35;

class _Digit extends StatelessWidget {
  const _Digit({
    required this.digit,
    required this.isGiven,
    required this.hasConflict,
    required this.cellSize,
  });

  final int digit;
  final bool isGiven;
  final bool hasConflict;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    final color = hasConflict
        ? AppColors.error
        : isGiven
        ? AppColors.text
        : AppColors.primary;
    return Center(
      child: Text(
        '$digit',
        textScaler: TextScaler.noScaling,
        style: AppText.body.copyWith(
          fontSize: _fontSize(20, cellSize),
          color: color,
          fontWeight: isGiven ? FontWeight.w700 : FontWeight.w400,
          decoration: hasConflict ? TextDecoration.underline : null,
          decorationColor: color,
        ),
      ),
    );
  }
}

/// Aday rakamlar; her rakamın hücredeki yeri bellidir.
class _Notes extends StatelessWidget {
  const _Notes({
    required this.digits,
    required this.highest,
    required this.cellSize,
  });

  static const double _maxFontSize = 10;

  final Set<int> digits;

  /// Yazılabilecek en büyük rakam.
  final int highest;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    if (digits.isEmpty) return const SizedBox.shrink();
    final fontSize = _fontSize(_maxFontSize, cellSize);
    final style = AppText.body.copyWith(
      fontSize: fontSize > _maxFontSize ? _maxFontSize : fontSize,
      height: 1,
      color: AppColors.primary,
    );
    return Column(
      children: [
        for (var first = 1; first <= highest; first += 3)
          Expanded(
            child: Row(
              children: [
                for (var digit = first; digit < first + 3; digit++)
                  Expanded(
                    child: Center(
                      child: digits.contains(digit)
                          ? Text(
                              '$digit',
                              textScaler: TextScaler.noScaling,
                              style: style,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
