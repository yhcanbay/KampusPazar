import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

void main() {
  late AppState state;

  Future<void> pumpShell(WidgetTester tester) async {
    state = await pumpApp(tester, FakeAuthService(hasSession: true));
  }

  group('[FR-006] başlangıç bonusu', () {
    Future<void> pumpNewcomer(WidgetTester tester, {required int bonus}) =>
        pumpApp(
          tester,
          FakeAuthService(hasSession: true)..profile = newcomer,
          wallet: FakeWalletService()..signupBonus = bonus,
        );

    testWidgets('yüklenen tutar kabuk açılınca yazar', (tester) async {
      await pumpNewcomer(tester, bonus: 50);
      expect(
        find.text('Hoş geldin! 50 kredi hesabına yüklendi.'),
        findsOneWidget,
      );
    });

    testWidgets('tutar 0 ise mesaj görünmez', (tester) async {
      await pumpNewcomer(tester, bonus: 0);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.textContaining('Hoş geldin!'), findsNothing);
    });

    testWidgets('daha önce verildiyse mesaj görünmez', (tester) async {
      await pumpShell(tester);
      expect(find.textContaining('Hoş geldin!'), findsNothing);
    });
  });

  Finder inBar(String text) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(text),
  );

  Finder inPage(String text) =>
      find.descendant(of: find.byType(IndexedStack), matching: find.text(text));

  testWidgets('beş sekme sırayla görünür ve Defter seçilidir', (tester) async {
    await pumpShell(tester);

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(bar.destinations.cast<NavigationDestination>().map((d) => d.label), [
      'Defter',
      'İlanlar',
      'Rezervasyon',
      'Sohbet',
      'Profil',
    ]);
    expect(inPage('Bölümünden istekler'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sekmeye dokununca içerik değişir', (tester) async {
    await pumpShell(tester);

    await tester.tap(inBar('Sohbet'));
    await tester.pumpAndSettle();

    expect(state.selectedTab, 3);
    expect(inPage('Sohbet'), findsOneWidget);
    expect(inPage('Bölümünden istekler'), findsNothing);
  });

  testWidgets('sekme ilk seçilişinde kurulur ve sonra kalır', (tester) async {
    await pumpShell(tester);
    Finder built(String text) => find.descendant(
      of: find.byType(IndexedStack),
      matching: find.text(text, skipOffstage: false),
      skipOffstage: false,
    );
    expect(built('Profil'), findsNothing);

    await tester.tap(inBar('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(inBar('Defter'));
    await tester.pumpAndSettle();

    expect(built('Profil'), findsOneWidget);
    expect(built('İlanlar'), findsNothing);
  });

  testWidgets('geri tuşu Defter sekmesine, oradan uygulama dışına götürür', (
    tester,
  ) async {
    var exits = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    await pumpShell(tester);
    await tester.tap(inBar('Rezervasyon'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(state.selectedTab, 0);
    expect(inPage('Bölümünden istekler'), findsOneWidget);
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(exits, 1);
  });

  testWidgets('ekran okuyucu sekmenin sırasını Türkçe söyler', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpShell(tester);

    expect(find.bySemanticsLabel(RegExp('Sekme 1 / 5')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Tab ')), findsNothing);
    semantics.dispose();
  });
}
