import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/sudoku_board.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import 'puzzle_screen.dart';
import 'sudoku_board_view.dart';

/// SCR-016: Sudoku ve Mini Sudoku.
class SudokuScreen extends PuzzleScreen<SudokuPuzzle> {
  const SudokuScreen({
    super.key,
    required super.services,
    required super.state,
    required super.puzzle,
    required super.reward,
    required super.streakBonus,
  });

  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends PuzzleScreenState<SudokuScreen, SudokuBoard> {
  int _selected = 0;
  bool _writesNotes = false;

  @override
  SudokuBoard createBoard(Map<String, dynamic>? saved) {
    final givens = widget.puzzle.givens;
    final board = saved == null
        ? SudokuBoard(givens)
        : SudokuBoard.fromJson(givens, saved);
    _selected = board.firstEmpty;
    return board;
  }

  @override
  void onWrong(SudokuBoard board) {
    board.reject();
    unawaited(save());
    if (mounted) {
      showMessage(context, 'Henüz doğru değil. Rakamlarını kontrol et.');
    }
  }

  void _onDigit(int digit) => play((board) {
    if (!_writesNotes) return board.enterDigit(_selected, digit);
    board.toggleNote(_selected, digit);
    return false;
  });

  void _onErase() => play((board) {
    board.erase(_selected);
    return false;
  });

  @override
  Widget buildBoard(SudokuBoard board) => SudokuBoardView(
    board: board,
    selected: _selected,
    onSelect: (index) => setState(() => _selected = index),
  );

  @override
  List<Widget> buildControls(SudokuBoard board) => [
    AppSegment<bool>(
      options: const [
        SelectOption(value: false, label: 'Rakam'),
        SelectOption(value: true, label: 'Not'),
      ],
      value: _writesNotes,
      onChanged: (value) => setState(() => _writesNotes = value),
    ),
    _Keypad(highest: board.size, onDigit: _onDigit, onErase: _onErase),
    Text(
      'Her satırda, sütunda ve kutuda 1–${board.size} birer kez bulunur.',
      style: AppText.secondary.copyWith(color: AppColors.textSecondary),
    ),
  ];
}

/// Rakam tuşları ve sonda silme tuşu.
class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.highest,
    required this.onDigit,
    required this.onErase,
  });

  static const int _columns = 5;

  final int highest;
  final ValueChanged<int> onDigit;
  final VoidCallback onErase;

  @override
  Widget build(BuildContext context) {
    final keys = [
      for (var digit = 1; digit <= highest; digit++)
        _Key(
          label: '$digit',
          onTap: () => onDigit(digit),
          child: Text(
            '$digit',
            style: AppText.button.copyWith(
              fontSize: 20,
              color: AppColors.primary,
            ),
          ),
        ),
      _Key(
        label: 'Sil',
        onTap: onErase,
        child: const Icon(Icons.backspace_outlined),
      ),
    ];
    return Column(
      spacing: AppSpace.sm,
      children: [
        for (var first = 0; first < keys.length; first += _columns)
          Row(
            spacing: AppSpace.sm,
            children: [
              for (var i = first; i < first + _columns; i++)
                Expanded(
                  child: i < keys.length ? keys[i] : const SizedBox.shrink(),
                ),
            ],
          ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, required this.child});

  /// Ekran okuyucudaki adı.
  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      label: label,
      onTap: onTap,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.divider, width: AppSize.line),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: AppSize.touch,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
