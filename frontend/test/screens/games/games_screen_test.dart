import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/app.dart';
import 'package:kampusmentor/models/daily_puzzle.dart';
import 'package:kampusmentor/screens/games/games_screen.dart';
import 'package:kampusmentor/screens/games/queensguard_screen.dart';
import 'package:kampusmentor/screens/games/sudoku_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/crown_icon.dart';
import 'package:kampusmentor/widgets/format.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_economy_service.dart';
import '../../support/fake_game_service.dart';
import '../../support/pump_app.dart';

/// Türkiye'de 20 Aralık 2026, 14.30.
final sunday = DateTime.utc(2026, 12, 20, 11, 30);

void main() {
  late FakeAuthService auth;
  late FakeEconomyService economy;
  late FakeGameService games;
  late DateTime time;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService(hasSession: true)
      ..profile = withStreak(5, '2026-12-19');
    economy = FakeEconomyService();
    games = FakeGameService();
    time = sunday;
  });

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(tester, auth, economy: economy, games: games, scale: scale);
    await openScreen(
      tester,
      (services, state) =>
          GamesScreen(services: services, state: state, now: () => time),
    );
  }

  Future<List<String>> storedKeys() async =>
      (await SharedPreferences.getInstance()).getKeys().toList()..sort();

  /// Seri kareleri sırasıyla; dolu kare "+", boş kare sayısıyla yazılır.
  String squares(WidgetTester tester) => tester
      .widgetList(
        find.descendant(
          of: find.byType(Wrap),
          matching: find.byWidgetPredicate((w) => w is Icon || w is Text),
        ),
      )
      .map((widget) => widget is Text ? widget.data! : '+')
      .join(' ');

  group('yerleşim', () {
    testWidgets('SCR-015 seri, kareler ve oyun satırları', (tester) async {
      await open(tester);

      expect(find.text('Günün bulmacaları'), findsOneWidget);
      expect(find.text('Serin 5 gün'), findsOneWidget);
      expect(find.text('2 gün daha oyna, 50 kredi kazan.'), findsOneWidget);
      expect(squares(tester), '+ + + + + 6 7');
      expect(find.text('Sudoku'), findsOneWidget);
      expect(find.text('Orta · 2 kredi'), findsOneWidget);
      expect(find.text('Mini Sudoku'), findsOneWidget);
      expect(find.text('Kolay · 2 kredi'), findsOneWidget);
      expect(find.byIcon(Icons.grid_on), findsOneWidget);
      expect(find.byIcon(Icons.grid_view), findsOneWidget);
      expect(find.text('Queensguard'), findsOneWidget);
      expect(find.text('Zor · 2 kredi'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(3));
      expect(
        find.text("Yeni bulmacalar her gece 00.00'da gelir."),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('Sudoku')).dy,
        lessThan(tester.getTopLeft(find.text('Mini Sudoku')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Mini Sudoku')).dy,
        lessThan(tester.getTopLeft(find.text('Queensguard')).dy),
      );
    });

    testWidgets('Queensguard\'ın simgesi taçtır ve ötekilerle hizalıdır', (
      tester,
    ) async {
      await open(tester);
      final crown = find.byType(CrownIcon);
      expect(tester.getSize(crown), const Size(24, 24));
      expect(tester.widget<CrownIcon>(crown).color, AppColors.primary);
      expect(
        tester.getCenter(crown).dx,
        tester.getCenter(find.byIcon(Icons.grid_on)).dx,
      );
    });

    testWidgets('kareler 40 birimdir ve ortak kenarları üst üste biner', (
      tester,
    ) async {
      economy.settings['streak_days'] = 10;
      await open(tester);

      Rect square(int day) => tester.getRect(
        find
            .ancestor(of: find.text('$day'), matching: find.byType(Container))
            .first,
      );
      expect(square(6).size, const Size(40, 40));
      expect(square(7).left, square(6).right - 1);
      expect(square(9).left, 16, reason: 'Sığmayan kare alt satıra geçer');
      expect(square(9).top, square(8).bottom - 1);
      expect(squares(tester), '+ + + + + 6 7 8 9 10');
    });

    testWidgets('%130 yazı boyutunda metinler kesilmez', (tester) async {
      economy.settings['streak_days'] = 30;
      games.mini = null;
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
      await tester.drag(find.text('Sudoku'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
    });

    testWidgets('ekran okuyucu satırı okur, kareleri okumaz', (tester) async {
      games.solved = {'p-mini'};
      await open(tester);
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(find.text('Sudoku')),
        matchesSemantics(
          label: 'Sudoku\nOrta · 2 kredi',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.text('Mini Sudoku')),
        matchesSemantics(label: 'Mini Sudoku\nKolay · Çözüldü'),
      );
      expect(find.semantics.byLabel('6'), findsNothing);
      handle.dispose();
    });
  });

  group('seri', () {
    testWidgets('hiç oynamayan kullanıcı', (tester) async {
      auth.profile = withStreak(0, null);
      await open(tester);
      expect(find.text('Serin yok'), findsOneWidget);
      expect(find.text('7 gün üst üste oyna, 50 kredi kazan.'), findsOneWidget);
      expect(squares(tester), '1 2 3 4 5 6 7');
    });

    testWidgets('iki gündür oynanmadıysa bozulmuştur', (tester) async {
      auth.profile = withStreak(4, '2026-12-18');
      await open(tester);
      expect(find.text('Serin yok'), findsOneWidget);
      expect(squares(tester), '1 2 3 4 5 6 7');
    });

    testWidgets('bugün ilerlediyse sürüyordur', (tester) async {
      auth.profile = withStreak(1, '2026-12-20');
      await open(tester);
      expect(find.text('Serin 1 gün'), findsOneWidget);
      expect(find.text('6 gün daha oyna, 50 kredi kazan.'), findsOneWidget);
    });

    testWidgets('gün Türkiye saatine göredir', (tester) async {
      // Türkiye'de 21 Aralık 00.30.
      time = DateTime.utc(2026, 12, 20, 21, 30);
      auth.profile = withStreak(4, '2026-12-19');
      await open(tester);
      expect(find.text('Serin yok'), findsOneWidget);
    });

    testWidgets('tamamlandığı gün bütün kareler dolu, ertesi gün boş', (
      tester,
    ) async {
      auth.profile = withStreak(0, '2026-12-20');
      await open(tester);
      expect(find.text('Serini tamamladın'), findsOneWidget);
      expect(
        find.text('Yarın yeni bir seriye başlayabilirsin.'),
        findsOneWidget,
      );
      expect(squares(tester), '+ + + + + + +');

      time = sunday.add(const Duration(days: 1));
      await tester.fling(find.text('Sudoku'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Serin yok'), findsOneWidget);
      expect(squares(tester), '1 2 3 4 5 6 7');
    });
  });

  group('ayarlar', () {
    testWidgets('ödül 0 iken satırda yalnız zorluk yazar', (tester) async {
      economy.settings['game_reward'] = 0;
      await open(tester);
      expect(find.text('Orta'), findsOneWidget);
      expect(find.text('Kolay'), findsOneWidget);
      expect(find.text('Zor'), findsOneWidget);
      expect(find.textContaining('· '), findsNothing);
    });

    testWidgets('bugünün ödül sınırı dolduysa yalnız zorluk yazar', (
      tester,
    ) async {
      economy.settings['daily_game_reward_limit'] = 1;
      games
        ..solved = {'p-mini'}
        ..rewardedCount = 1;
      await open(tester);
      expect(find.text('Orta'), findsOneWidget);
      expect(find.text('Kolay · Çözüldü'), findsOneWidget);
    });

    testWidgets('sınır dolmadıysa tutar yazar', (tester) async {
      economy.settings['daily_game_reward_limit'] = 2;
      economy.settings['game_reward'] = 3;
      games.rewardedCount = 1;
      await open(tester);
      expect(find.text('Orta · 3 kredi'), findsOneWidget);
    });

    testWidgets('seri bonusu 0 iken cümlelerde kredi geçmez', (tester) async {
      economy.settings['streak_bonus'] = 0;
      await open(tester);
      expect(find.text('2 gün daha oyna, serini tamamla.'), findsOneWidget);
      expect(
        streakGoalText(0, days: 7, bonus: 0),
        '7 gün üst üste oyna, serini tamamla.',
      );
    });

    testWidgets('seri uzunluğu serinin altına düşerse son kare boş kalır', (
      tester,
    ) async {
      economy.settings['streak_days'] = 3;
      await open(tester);
      expect(find.text('Serin 5 gün'), findsOneWidget);
      expect(find.text('1 gün daha oyna, 50 kredi kazan.'), findsOneWidget);
      expect(squares(tester), '+ + 3');
    });
  });

  group('oyun satırı', () {
    testWidgets('bulmacayı ödülüyle açar', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Mini Sudoku'));
      final screen = tester.widget<SudokuScreen>(find.byType(SudokuScreen));
      expect(screen.puzzle.id, 'p-mini');
      expect(screen.reward, 2);
      expect(screen.streakBonus, 50);
      expect(find.text('Kolay · 2 kredi'), findsOneWidget);
    });

    testWidgets('Queensguard kendi ekranında açılır', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Queensguard'));
      final screen = tester.widget<QueensguardScreen>(
        find.byType(QueensguardScreen),
      );
      expect(screen.puzzle.id, 'p-queens');
      expect(screen.reward, 2);
      expect(screen.streakBonus, 50);
    });

    testWidgets('sınır dolmuşken bulmaca ödülsüz açılır', (tester) async {
      games.rewardedCount = 3;
      await open(tester);
      await tapAndSettle(tester, find.text('Sudoku'));
      final screen = tester.widget<SudokuScreen>(find.byType(SudokuScreen));
      expect(screen.reward, 0);
    });

    testWidgets('çözülen bulmaca yeniden açılmaz', (tester) async {
      games.solved = {'p-sudoku'};
      await open(tester);
      expect(find.text('Orta · Çözüldü'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsNWidgets(2));
      await tapAndSettle(tester, find.text('Sudoku'));
      expect(find.byType(SudokuScreen), findsNothing);
    });

    testWidgets('günün dosyası yoksa pasiftir', (tester) async {
      games
        ..sudoku = null
        ..queensguard = null;
      await open(tester);
      expect(find.text('Bugün bu bulmaca yok.'), findsNWidgets(2));
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Sudoku')).style!.color,
        AppColors.textSecondary,
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.grid_on)).color,
        AppColors.textSecondary,
      );
      expect(
        tester.widget<CrownIcon>(find.byType(CrownIcon)).color,
        AppColors.textSecondary,
      );
      await tapAndSettle(tester, find.text('Sudoku'));
      expect(find.byType(SudokuScreen), findsNothing);
      await tapAndSettle(tester, find.text('Queensguard'));
      expect(find.byType(QueensguardScreen), findsNothing);
    });

    testWidgets('[FR-060 AC5] etkin olmayan oyun listede yoktur', (
      tester,
    ) async {
      games.active = {Game.sudoku};
      await open(tester);
      expect(find.text('Sudoku'), findsOneWidget);
      expect(find.text('Mini Sudoku'), findsNothing);
    });

    testWidgets('etkin oyun yokken boş durum ve seri görünür', (tester) async {
      games.active = {};
      await open(tester);
      expect(find.text('Şu an oynanacak bulmaca yok.'), findsOneWidget);
      expect(find.byIcon(Icons.extension_outlined), findsOneWidget);
      expect(find.text('Serin 5 gün'), findsOneWidget);
    });

    testWidgets('gün değiştiyse açılmaz, yeni bulmacalar yüklenir', (
      tester,
    ) async {
      games.active = {Game.sudoku};
      await open(tester);
      // Türkiye'de 21 Aralık 00.00.
      time = DateTime.utc(2026, 12, 20, 21);
      games
        ..sudoku = sudokuPuzzle(
          id: 'p-yeni',
          date: '2026-12-21',
          difficulty: Difficulty.hard,
        )
        ..calls.clear();
      await tapAndSettle(tester, find.text('Sudoku'));
      expect(find.byType(SudokuScreen), findsNothing);
      expect(games.calls, ['fetchToday']);
      expect(find.text('Zor · 2 kredi'), findsOneWidget);

      await tapAndSettle(tester, find.text('Sudoku'));
      expect(
        tester.widget<SudokuScreen>(find.byType(SudokuScreen)).puzzle.id,
        'p-yeni',
      );
    });

    testWidgets('23.59.59\'da bugünün bulmacası açılır', (tester) async {
      time = DateTime.utc(2026, 12, 20, 20, 59, 59);
      await open(tester);
      await tapAndSettle(tester, find.text('Sudoku'));
      expect(find.byType(SudokuScreen), findsOneWidget);
    });
  });

  group('saklanan tahtalar', () {
    const board = '{"cells":[],"notes":[]}';

    testWidgets('yarım kalan bulmaca satırda yazar', (tester) async {
      SharedPreferences.setMockInitialValues({'puzzle_elif_p-sudoku': board});
      await open(tester);
      expect(find.text('Orta · Yarım kaldı'), findsOneWidget);
      expect(find.text('Kolay · 2 kredi'), findsOneWidget);
    });

    testWidgets('eski günlerin ve kazanılan bulmacanın tahtası silinir', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'puzzle_elif_dun': board,
        'puzzle_kerem_dun': board,
        'puzzle_elif_p-mini': board,
        'puzzle_kerem_p-mini': board,
        'puzzle_elif_p-sudoku': board,
        'baska': 'x',
      });
      games.solved = {'p-mini'};
      await open(tester);
      expect(await storedKeys(), [
        'baska',
        'puzzle_elif_p-sudoku',
        'puzzle_kerem_p-mini',
      ]);
    });

    testWidgets('bağlantı yokken de yarım kalan bulmaca güncellenir', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Sudoku'));
      await tapAndSettle(tester, find.text('4').last);
      games.failures['fetchToday'] = AppErrorCode.network;
      await tapAndSettle(tester, find.byIcon(Icons.arrow_back));
      expect(find.text('Orta · Yarım kaldı'), findsOneWidget);
      expect(
        find.text('İnternet bağlantını kontrol edip tekrar dene.'),
        findsOneWidget,
      );
    });
  });

  group('yükleme', () {
    testWidgets('yüklenirken gösterge, hatada Tekrar dene', (tester) async {
      final state = await pumpApp(tester, auth, economy: economy, games: games);
      final pending = games.pending['fetchToday'] = Completer<void>();
      games.outages['fetchToday'] = AppErrorCode.network;
      final app = tester.widget<KampusMentorApp>(find.byType(KampusMentorApp));
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .push(
              MaterialPageRoute<void>(
                builder: (_) => GamesScreen(
                  services: app.services,
                  state: state,
                  now: () => time,
                ),
              ),
            ),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      pending.complete();
      await tester.pumpAndSettle();
      expect(
        find.text('İnternet bağlantını kontrol edip tekrar dene.'),
        findsOneWidget,
      );
      games.outages.clear();
      await tapAndSettle(tester, button('Tekrar dene'));
      expect(find.text('Serin 5 gün'), findsOneWidget);
    });

    testWidgets('aşağı çekilince ayarlar, seri ve bulmacalar yenilenir', (
      tester,
    ) async {
      await open(tester);
      auth.profile = withStreak(6, '2026-12-20');
      economy.settings['game_reward'] = 4;
      games.solved = {'p-mini'};
      await tester.fling(find.text('Sudoku'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Serin 6 gün'), findsOneWidget);
      expect(find.text('Orta · 4 kredi'), findsOneWidget);
      expect(find.text('Kolay · Çözüldü'), findsOneWidget);
    });

    testWidgets('yenilenemezse eski içerik kalır', (tester) async {
      await open(tester);
      economy.failures['fetchSettings'] = AppErrorCode.unexpected;
      await tester.fling(find.text('Sudoku'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      expect(find.text('Orta · 2 kredi'), findsOneWidget);
      expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
    });
  });
}
