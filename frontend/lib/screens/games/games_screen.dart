import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/economy_setting.dart';
import '../../models/profile.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/crown_icon.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/reload_on_return.dart';
import 'puzzle_screen.dart';
import 'queensguard_screen.dart';
import 'sudoku_screen.dart';

/// Ekranın gösterdiği veri; [started], yarım kalan bulmacaların kimlikleridir.
typedef _Data = ({
  TodayGames today,
  Map<String, int> settings,
  Set<String> started,
});

/// SCR-015: günün bulmacaları ve seri.
class GamesScreen extends StatefulWidget {
  const GamesScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> with ReloadOnReturn {
  static const _title = 'Günün bulmacaları';

  /// Oturum kapanırken ekran bir kare daha çizilebilir; o sırada profil boştur.
  late final String _userId;

  _Data? _data;
  AppException? _error;

  /// Gönderilen okumaların sayısı; yalnız sonuncusunun yanıtı gösterilir.
  int _requests = 0;

  @override
  void initState() {
    super.initState();
    _userId = widget.state.profile!.id;
    unawaited(reload());
  }

  @override
  Future<void> reload() async {
    final request = ++_requests;
    final services = widget.services;
    _Data? data;
    AppException? failure;
    try {
      late TodayGames today;
      late Map<String, int> settings;
      await Future.wait([
        services.games.fetchToday().then((value) => today = value),
        services.economy.fetchSettings().then((value) => settings = value),
        widget.state.refreshProfile(),
      ]);
      await _cleanStore(today);
      data = (
        today: today,
        settings: settings,
        started: await _startedOf(today),
      );
    } on AppException catch (error) {
      failure = error;
      // Tahta bağlantısız da değişmiş olabilir.
      if (_data case final old?) {
        data = (
          today: old.today,
          settings: old.settings,
          started: await _startedOf(old.today),
        );
      }
    }
    if (!mounted || request != _requests) return;
    setState(() {
      _data = data;
      _error = failure;
    });
    if (failure != null && data != null) showError(context, failure);
  }

  /// Geçmiş günlerin ve kazanılan bulmacaların tahtalarını siler.
  Future<void> _cleanStore(TodayGames today) async {
    final store = widget.services.puzzles;
    await store.removeOthers([
      for (final game in today.games) ?game.puzzle?.id,
    ]);
    for (final TodayGame(:puzzle, :solved) in today.games) {
      if (puzzle != null && solved) await store.remove(_userId, puzzle.id);
    }
  }

  Future<Set<String>> _startedOf(TodayGames today) async => {
    for (final TodayGame(:puzzle) in today.games)
      if (puzzle != null &&
          await widget.services.puzzles.load(_userId, puzzle.id) != null)
        puzzle.id,
  };

  void _retry() {
    setState(() => _error = null);
    unawaited(reload());
  }

  void _open(DailyPuzzle puzzle, _Data data) {
    if (puzzle.date != turkeyToday(now: widget.now)) {
      unawaited(reload());
      return;
    }
    final reward = data.today.nextReward(data.settings);
    final streakBonus = data.settings[EconomySetting.streakBonus.key]!;
    unawaited(
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => switch (puzzle) {
            SudokuPuzzle() => SudokuScreen(
              services: widget.services,
              state: widget.state,
              puzzle: puzzle,
              reward: reward,
              streakBonus: streakBonus,
            ),
            QueensguardPuzzle() => QueensguardScreen(
              services: widget.services,
              state: widget.state,
              puzzle: puzzle,
              reward: reward,
              streakBonus: streakBonus,
            ),
          },
        ),
      ),
    );
  }

  String _statusOf(TodayGame game, _Data data) {
    final puzzle = game.puzzle;
    if (puzzle == null) return 'Bugün bu bulmaca yok.';
    final difficulty = puzzle.difficulty.label;
    if (game.solved) return '$difficulty · Çözüldü';
    if (data.started.contains(puzzle.id)) return '$difficulty · Yarım kaldı';
    return puzzleSubtitle(puzzle, reward: data.today.nextReward(data.settings));
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return PageScaffold.list(
        title: _title,
        body: _error == null
            ? const LoadingView()
            : ErrorView(error: _error!, onRetry: _retry),
      );
    }
    final games = data.today.games;
    return PageScaffold(
      title: _title,
      onRefresh: reload,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) {
              final profile = widget.state.profile;
              return profile == null
                  ? const SizedBox.shrink()
                  : _Streak(
                      profile: profile,
                      days: data.settings[EconomySetting.streakDays.key]!,
                      bonus: data.settings[EconomySetting.streakBonus.key]!,
                      now: widget.now,
                    );
            },
          ),
          const SizedBox(height: 22),
          if (games.isEmpty)
            const EmptyView(
              icon: Icons.extension_outlined,
              text: 'Şu an oynanacak bulmaca yok.',
            )
          else ...[
            for (final game in games)
              _GameRow(
                game: game,
                status: _statusOf(game, data),
                onTap: switch (game.puzzle) {
                  final puzzle? when !game.solved => () => _open(puzzle, data),
                  _ => null,
                },
              ),
            const Divider(),
          ],
          const SizedBox(height: AppSpace.lg),
          Text(
            "Yeni bulmacalar her gece 00.00'da gelir.",
            textAlign: TextAlign.center,
            style: AppText.secondary.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Serinin durumu ve günlerinin kareleri.
class _Streak extends StatelessWidget {
  const _Streak({
    required this.profile,
    required this.days,
    required this.bonus,
    required this.now,
  });

  final Profile profile;

  /// Seri uzunluğu ve bonusu ayarları.
  final int days;
  final int bonus;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    final streak = profile.activeStreak(now: now);
    final isCompleted = profile.streakCompletedToday(now: now);
    // Seri uzunluğu düşürüldüyse bile seri ancak sonraki kazanmada tamamlanır.
    final filled = isCompleted ? days : math.min(streak, days - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            isCompleted
                ? 'Serini tamamladın'
                : streak > 0
                ? 'Serin $streak gün'
                : 'Serin yok',
            style: AppText.title.copyWith(color: AppColors.primary),
          ),
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          isCompleted
              ? 'Yarın yeni bir seriye başlayabilirsin.'
              : streakGoalText(streak, days: days, bonus: bonus),
          style: AppText.body.copyWith(color: AppColors.text),
        ),
        const SizedBox(height: 14),
        // Başlık ve açıklama aynı bilgiyi verir.
        ExcludeSemantics(
          child: Wrap(
            // Komşu karelerin kenarı ortaktır.
            spacing: -AppSize.line,
            runSpacing: -AppSize.line,
            children: [
              for (var day = 1; day <= days; day++)
                _DaySquare(day: day, isFilled: day <= filled),
            ],
          ),
        ),
      ],
    );
  }
}

class _DaySquare extends StatelessWidget {
  const _DaySquare({required this.day, required this.isFilled});

  static const double _size = 40;

  final int day;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isFilled ? AppColors.primary : AppColors.surface,
        border: Border.all(color: AppColors.primary, width: AppSize.line),
      ),
      child: isFilled
          ? const Icon(Icons.check, size: 22, color: AppColors.onPrimary)
          : Text(
              '$day',
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
    );
  }
}

/// Bir oyunun satırı. [onTap] boşsa bulmaca açılamaz.
class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.game,
    required this.status,
    required this.onTap,
  });

  static const double _iconBox = 44;
  static const double _verticalPadding = 14;

  final TodayGame game;
  final String status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isMissing = game.puzzle == null;
    final color = isMissing ? AppColors.textSecondary : AppColors.primary;
    return Semantics(
      container: true,
      button: onTap != null,
      child: Material(
        type: MaterialType.transparency,
        shape: const Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
            child: Row(
              spacing: AppSpace.md,
              children: [
                Container(
                  width: _iconBox,
                  height: _iconBox,
                  decoration: const BoxDecoration(
                    color: AppColors.navBorder,
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.sm),
                    ),
                  ),
                  child: Center(
                    child: switch (game.game) {
                      Game.sudoku => Icon(Icons.grid_on, color: color),
                      Game.sudokuMini => Icon(Icons.grid_view, color: color),
                      Game.queensguard => CrownIcon(
                        size: AppSize.icon,
                        color: color,
                      ),
                    },
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        game.name,
                        style: AppText.item.copyWith(color: color),
                      ),
                      Text(
                        status,
                        style: AppText.secondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (game.solved)
                  const Icon(Icons.check_circle, color: AppColors.primary)
                else if (!isMissing)
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
