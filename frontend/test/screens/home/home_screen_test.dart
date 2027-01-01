import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/daily_puzzle.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/games/games_screen.dart';
import 'package:kampusmentor/screens/home/home_screen.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_form_screen.dart';
import 'package:kampusmentor/screens/notifications/notifications_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/app_segment.dart';
import 'package:kampusmentor/widgets/list_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_economy_service.dart';
import '../../support/fake_game_service.dart';
import '../../support/fake_home_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/fake_notification_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';

/// Türkiye'de 20 Aralık 2026, 14.30.
final sunday = DateTime.utc(2026, 12, 20, 11, 30);

void main() {
  late FakeAuthService auth;
  late FakeWalletService wallet;
  late FakeEconomyService economy;
  late FakeGameService games;
  late FakeHomeService home;
  late FakeListingService listings;
  late FakeNotificationService notifications;
  late DateTime time;
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService(hasSession: true)
      ..profile = withStreak(4, '2026-12-19');
    wallet = FakeWalletService();
    economy = FakeEconomyService();
    games = FakeGameService();
    home = FakeHomeService()
      ..helpedCount = 2
      ..requests = [java(owner: selinOwner)];
    listings = FakeListingService()..listings = [java(owner: selinOwner)];
    notifications = FakeNotificationService()
      ..stored = [
        messageNotification(),
        notification('n2', 'booking_accepted'),
      ];
    time = sunday;
  });

  /// Uygulamayı açar; Defter ilk sekmedir ve telefonun saatini kullanır.
  Future<void> openTab(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(
      tester,
      auth,
      wallet: wallet,
      economy: economy,
      games: games,
      home: home,
      listings: listings,
      notifications: notifications,
      scale: scale,
    );
  }

  /// Defter'i sabit saatle, kabuğun üstünde açar.
  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await openTab(tester, scale: scale);
    home.calls.clear();
    games.calls.clear();
    await openScreen(
      tester,
      (services, state) =>
          HomeScreen(services: services, state: state, now: () => time),
    );
  }

  Future<void> pull(WidgetTester tester) async {
    await tester.drag(find.byType(ListView), const Offset(0, 400));
    await tester.pumpAndSettle();
  }

  Future<void> resume(WidgetTester tester) async {
    for (final next in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(next);
    }
    await tester.pumpAndSettle();
  }

  /// Bulmaca satırının adı ve alt satırı.
  List<String> puzzleRow(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find
            .ancestor(
              of: find.textContaining('Günün bulmacası'),
              matching: find.byType(InkWell),
            )
            .first,
        matching: find.byType(Text),
      ),
    ))
      text.data!,
  ];

  group('yerleşim', () {
    testWidgets('SCR-028 örnek veri', (tester) async {
      await open(tester);

      expect(find.text('20 Ara'), findsOneWidget);
      expect(richText('240 kredi'), findsOneWidget);
      expect(find.text('Bu hafta 2 kişiye yardım ettin'), findsOneWidget);
      expect(button('Yardım iste'), findsOneWidget);
      expect(button('İstekleri gör'), findsOneWidget);
      expect(find.text('Bölümünden istekler'), findsOneWidget);
      expect(find.text('Bugün\n13.05'), findsOneWidget);
      expect(find.text('Java ödevinde hata ayıklama'), findsOneWidget);
      expect(find.text('Selin Koç'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(puzzleRow(tester), [
        'Günün bulmacası, 2 kredi',
        'Serin 4 gün. 3 gün daha oyna, 50 kredi kazan.',
      ]);
      expect(home.calls, contains('fetchDepartmentRequests d1'));
    });

    testWidgets('konumlar, renkler ve aralıklar', (tester) async {
      await open(tester);

      Rect rect(Finder finder) => tester.getRect(finder);
      final day = rect(find.text('20 Ara'));
      final balance = rect(richText('240 kredi'));
      final bell = rect(find.byIcon(Icons.notifications_outlined));
      expect(day.left, 12);
      expect(balance.left, 88);
      expect(day.top, 26);
      expect(balance.center.dy, closeTo(34, 1));
      expect(bell.center, const Offset(328, 36));
      expect(rect(find.text('Bu hafta 2 kişiye yardım ettin')).top, 60);

      final ask = rect(button('Yardım iste'));
      final see = rect(button('İstekleri gör'));
      expect(see.top, ask.top);
      expect(see.left - ask.right, 8);
      expect(
        ask.top - rect(find.text('Bu hafta 2 kişiye yardım ettin')).bottom,
        16,
      );
      final heading = rect(find.text('Bölümünden istekler'));
      expect(heading.top - ask.bottom, 26);
      final first = rect(find.text('Java ödevinde hata ayıklama'));
      expect(first.top - heading.bottom, 12);

      final puzzle = rect(find.text('Günün bulmacası, 2 kredi'));
      final goal = rect(find.textContaining('Serin 4 gün.'));
      final piece = rect(find.byIcon(Icons.extension_outlined));
      expect(piece.left, 12);
      expect(piece.top, puzzle.top);
      expect(goal.top - puzzle.bottom, 2);
      expect(rect(find.byIcon(Icons.chevron_right)).right, 340);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.chevron_right)).color,
        AppColors.note,
      );
      final title = tester.widget<Text>(find.text('Günün bulmacası, 2 kredi'));
      expect(title.style!.color, AppColors.note);
      expect(title.style!.fontWeight, FontWeight.w400);
      expect(
        tester.widget<Text>(find.text('20 Ara')).style!.color,
        AppColors.note,
      );
    });

    testWidgets('üst çubuk yoktur, içerik durum çubuğunun altındadır', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 30);
      tester.view.viewPadding = const FakeViewPadding(top: 30);
      await openTab(tester);
      expect(
        tester.getRect(find.byIcon(Icons.notifications_outlined)).center.dy,
        66,
      );
    });

    testWidgets('en çok beş satır; ilkinin üstünde çizgi yoktur', (
      tester,
    ) async {
      home.requests = [for (var n = 1; n <= 5; n++) java(id: '$n')];
      await open(tester);
      final rows = tester.widgetList<ListItem>(find.byType(ListItem));
      expect(rows.map((row) => row.divider), [false, true, true, true, true]);
    });

    testWidgets('%130 yazıda ve uzun değerlerde metinler kesilmez', (
      tester,
    ) async {
      wallet.balance = 2147483647;
      home.requests = [java(price: 2147483647)];
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
      final ask = tester.getRect(button('Yardım iste'));
      final see = tester.getRect(button('İstekleri gör'));
      expect(see.top - ask.bottom, 8, reason: 'Sığmayınca alt alta geçer');
      expect(see.left, ask.left);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
    });

    testWidgets('[20] ekran okuyucu zili sayısıyla okur', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(tester);
      expect(find.byTooltip('Bildirimler, 2 okunmamış'), findsOneWidget);
      expect(
        tester.getSemantics(find.byTooltip('Bildirimler, 2 okunmamış')),
        matchesSemantics(
          // Rozetteki sayı ikinci kez okunmaz.
          label: '',
          tooltip: 'Bildirimler, 2 okunmamış',
          isButton: true,
          isEnabled: true,
          hasEnabledState: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Bölümünden istekler'), findsOneWidget);
      semantics.dispose();
    });
  });

  testWidgets('[FR-035 AC1] bakiye cüzdandakidir ve işlemden sonra değişir', (
    tester,
  ) async {
    wallet.balance = 85;
    await open(tester);
    expect(richText('85 kredi'), findsOneWidget);

    wallet.balance = 55;
    await state.refreshBalance();
    await tester.pump();
    expect(richText('55 kredi'), findsOneWidget);
  });

  testWidgets('[10] kimseye yardım edilmediyse haftalık satır yoktur', (
    tester,
  ) async {
    home.helpedCount = 0;
    await open(tester);
    expect(find.textContaining('Bu hafta'), findsNothing);
    expect(tester.getRect(button('Yardım iste')).top, 76);
  });

  testWidgets('[9] bölümde istek yoksa bütün istekler önerilir', (
    tester,
  ) async {
    home.requests = [];
    await openTab(tester);

    expect(find.text('Bölümünde henüz istek yok.'), findsOneWidget);
    expect(find.byIcon(Icons.menu_book_outlined), findsNWidgets(2));
    expect(find.textContaining('Günün bulmacası'), findsOneWidget);

    await tapAndSettle(tester, button('Bütün istekleri gör'));
    expect(state.selectedTab, AppState.listingsTab);
    expect(listings.calls.last, startsWith('search |request|'));
  });

  group('açılan ekranlar', () {
    testWidgets('[Yardım iste] ilan formunu "Yardım istiyorum" ile açar', (
      tester,
    ) async {
      await openTab(tester);
      await tapAndSettle(tester, button('Yardım iste'));
      expect(find.byType(ListingFormScreen), findsOneWidget);
      expect(
        tester
            .widget<AppSegment<ListingType>>(
              find.byType(AppSegment<ListingType>),
            )
            .value,
        ListingType.request,
      );
    });

    testWidgets('[İstekleri gör] İlanlar sekmesini isteklerle açar; arama '
        'temizlenir', (tester) async {
      await openTab(tester);
      state.selectTab(AppState.listingsTab);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'fizik');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(listings.calls.last, startsWith('search fizik||'));
      state.selectTab(0);
      await tester.pumpAndSettle();

      await tapAndSettle(tester, button('İstekleri gör'));
      expect(state.selectedTab, AppState.listingsTab);
      expect(listings.calls.last, 'search |request||||||0');
      expect(searchText(tester), isEmpty);
    });

    testWidgets('istek satırı ilanı, zil bildirimleri açar', (tester) async {
      await openTab(tester);
      await tapAndSettle(tester, find.text('Java ödevinde hata ayıklama'));
      expect(find.byType(ListingDetailScreen), findsOneWidget);
      expect(listings.calls, contains('fetchListing b'));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Bildirimler, 2 okunmamış'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });
  });

  group('bulmaca satırı', () {
    testWidgets('seri yoksa serinin tamamı istenir', (tester) async {
      auth.profile = withStreak(4, '2026-12-18');
      await open(tester);
      expect(puzzleRow(tester), [
        'Günün bulmacası, 2 kredi',
        '7 gün üst üste oyna, 50 kredi kazan.',
      ]);
    });

    testWidgets('bonus 0 iken kredi vadedilmez, kalan gün en az 1 olur', (
      tester,
    ) async {
      economy.settings
        ..['streak_bonus'] = 0
        ..['streak_days'] = 3;
      await open(tester);
      expect(
        puzzleRow(tester).last,
        'Serin 4 gün. 1 gün daha oyna, serini tamamla.',
      );
    });

    testWidgets('[14] ödül alınmayacaksa ad kredi yazmaz', (tester) async {
      games.rewardedCount = 3;
      await open(tester);
      expect(puzzleRow(tester), [
        'Günün bulmacası',
        'Serin 4 gün. 3 gün daha oyna, 50 kredi kazan.',
      ]);

      games.rewardedCount = 2;
      await pull(tester);
      expect(puzzleRow(tester).first, 'Günün bulmacası, 2 kredi');

      economy.settings['game_reward'] = 0;
      await pull(tester);
      expect(puzzleRow(tester).first, 'Günün bulmacası');
    });

    testWidgets('[15] serinin tamamlandığı gün', (tester) async {
      auth.profile = withStreak(0, '2026-12-20');
      games.solved = {'p-sudoku'};
      await open(tester);
      expect(puzzleRow(tester), [
        'Günün bulmacası, 2 kredi',
        'Serini tamamladın. Yarın yeni bir seriye başlayabilirsin.',
      ]);

      // Ertesi gün yeni seri başlar.
      time = sunday.add(const Duration(days: 1));
      await pull(tester);
      expect(puzzleRow(tester).last, '7 gün üst üste oyna, 50 kredi kazan.');
    });

    testWidgets('[12] [16] bütün bulmacalar çözülünce gün biter; satır yine '
        'Oyunlar ekranını açar', (tester) async {
      // Seri aynı gün tamamlansa da bitiş cümlesi önce gelir.
      auth.profile = withStreak(0, '2026-12-20');
      games
        ..active = {Game.sudoku}
        ..solved = {'p-sudoku'};
      await open(tester);
      expect(puzzleRow(tester), [
        'Günün bulmacası',
        'Bugünkü bulmacaları bitirdin.',
      ]);

      await tapAndSettle(tester, find.text('Günün bulmacası'));
      expect(find.byType(GamesScreen), findsOneWidget);

      // Yeni bir oyun etkinleşir ve bugünün dosyası gelir.
      games.active = {...Game.values};
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(puzzleRow(tester).first, 'Günün bulmacası, 2 kredi');
    });

    testWidgets('dosyası olmayan oyun beklenmez; hiç dosya yoksa gün bitmez', (
      tester,
    ) async {
      games
        ..mini = null
        ..queensguard = null
        ..solved = {'p-sudoku'};
      await open(tester);
      expect(puzzleRow(tester).last, 'Bugünkü bulmacaları bitirdin.');

      games.sudoku = null;
      await pull(tester);
      expect(puzzleRow(tester), [
        'Günün bulmacası, 2 kredi',
        'Serin 4 gün. 3 gün daha oyna, 50 kredi kazan.',
      ]);
    });
  });

  group('yükleme ve yenileme', () {
    for (final (name, fail) in <(String, void Function())>[
      ('istekler', () => home.outages['fetchDepartmentRequests'] = _network),
      ('haftalık sayı', () => home.outages['fetchHelpedThisWeek'] = _network),
      ('bulmacalar', () => games.outages['fetchToday'] = _network),
      ('ayarlar', () => economy.outages['fetchSettings'] = _network),
      ('bakiye', () => wallet.outages['fetchBalance'] = _network),
    ]) {
      testWidgets('$name yüklenemezse ekranın yerinde hata görünür', (
        tester,
      ) async {
        fail();
        await openTab(tester);
        expect(find.text(network), findsOneWidget);
        expect(find.text('Bölümünden istekler'), findsNothing);

        for (final service in [home, games, economy, wallet]) {
          service.outages.clear();
        }
        await tapAndSettle(tester, button('Tekrar dene'));
        expect(find.text('Bölümünden istekler'), findsOneWidget);
        expect(find.text(network), findsNothing);
      });
    }

    testWidgets('ilk veri gelene kadar gösterge döner', (tester) async {
      final slow = home.pending['fetchHelpedThisWeek'] = Completer<void>();
      await pumpApp(tester, auth, home: home, settle: false);
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Bölümünden istekler'), findsNothing);
      slow.complete();
      await tester.pumpAndSettle();
      expect(find.text('Bölümünden istekler'), findsOneWidget);
    });

    testWidgets('aşağı çekince hepsi yenilenir, sayılar da', (tester) async {
      await open(tester);
      wallet.balance = 90;
      home
        ..helpedCount = 3
        ..requests = [];
      auth.profile = withStreak(5, '2026-12-20');
      games.solved = {'p-sudoku'};
      await pull(tester);
      expect(
        puzzleRow(tester).last,
        'Serin 5 gün. 2 gün daha oyna, 50 kredi kazan.',
      );

      games.solved = {'p-sudoku', 'p-mini', 'p-queens'};
      notifications.stored = [messageNotification()];
      await pull(tester);

      expect(richText('90 kredi'), findsOneWidget);
      expect(find.text('Bu hafta 3 kişiye yardım ettin'), findsOneWidget);
      expect(find.text('Bölümünde henüz istek yok.'), findsOneWidget);
      expect(find.text('Bugünkü bulmacaları bitirdin.'), findsOneWidget);
      expect(find.byTooltip('Bildirimler, 1 okunmamış'), findsOneWidget);
    });

    testWidgets('yenilenemezse eski içerik kalır ve mesaj görünür', (
      tester,
    ) async {
      await open(tester);
      home
        ..helpedCount = 9
        ..failures['fetchDepartmentRequests'] = _network;
      await pull(tester);
      expect(find.text(network), findsOneWidget);
      expect(find.text('Bu hafta 2 kişiye yardım ettin'), findsOneWidget);
    });

    testWidgets('geç gelen eski yanıt atılır', (tester) async {
      await open(tester);
      final screen =
          tester.state<State<HomeScreen>>(find.byType(HomeScreen)) as dynamic;
      final slow = games.pending['fetchToday'] = Completer<void>();
      home.helpedCount = 5;
      final old = screen.reload() as Future<void>;
      await tester.pump();
      games.pending.remove('fetchToday');
      home.helpedCount = 6;
      await (screen.reload() as Future<void>);
      slow.complete();
      await old;
      await tester.pumpAndSettle();
      expect(find.text('Bu hafta 6 kişiye yardım ettin'), findsOneWidget);
    });

    testWidgets('sekmeye dönünce yenilenir', (tester) async {
      await openTab(tester);
      state.selectTab(4);
      await tester.pumpAndSettle();
      home.helpedCount = 7;
      state.selectTab(0);
      await tester.pumpAndSettle();
      expect(find.text('Bu hafta 7 kişiye yardım ettin'), findsOneWidget);
    });

    testWidgets(
      '[17] yeni günde öne gelince yenilenir, aynı günde yenilenmez',
      (tester) async {
        await open(tester);
        final before = [...home.calls, ...games.calls];
        time = DateTime.utc(2026, 12, 20, 20, 59);
        await resume(tester);
        expect([...home.calls, ...games.calls], before);

        // Türkiye'de gece yarısı.
        time = DateTime.utc(2026, 12, 20, 21);
        home.helpedCount = 0;
        await resume(tester);
        expect(home.calls, hasLength(4));
        expect(games.calls, hasLength(2));
        expect(find.textContaining('Bu hafta'), findsNothing);

        await resume(tester);
        expect(games.calls, hasLength(2), reason: 'Gün bir kez değişti');
      },
    );

    testWidgets('başka sekme açıkken öne gelince yenilenmez', (tester) async {
      await openTab(tester);
      final isSelected = ValueNotifier(true);
      addTearDown(isSelected.dispose);
      await openScreen(
        tester,
        (services, state) => ValueListenableBuilder(
          valueListenable: isSelected,
          builder: (context, isSelected, child) => Visibility(
            visible: isSelected,
            maintainState: true,
            child: child!,
          ),
          child: HomeScreen(services: services, state: state, now: () => time),
        ),
      );
      isSelected.value = false;
      await tester.pumpAndSettle();
      games.calls.clear();
      time = sunday.add(const Duration(days: 1));
      await resume(tester);
      expect(games.calls, isEmpty);
    });

    testWidgets('üstünde ekran varken öne gelince yenilenmez, dönünce '
        'yenilenir', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Java ödevinde hata ayıklama'));
      final before = home.calls.length;
      time = sunday.add(const Duration(days: 1));
      await resume(tester);
      expect(home.calls, hasLength(before));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(home.calls, hasLength(before + 2));
    });
  });
}

const _network = AppErrorCode.network;

/// Arama alanındaki metin.
String searchText(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField).first).controller!.text;
