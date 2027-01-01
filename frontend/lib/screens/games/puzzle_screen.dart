import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/puzzle_board.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/secondary_button.dart';
import 'win_sheet.dart';

/// Bulmacanın oynandığı ekran. Tahtanın saklanması, çözümün gönderilmesi ve
/// sonuç penceresi bütün oyunlarda aynıdır.
abstract class PuzzleScreen<P extends DailyPuzzle> extends StatefulWidget {
  const PuzzleScreen({
    super.key,
    required this.services,
    required this.state,
    required this.puzzle,
    required this.reward,
    required this.streakBonus,
  });

  final AppServices services;
  final AppState state;
  final P puzzle;

  /// Kazanınca alınacak kredi; ödül alınmayacaksa 0.
  final int reward;

  /// Seri bonusu ayarı.
  final int streakBonus;
}

abstract class PuzzleScreenState<W extends PuzzleScreen, B extends PuzzleBoard>
    extends State<W> {
  /// Oturum kapanırken ekran bir kare daha çizilebilir; o sırada profil boştur.
  late final String _userId;

  /// Saklanan tahta okunana kadar `null`.
  B? _board;
  bool _submitting = false;

  /// Bulmaca bitti: çözüldü ya da günü geçti. Üstünde sonuç penceresi durur.
  bool _finished = false;

  /// Boş tahta ya da [saved] verildiyse saklanan tahta.
  B createBoard(Map<String, dynamic>? saved);

  Widget buildBoard(B board);

  /// Tahtanın altındaki düğmeler ve metinler.
  List<Widget> buildControls(B board);

  /// Sunucu çözümü yanlış buldu.
  void onWrong(B board);

  @override
  void initState() {
    super.initState();
    _userId = widget.state.profile!.id;
    unawaited(_load());
  }

  Future<void> _load() async {
    final saved = await widget.services.puzzles.load(_userId, widget.puzzle.id);
    if (!mounted) return;
    setState(() => _board = createBoard(saved));
  }

  /// Tahtayı değiştirir ve saklar. [move], çözümü değiştirdiyse `true` döner;
  /// tahta o anda tamamlanmışsa çözüm gönderilir.
  void play(bool Function(B board) move) {
    if (_submitting) return;
    final board = _board!;
    var changed = false;
    setState(() => changed = move(board));
    unawaited(save());
    if (changed && board.canSubmit) unawaited(_submit());
  }

  /// Kullanıcının hiçbir şey koymadığı tahta saklanmaz.
  Future<void> save() {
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
        board.solution,
      );
      if (result == null) {
        onWrong(board);
        _unlock();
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

  Widget _content(B board) {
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
              child: buildBoard(board),
            ),
            if (board.canSubmit && !_submitting && !_finished)
              SecondaryButton(label: 'Tekrar gönder', onPressed: _submit),
            ...buildControls(board),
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
