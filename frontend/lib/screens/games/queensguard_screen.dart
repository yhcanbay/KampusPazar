import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/queensguard_board.dart';
import '../../services/app_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/secondary_button.dart';
import 'puzzle_screen.dart';
import 'queensguard_board_view.dart';

/// SCR-017: Queensguard.
class QueensguardScreen extends PuzzleScreen<QueensguardPuzzle> {
  const QueensguardScreen({
    super.key,
    required super.services,
    required super.state,
    required super.puzzle,
    required super.reward,
    required super.streakBonus,
  });

  @override
  State<QueensguardScreen> createState() => _QueensguardScreenState();
}

class _QueensguardScreenState
    extends PuzzleScreenState<QueensguardScreen, QueensguardBoard> {
  @override
  QueensguardBoard createBoard(Map<String, dynamic>? saved) {
    final QueensguardPuzzle(:size, :regions) = widget.puzzle;
    return saved == null
        ? QueensguardBoard(size: size, regions: regions)
        : QueensguardBoard.fromJson(size: size, regions: regions, json: saved);
  }

  /// Tahta gönderilmeden önce sunucudaki kurallarla denetlendiği için bu yanıt
  /// beklenmez.
  @override
  void onWrong(QueensguardBoard board) {
    if (mounted) {
      showError(context, const AppException(AppErrorCode.unexpected));
    }
  }

  Future<void> _clear() async {
    final confirmed = await confirmAction(
      context,
      question: 'Bütün taçlar ve çarpılar silinsin mi?',
      confirmLabel: 'Temizle',
    );
    if (!confirmed || !mounted) return;
    play((board) {
      board.clear();
      return false;
    });
  }

  @override
  Widget buildBoard(QueensguardBoard board) => QueensguardBoardView(
    board: board,
    onTap: (index) => play((board) => board.tap(index)),
  );

  @override
  List<Widget> buildControls(QueensguardBoard board) => [
    Text(
      'Her satırda, her sütunda ve kalın çizgiyle ayrılan her bölgede bir taç '
      'olmalı. Taçlar çapraz da olsa yan yana gelemez.',
      style: AppText.body.copyWith(color: AppColors.text),
    ),
    Text(
      'Bir kez dokun: çarpı. İki kez dokun: taç. Üçüncü dokunuş temizler.',
      style: AppText.secondary.copyWith(color: AppColors.textSecondary),
    ),
    SecondaryButton(
      label: 'Tahtayı temizle',
      onPressed: board.isStarted ? _clear : null,
    ),
  ];
}
