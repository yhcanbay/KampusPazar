import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/sudoku_board.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/secondary_button.dart';
import 'sudoku_board_view.dart';
import 'win_sheet.dart';

/// SCR-016: Sudoku ve Mini Sudoku.
class SudokuScreen extends StatefulWidget {
  const SudokuScreen({
    super.key,
    required this.services,
    required this.state,
    required this.puzzle,
    required this.reward,
    required this.streakBonus,
  });

  final AppServices services;
  final AppState state;
  final DailyPuzzle puzzle;

  /// Kazanınca alınacak kredi; ödül alınmayacaksa 0.
  final int reward;

  /// Seri bonusu ayarı.
  final int streakBonus;

  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends State<SudokuScreen> {
  /// Oturum kapanırken ekran bir kare daha çizilebilir; o sırada profil boştur.
  late final String _userId;

  /// Saklanan tahta okunana kadar `null`.
  SudokuBoard? _board;
  int _selected = 0;
  bool _writesNotes = false;
  bool _submitting = false;

  /// Bulmaca bitti: çözüldü ya da günü geçti. Üstünde sonuç penceresi durur.
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _userId = widget.state.profile!.id;
    unawaited(_load());
  }

  Future<void> _load() async {
    final givens = widget.puzzle.givens;
    final saved = await widget.services.puzzles.load(_userId, widget.puzzle.id);
    if (!mounted) return;
    final board = saved == null
        ? SudokuBoard(givens)
        : SudokuBoard.fromJson(givens, saved);
    setState(() {
      _board = board;
      _selected = board.firstEmpty;
    });
  }

  void _onDigit(int digit) {
    if (_submitting) return;
    final board = _board!;
    var digitChanged = false;
    setState(() {
      if (_writesNotes) {
        board.toggleNote(_selected, digit);
      } else {
        digitChanged = board.enterDigit(_selected, digit);
      }
    });
    unawaited(_save());
    if (digitChanged && board.isComplete) unawaited(_submit());
  }

  void _onErase() {
    if (_submitting) return;
    setState(() => _board!.erase(_selected));
    unawaited(_save());
  }

  /// Kullanıcının hiçbir şey yazmadığı tahta saklanmaz.
  Future<void> _save() {
    final board = _board!;
    final store = widget.services.puzzles;
    return board.isStarted
        ? store.save(_userId, widget.puzzle.id, board.toJson())
        : _forget();
  }

  Future<void> _forget() =>
      widget.services.puzzles.remove(_userId, widget.puzzle.id);

  Future<void> _submit() async {
    final board = _board!;
    setState(() => _submitting = true);
    Widget sheet;
    try {
      final result = await widget.services.games.submit(
        widget.puzzle.id,
        board.cells,
      );
      if (result == null) {
        board.reject();
        unawaited(_save());
        _unlock();
        if (mounted) {
          showMessage(context, 'Henüz doğru değil. Rakamlarını kontrol et.');
        }
        return;
      }
      unawaited(widget.state.refreshCounters());
      unawaited(_refreshProfile());
      sheet = WinSheet(result: result, streakBonus: widget.streakBonus);
    } on AppException catch (error) {
      if (error.code != AppErrorCode.puzzleExpired) {
        _unlock();
        if (mounted) showError(context, error);
        return;
      }
      sheet = const ExpiredSheet();
    }

    await _forget();
    _finished = true;
    _unlock();
    if (!mounted) return;
    await showAppSheet<void>(context, (_) => sheet);
    // Pencere nasıl kapanırsa kapansın Oyunlar ekranına dönülür.
    if (mounted) Navigator.pop(context);
  }

  void _unlock() {
    if (mounted) setState(() => _submitting = false);
  }

  Future<void> _refreshProfile() async {
    try {
      await widget.state.refreshProfile();
    } on AppException {
      // Oyunlar ekranı açılınca yeniden okur.
    }
  }

  @override
  Widget build(BuildContext context) {
    final board = _board;
    final puzzle = widget.puzzle;
    return PopScope(
      canPop: !_submitting,
      child: PageScaffold.list(
        title: puzzle.gameName,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.md),
            child: Text(
              puzzleSubtitle(puzzle, reward: widget.reward),
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
        body: board == null
            ? const LoadingView()
            : Stack(
                children: [
                  _content(board),
                  if (_submitting)
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _content(SudokuBoard board) {
    final canResend =
        board.isComplete && !board.isRejected && !_submitting && !_finished;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.lg)
          .add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
      child: AbsorbPointer(
        absorbing: _submitting,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            Padding(
              // Tahtanın iki yanında ekranın kenarına kadar 20 birim kalır.
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.xl - AppSpace.lg,
              ),
              child: SudokuBoardView(
                board: board,
                selected: _selected,
                onSelect: (index) => setState(() => _selected = index),
              ),
            ),
            if (canResend)
              SecondaryButton(label: 'Tekrar gönder', onPressed: _submit),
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
              'Her satırda, sütunda ve kutuda 1–${board.size} birer kez '
              'bulunur.',
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Orta · 2 kredi"; ödül alınmayacaksa yalnız "Orta".
String puzzleSubtitle(DailyPuzzle puzzle, {required int reward}) {
  final difficulty = puzzle.difficulty.label;
  return reward > 0 ? '$difficulty · ${creditText(reward)}' : difficulty;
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
