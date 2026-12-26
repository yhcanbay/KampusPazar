import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/app.dart';
import 'package:kampusmentor/services/app_services.dart';
import 'package:kampusmentor/state/app_state.dart';

void main() {
  late AppState state;

  Future<void> pumpApp(WidgetTester tester) async {
    state = AppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
      KampusMentorApp(services: const AppServices(), state: state),
    );
  }

  Finder inBar(String text) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(text),
  );

  Finder inPage(String text) =>
      find.descendant(of: find.byType(IndexedStack), matching: find.text(text));

  testWidgets('beş sekme sırayla görünür ve Defter seçilidir', (tester) async {
    await pumpApp(tester);

    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
    expect(bar.destinations.cast<NavigationDestination>().map((d) => d.label), [
      'Defter',
      'İlanlar',
      'Rezervasyon',
      'Sohbet',
      'Profil',
    ]);
    expect(inPage('Defter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sekmeye dokununca içerik değişir', (tester) async {
    await pumpApp(tester);

    await tester.tap(inBar('Sohbet'));
    await tester.pumpAndSettle();

    expect(state.selectedTab, 3);
    expect(inPage('Sohbet'), findsOneWidget);
    expect(inPage('Defter'), findsNothing);
  });

  testWidgets('sekme ilk seçilişinde kurulur ve sonra kalır', (tester) async {
    await pumpApp(tester);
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
    await pumpApp(tester);
    await tester.tap(inBar('Rezervasyon'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(state.selectedTab, 0);
    expect(inPage('Defter'), findsOneWidget);
    expect(exits, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(exits, 1);
  });

  testWidgets('ekran okuyucu sekmenin sırasını Türkçe söyler', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);

    expect(find.bySemanticsLabel(RegExp('Sekme 1 / 5')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Tab ')), findsNothing);
    semantics.dispose();
  });
}
