import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/admin/stats_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/error_view.dart';

import '../../support/fake_admin_service.dart';
import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const equal = 'Krediler eşit';
const unequal = 'Krediler eşit değil. Fark: 12 kredi';

void main() {
  late FakeAdminService admin;

  setUp(() => admin = FakeAdminService());

  /// [settle] `false` ise ekranın ilk okuması beklenmez.
  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    bool settle = true,
  }) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true)..roles = ['student', 'admin'],
      admin: admin,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, _) => StatsScreen(services: services),
      settle: settle,
    );
  }

  final refresh = find.byTooltip('Yenile');
  final spinner = find.byType(CircularProgressIndicator);

  /// Ekrandaki metinler, yukarıdan aşağı ve soldan sağa.
  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(SingleChildScrollView),
        matching: find.byType(Text),
      ),
    ))
      text.data!,
  ];

  /// Metni saran çerçeveli kutu.
  Finder box(String name) => find
      .ancestor(of: find.text(name), matching: find.byType(DecoratedBox))
      .first;

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text).first).style!;

  /// İçeriği aşağı çekip bırakır.
  Future<void> pull(WidgetTester tester) async {
    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sayılar, krediler ve denetim sırasıyla görünür', (tester) async {
    await open(tester);
    expect(find.text('İstatistikler'), findsOneWidget);
    expect(texts(tester), [
      ...['128', 'kullanıcı', '46', 'yayındaki ilan'],
      ...['73', 'tamamlanan iş', '3', 'açık şikâyet'],
      'Krediler',
      ...['Dolaşan', '9412 kredi', 'Emanette', '615 kredi'],
      ...['Yakılan', '231 kredi'],
      'Denetim',
      ...['Üretilen − yakılan', '10027 kredi'],
      ...['Dolaşan + emanette', '10027 kredi'],
      equal,
    ]);
    expect(admin.named('fetchStats'), hasLength(1));
  });

  testWidgets('[5] eşitlik sağlanınca onay simgesi görünür', (tester) async {
    await open(tester);
    final icon = tester.widget<Icon>(find.byIcon(Icons.check_circle_outline));
    expect(icon.color, AppColors.primary);
    expect(styleOf(tester, equal).color, AppColors.primary);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  for (final (name, circulating) in [('fazla', 9424), ('eksik', 9400)]) {
    testWidgets('[5] 12 kredi $name olunca hata simgesi ve işaretsiz fark '
        'görünür', (tester) async {
      admin.stats = adminStats(circulating: circulating);
      await open(tester);
      expect(find.text(unequal), findsOneWidget);
      expect(find.text(equal), findsNothing);
      final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(icon.color, AppColors.error);
      expect(styleOf(tester, unequal).color, AppColors.error);
      expect(find.byIcon(Icons.check_circle_outline), findsNothing);
      expect(texts(tester), [
        ...texts(tester).take(15),
        ...['Denetim', 'Üretilen − yakılan', '10027 kredi'],
        ...['Dolaşan + emanette', '${circulating + 615} kredi'],
        unequal,
      ]);
    });
  }

  testWidgets('ilk okumada gösterge, okunamazsa hata görünür', (tester) async {
    admin
      ..pending['fetchStats'] = Completer()
      ..failures['fetchStats'] = AppErrorCode.network;
    await open(tester, settle: false);
    expect(spinner, findsOneWidget);
    expect(refresh, findsNothing);

    admin.pending.remove('fetchStats')!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text(network), findsOneWidget);
    expect(refresh, findsNothing);

    admin.pending['fetchStats'] = Completer();
    await tester.tap(button('Tekrar dene'));
    await tester.pump();
    expect(spinner, findsOneWidget);
    expect(find.text(network), findsNothing);

    admin.pending.remove('fetchStats')!.complete();
    await tester.pumpAndSettle();
    expect(find.text('128'), findsOneWidget);
    expect(refresh, findsOneWidget);
  });

  testWidgets('yenilenirken eski sayılar kalır, simgenin yerinde gösterge '
      'döner', (tester) async {
    await open(tester);
    final icon = tester.getCenter(refresh);
    final title = tester.getRect(find.text('İstatistikler'));
    admin
      ..stats = adminStats(userCount: 129)
      ..pending['fetchStats'] = Completer();
    await tester.tap(refresh);
    await tester.pump();
    expect(find.text('128'), findsOneWidget);
    expect(refresh, findsNothing);
    expect(tester.getCenter(spinner), icon);
    expect(tester.getRect(find.text('İstatistikler')), title);

    admin.pending.remove('fetchStats')!.complete();
    await tester.pumpAndSettle();
    expect(find.text('129'), findsOneWidget);
    expect(refresh, findsOneWidget);
    expect(spinner, findsNothing);
  });

  testWidgets('yenilenemezse eski sayılar kalır, hata mesajı çıkar', (
    tester,
  ) async {
    await open(tester);
    admin.failures['fetchStats'] = AppErrorCode.network;
    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(find.text('128'), findsOneWidget);
    expect(find.byType(ErrorView), findsNothing);
    expect(find.text(network), findsOneWidget);

    await tester.tap(refresh);
    await tester.pumpAndSettle();
    expect(admin.named('fetchStats'), hasLength(3));
  });

  testWidgets('içerik aşağı çekilince de yenilenir', (tester) async {
    await open(tester);
    admin.stats = adminStats(openReportCount: 4);
    await pull(tester);
    expect(find.text('4'), findsOneWidget);
    expect(admin.named('fetchStats'), hasLength(2));
  });

  testWidgets('yenileme sürerken ikinci istek gitmez', (tester) async {
    await open(tester);
    admin.pending['fetchStats'] = Completer();
    await tester.tap(refresh);
    await tester.pump();
    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, 300),
      1000,
    );
    // Süren gösterge döndüğü için ekran durulmaz.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(admin.named('fetchStats'), hasLength(2));

    admin.pending.remove('fetchStats')!.complete();
    await tester.pumpAndSettle();
    expect(refresh, findsOneWidget);
  });

  testWidgets('okuma sürerken ekrandan çıkılabilir', (tester) async {
    admin.pending['fetchStats'] = Completer();
    await open(tester, settle: false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    admin.pending.remove('fetchStats')!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(StatsScreen), findsNothing);
  });

  testWidgets('ölçüler, yazı biçimleri ve renkler', (tester) async {
    await open(tester);
    final users = tester.getRect(box('kullanıcı'));
    final listings = tester.getRect(box('yayındaki ilan'));
    final bookings = tester.getRect(box('tamamlanan iş'));
    final reports = tester.getRect(box('açık şikâyet'));
    expect((users.left, users.top), (16, 56 + 16));
    expect(listings.left - users.right, 10);
    expect(bookings.top - users.bottom, 10);
    expect(listings.right, 360 - 16);
    for (final other in [listings, bookings, reports]) {
      expect(other.size, users.size);
    }
    expect((reports.left, reports.top), (listings.left, bookings.top));
    final number = tester.getRect(find.text('128'));
    final name = tester.getRect(find.text('kullanıcı'));
    expect(number.topLeft - users.topLeft, const Offset(12, 10));
    expect(name.top, number.bottom);
    expect(users.bottom - name.bottom, closeTo(10, 0.01));
    final decoration =
        tester.widget<DecoratedBox>(box('kullanıcı')).decoration
            as BoxDecoration;
    expect(decoration.color, AppColors.surface);
    expect(decoration.border, Border.all(color: AppColors.divider));
    expect(decoration.borderRadius, BorderRadius.circular(5));

    // Satırın üst çizgisinden alt çizgisine, iç boşlukla birlikte.
    final row = tester.getRect(box('Dolaşan'));
    final label = tester.getRect(find.text('Dolaşan'));
    final amount = tester.getRect(find.text('9412 kredi'));
    expect((row.left, row.right), (16, 344));
    expect((label.left, amount.right), (16, 344));
    expect((label.top - row.top, row.bottom - label.bottom), (9, 9));
    expect(tester.getRect(box('Emanette')).top, row.bottom);
    final title = tester.getRect(find.text('Krediler'));
    expect(title.top - bookings.bottom, 16);
    expect(row.top - title.bottom, closeTo(6, 0.01));

    final icon = tester.getRect(find.byIcon(Icons.check_circle_outline));
    final last = tester.getRect(box('Dolaşan + emanette'));
    expect(icon.size, const Size(24, 24));
    expect((icon.left, icon.top - last.bottom), (16, 12));
    final result = tester.getRect(find.text(equal));
    expect(result.left - icon.right, 8);
    expect(result.center.dy, closeTo(icon.center.dy, 0.5));

    for (final (text, size, weight, color) in [
      ('128', 22, FontWeight.w700, AppColors.primary),
      ('kullanıcı', 15, FontWeight.w400, AppColors.textSecondary),
      ('Krediler', 16, FontWeight.w700, AppColors.text),
      ('Dolaşan', 16, FontWeight.w400, AppColors.textSecondary),
      ('9412 kredi', 16, FontWeight.w700, AppColors.primary),
      (equal, 16, FontWeight.w700, AppColors.primary),
    ]) {
      final style = styleOf(tester, text);
      expect(
        (style.fontSize, style.fontWeight, style.color),
        (size, weight, color),
        reason: text,
      );
    }
  });

  testWidgets('her satırın üstünde ve bölümün sonunda çizgi vardır', (
    tester,
  ) async {
    await open(tester);
    const line = BorderSide(color: AppColors.divider);
    for (final name in ['Dolaşan', 'Emanette', 'Yakılan']) {
      expect(
        tester.widget<DecoratedBox>(box(name)).decoration,
        const BoxDecoration(border: Border(top: line)),
        reason: name,
      );
    }
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration ==
                const BoxDecoration(border: Border(bottom: line)),
      ),
      findsNWidgets(2),
    );
  });

  testWidgets('%130 yazı boyutunda en uzun değerlerde metin kesilmez', (
    tester,
  ) async {
    admin.stats = adminStats(
      userCount: 1000000000,
      circulating: 999999999999,
      held: 2147483647,
    );
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });

  testWidgets(
    'sayısı alt satıra geçen kutunun yanındaki de onun boyunda olur',
    (tester) async {
      admin.stats = adminStats(userCount: 1000000000000000);
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
      final users = tester.getSize(box('kullanıcı'));
      expect(
        users.height,
        greaterThan(tester.getSize(box('tamamlanan iş')).height),
      );
      expect(tester.getSize(box('yayındaki ilan')), users);
    },
  );

  testWidgets('ekran okuyucu sayıyı adıyla birlikte okur', (tester) async {
    await open(tester);
    expect(
      tester.getSemantics(find.text('128')),
      isSemantics(label: '128\nkullanıcı'),
    );
    expect(
      tester.getSemantics(find.text('9412 kredi')),
      isSemantics(label: 'Dolaşan\n9412 kredi'),
    );
    expect(
      tester.getSemantics(find.text('Denetim')),
      isSemantics(label: 'Denetim', isHeader: true),
    );
  });
}
