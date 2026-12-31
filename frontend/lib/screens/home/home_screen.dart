import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/daily_puzzle.dart';
import '../../models/economy_setting.dart';
import '../../models/listing.dart';
import '../../models/profile.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../games/games_screen.dart';
import '../listings/listing_detail_screen.dart';
import '../listings/listing_form_screen.dart';
import '../listings/listing_list_item.dart';

/// Ekranın bakiye ve seri dışındaki verisi; [day], okunduğu gündür.
typedef _Data = ({
  List<Listing> requests,
  int helpedCount,
  TodayGames today,
  Map<String, int> settings,
  String day,
});

/// SCR-028: uygulamanın ana ekranı; Defter sekmesidir.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with ReloadOnReturn {
  static const double _topSpace = AppSpace.md;
  static const double _sectionSpace = 26;

  late final AppLifecycleListener _lifecycle;

  _Data? _data;
  AppException? _error;

  /// Gönderilen okumaların sayısı; yalnız sonuncusunun yanıtı gösterilir.
  int _requests = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reloadOnNewDay);
    unawaited(reload());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Görünmeyen ekran, dönülünce zaten yenilenir.
  void _reloadOnNewDay() {
    final data = _data;
    if (data == null || data.day == turkeyToday(now: widget.now)) return;
    final isVisible =
        Visibility.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);
    if (isVisible) unawaited(reload());
  }

  @override
  Future<void> reload() async {
    final services = widget.services;
    final state = widget.state;
    // Oturum kapanırken ekran bir kare daha yaşayabilir.
    final departmentId = state.profile?.department.id;
    if (departmentId == null) return;

    final request = ++_requests;
    final day = turkeyToday(now: widget.now);
    try {
      late List<Listing> requests;
      late int helpedCount;
      late TodayGames today;
      late Map<String, int> settings;
      await Future.wait([
        services.home
            .fetchDepartmentRequests(departmentId)
            .then((value) => requests = value),
        services.home.fetchHelpedThisWeek().then(
          (value) => helpedCount = value,
        ),
        services.games.fetchToday().then((value) => today = value),
        services.economy.fetchSettings().then((value) => settings = value),
        state.refreshProfile(),
        state.refreshCounters().then((balanceError) {
          if (balanceError != null) throw balanceError;
        }),
      ]);
      if (!mounted || request != _requests) return;
      setState(() {
        _error = null;
        _data = (
          requests: requests,
          helpedCount: helpedCount,
          today: today,
          settings: settings,
          day: day,
        );
      });
    } on AppException catch (error) {
      if (!mounted || request != _requests) return;
      if (_data == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    }
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(reload());
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  void _openRequests() => widget.state.openListings(type: ListingType.request);

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return PageScaffold.list(
      body: data == null
          ? _error == null
                ? const LoadingView()
                : ErrorView(error: _error!, onRetry: _retry)
          : RefreshIndicator(
              elevation: 0,
              onRefresh: reload,
              child: ListenableBuilder(
                listenable: widget.state,
                builder: (context, _) {
                  final profile = widget.state.profile;
                  return profile == null
                      ? const SizedBox.shrink()
                      : _content(data, profile);
                },
              ),
            ),
    );
  }

  Widget _content(_Data data, Profile profile) {
    final services = widget.services;
    final state = widget.state;
    return ListView(
      padding: EdgeInsets.zero,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const MarginRow.empty(child: SizedBox(height: _topSpace)),
        MarginRow.today(
          now: widget.now,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _Balance(state.balance!)),
              NotificationBell(services: services, state: state),
            ],
          ),
        ),
        MarginRow.empty(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (data.helpedCount > 0)
                Text(
                  'Bu hafta ${data.helpedCount} kişiye yardım ettin',
                  style: AppText.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(height: AppSpace.lg),
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  PrimaryButton(
                    label: 'Yardım iste',
                    onPressed: () => _open(
                      ListingFormScreen(services: services, state: state),
                    ),
                  ),
                  SecondaryButton(
                    label: 'İstekleri gör',
                    onPressed: _openRequests,
                  ),
                ],
              ),
              const SizedBox(height: _sectionSpace),
              Semantics(
                // Ayrı okunur; yoksa düğmelerden önce, haftalık satırla birlikte
                // okunurdu.
                container: true,
                header: true,
                child: Text(
                  'Bölümünden istekler',
                  style: AppText.section.copyWith(color: AppColors.text),
                ),
              ),
            ],
          ),
        ),
        if (data.requests.isEmpty)
          MarginRow.empty(
            child: EmptyView(
              icon: Icons.menu_book_outlined,
              text: 'Bölümünde henüz istek yok.',
              actionLabel: 'Bütün istekleri gör',
              onAction: _openRequests,
            ),
          )
        else
          for (final (index, listing) in data.requests.indexed)
            ListingListItem(
              listing: listing,
              lines: [listing.owner.fullName],
              divider: index > 0,
              now: widget.now,
              onTap: () => _open(
                ListingDetailScreen(
                  services: services,
                  state: state,
                  listingId: listing.id,
                ),
              ),
            ),
        MarginRow.icon(
          icon: Icons.extension_outlined,
          color: AppColors.note,
          child: _PuzzleRow(
            title: _puzzleTitle(data),
            goal: _puzzleGoal(data, profile),
            onTap: () => _open(GamesScreen(services: services, state: state)),
          ),
        ),
        const MarginRow.empty(child: SizedBox(height: AppSpace.lg)),
      ],
    );
  }

  /// Günün bütün bulmacaları çözüldü mü? Bugün hiç bulmaca yoksa hayır.
  bool _isAllSolved(_Data data) {
    final available = data.today.games.where((game) => game.puzzle != null);
    return available.isNotEmpty && available.every((game) => game.solved);
  }

  String _puzzleTitle(_Data data) {
    final reward = data.today.nextReward(data.settings);
    return reward == 0 || _isAllSolved(data)
        ? 'Günün bulmacası'
        : 'Günün bulmacası, ${creditText(reward)}';
  }

  String _puzzleGoal(_Data data, Profile profile) {
    if (_isAllSolved(data)) return 'Bugünkü bulmacaları bitirdin.';
    if (profile.streakCompletedToday(now: widget.now)) {
      return 'Serini tamamladın. Yarın yeni bir seriye başlayabilirsin.';
    }
    final streak = profile.activeStreak(now: widget.now);
    final goal = streakGoalText(
      streak,
      days: data.settings[EconomySetting.streakDays.key]!,
      bonus: data.settings[EconomySetting.streakBonus.key]!,
    );
    return streak == 0 ? goal : 'Serin $streak gün. $goal';
  }
}

/// "240 kredi"; sayı büyüktür.
class _Balance extends StatelessWidget {
  const _Balance(this.balance);

  final int balance;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          text: '$balance',
          style: AppText.display,
          children: [TextSpan(text: ' kredi', style: AppText.body)],
        ),
        style: const TextStyle(color: AppColors.primary),
      ),
    );
  }
}

/// Oyunlar ekranını açan satır.
class _PuzzleRow extends StatelessWidget {
  const _PuzzleRow({
    required this.title,
    required this.goal,
    required this.onTap,
  });

  static const double _verticalPadding = 14;

  final String title;

  /// Serinin durumu ya da günün bittiği.
  final String goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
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
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: AppText.body.copyWith(color: AppColors.note),
                      ),
                      Text(
                        goal,
                        style: AppText.secondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.note),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
