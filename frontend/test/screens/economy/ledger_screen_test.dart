import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/ledger_entry.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/economy/ledger_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/theme/app_text.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';

void main() {
  late FakeWalletService wallet;

  setUp(() => wallet = FakeWalletService());

  LedgerEntry entry(
    LedgerType type,
    int amount, {
    String id = 'e1',
    int balanceAfter = 240,
    DateTime? createdAt,
    String? note,
    String? bookingId,
    String? relatedName,
    int feeAmount = 0,
  }) => LedgerEntry(
    id: id,
    type: type,
    amount: amount,
    balanceAfter: balanceAfter,
    createdAt: createdAt ?? DateTime(2026, 12, 18, 10),
    note: note,
    bookingId: bookingId,
    relatedName: relatedName,
    feeAmount: feeAmount,
  );

  Future<void> open(
    WidgetTester tester, {
    FakeBookingService? bookings,
    double scale = 1,
  }) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      wallet: wallet,
      bookings: bookings,
      scale: scale,
    );
    wallet.calls.clear();
    await openScreen(
      tester,
      (services, state) => LedgerScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  /// Satırdaki bütün metinler, yukarıdan aşağıya ve soldan sağa.
  List<String> rowTexts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(ListItem), matching: find.byType(Text)),
    ))
      text.data!,
  ];

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  testWidgets('bakiye, emanetteki kredi ve hareketler görünür', (tester) async {
    wallet
      ..held = 30
      ..entries = [
        entry(
          LedgerType.gameReward,
          2,
          createdAt: DateTime(2026, 12, 20, 14, 30),
          relatedName: 'Sudoku',
        ),
        entry(
          LedgerType.escrowHold,
          -30,
          id: 'e2',
          balanceAfter: 238,
          createdAt: DateTime(2026, 12, 19, 12, 10),
          relatedName: 'Calculus 1-2 eğitimi veriyorum',
        ),
      ];
    await open(tester);

    expect(find.text('Kredi hareketleri'), findsOneWidget);
    expect(richText('240 kredi'), findsOneWidget);
    expect(find.text('30 kredi emanette bekliyor'), findsOneWidget);
    expect(rowTexts(tester), [
      ...['Günün bulmacası', 'Sudoku', '+2', '240'],
      ...['Emanete alındı', 'Calculus 1-2 eğitimi veriyorum', '\u221230'],
      '238',
    ]);
    expect(find.text('Bugün\n14.30'), findsOneWidget);
    expect(find.text('Dün'), findsOneWidget);
    expect(colorOf(tester, '+2'), AppColors.primary);
    expect(colorOf(tester, '\u221230'), AppColors.text);
    expect(tester.widget<Text>(find.text('+2')).style?.fontSize, 17);
  });

  group('satırın metinleri', () {
    const title = 'Excel ile tablo hazırlama';
    final cases = <(LedgerEntry, List<String>)>[
      (
        entry(LedgerType.signupBonus, 50, balanceAfter: 50),
        ['Hoş geldin bonusu', '+50', '50'],
      ),
      (
        entry(LedgerType.gameReward, 2, relatedName: 'Mini Sudoku'),
        ['Günün bulmacası', 'Mini Sudoku', '+2', '240'],
      ),
      (
        entry(LedgerType.streakBonus, 50, note: '7 günlük seri'),
        ['Seri bonusu', '7 günlük seri', '+50', '240'],
      ),
      (
        entry(LedgerType.escrowHold, -15, relatedName: title),
        ['Emanete alındı', title, '\u221215', '240'],
      ),
      (
        entry(LedgerType.escrowRelease, 9, relatedName: title, feeAmount: 1),
        ['Yardım karşılığı', title, '1 kredi kesinti', '+9', '240'],
      ),
      (
        entry(LedgerType.escrowRelease, 9, relatedName: title),
        ['Yardım karşılığı', title, '+9', '240'],
      ),
      (
        entry(LedgerType.escrowRefund, 15, relatedName: title),
        ['İade', title, '+15', '240'],
      ),
      // İlgili kayıt okunamadıysa ikincil satır boş kalır.
      (entry(LedgerType.escrowRefund, 15), ['İade', '+15', '240']),
    ];
    for (final (index, (row, texts)) in cases.indexed) {
      testWidgets('${index + 1}: ${texts.join(' · ')}', (tester) async {
        wallet.entries = [row];
        await open(tester);
        expect(rowTexts(tester), texts);
      });
    }
  });

  testWidgets('[FR-025 AC3] düzeltmenin tutarı ve gerekçesi görünür', (
    tester,
  ) async {
    wallet.entries = [
      entry(LedgerType.adminAdjust, 25, note: 'Etkinlik ödülü'),
      entry(
        LedgerType.adminAdjust,
        -10,
        id: 'e2',
        balanceAfter: 215,
        note: 'Hatalı yükleme',
      ),
    ];
    await open(tester);

    expect(rowTexts(tester), [
      ...['Yönetici düzeltmesi', 'Etkinlik ödülü', '+25', '240'],
      ...['Yönetici düzeltmesi', 'Hatalı yükleme', '\u221210', '215'],
    ]);
  });

  testWidgets('rezervasyona bağlı satır rezervasyonu açar, bonus açmaz; '
      'dönünce hareketler yenilenir', (tester) async {
    wallet.entries = [
      entry(
        LedgerType.escrowHold,
        -30,
        bookingId: 'b1',
        relatedName: 'Calculus',
      ),
      entry(LedgerType.signupBonus, 50, id: 'e2'),
    ];
    final bookings = FakeBookingService()..bookings = [booking(id: 'b1')];
    await open(tester, bookings: bookings);

    await tester.tap(find.text('Hoş geldin bonusu'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDetailScreen), findsNothing);

    await tester.tap(find.text('Calculus'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<BookingDetailScreen>(find.byType(BookingDetailScreen))
          .bookingId,
      'b1',
    );

    wallet.entries = [entry(LedgerType.escrowRefund, 30, id: 'e3')];
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('İade'), findsOneWidget);
    expect(find.text('Emanete alındı'), findsNothing);
  });

  testWidgets('45 hareket 20, 20 ve 5 satır olarak yüklenir; emanet 0 ise '
      'satırı yoktur', (tester) async {
    wallet.entries = [
      for (var i = 0; i < 45; i++)
        entry(LedgerType.gameReward, 2, id: '$i', relatedName: 'Oyun $i'),
    ];
    await open(tester);
    expect(find.textContaining('emanette'), findsNothing);

    List<String> pages() => [
      for (final call in wallet.calls)
        if (call.startsWith('fetchLedger')) call,
    ];
    expect(pages(), ['fetchLedger 0']);
    for (var i = 0; i < 3; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -3000),
        8000,
      );
      await tester.pumpAndSettle();
    }

    expect(pages(), ['fetchLedger 0', 'fetchLedger 20', 'fetchLedger 40']);
    expect(find.text('Oyun 44'), findsOneWidget);
    // Bakiye ve emanet yalnız ilk sayfayla okunur.
    expect(wallet.calls.where((call) => call == 'fetchHeldAmount').length, 1);
  });

  testWidgets('hareket yoksa boş durum, bakiye ve emanetle birlikte görünür', (
    tester,
  ) async {
    wallet.held = 45;
    await open(tester);

    expect(richText('240 kredi'), findsOneWidget);
    expect(find.text('45 kredi emanette bekliyor'), findsOneWidget);
    expect(find.text('Henüz kredi hareketin yok.'), findsOneWidget);
    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('bakiye hiç okunamadıysa yalnız hata görünür; yeniden denenir', (
    tester,
  ) async {
    wallet
      ..held = 45
      ..entries = [entry(LedgerType.signupBonus, 50)]
      ..failures['fetchBalance'] = AppErrorCode.network;
    await pumpApp(tester, FakeAuthService(hasSession: true), wallet: wallet);
    wallet.failures['fetchBalance'] = AppErrorCode.network;
    await openScreen(
      tester,
      (services, state) => LedgerScreen(services: services, state: state),
    );

    expect(find.text(network), findsOneWidget);
    expect(find.textContaining('kredi', findRichText: true), findsNothing);
    expect(find.byType(ListItem), findsNothing);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(find.text(network), findsNothing);
    expect(richText('240 kredi'), findsOneWidget);
    expect(find.text('45 kredi emanette bekliyor'), findsOneWidget);
    expect(find.text('Hoş geldin bonusu'), findsOneWidget);
  });

  testWidgets('bakiye biliniyorsa yenilenememesi hata göstermez', (
    tester,
  ) async {
    wallet.entries = [entry(LedgerType.signupBonus, 50)];
    await pumpApp(tester, FakeAuthService(hasSession: true), wallet: wallet);
    wallet.failures['fetchBalance'] = AppErrorCode.network;
    await openScreen(
      tester,
      (services, state) => LedgerScreen(services: services, state: state),
    );

    expect(find.text(network), findsNothing);
    expect(richText('240 kredi'), findsOneWidget);
    expect(find.text('Hoş geldin bonusu'), findsOneWidget);
  });

  testWidgets('hareketler okunamazsa bakiyenin altında hata görünür', (
    tester,
  ) async {
    wallet.failures['fetchLedger'] = AppErrorCode.unexpected;
    await open(tester);

    expect(richText('240 kredi'), findsOneWidget);
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('aşağı çekince bakiye, emanet ve hareketler yenilenir', (
    tester,
  ) async {
    await open(tester);
    wallet
      ..balance = 210
      ..held = 30
      ..entries = [entry(LedgerType.escrowHold, -30, balanceAfter: 210)];

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(richText('210 kredi'), findsOneWidget);
    expect(find.text('30 kredi emanette bekliyor'), findsOneWidget);
    expect(find.text('Emanete alındı'), findsOneWidget);
  });

  testWidgets('tutar ve bakiye aynı sağ eksendedir; çizgi ilk satırda yoktur', (
    tester,
  ) async {
    wallet.entries = [
      entry(LedgerType.gameReward, 2, relatedName: 'Sudoku'),
      entry(LedgerType.escrowHold, -30, id: 'e2', balanceAfter: 8),
    ];
    await open(tester);

    for (final text in ['+2', '240', '\u221230', '8']) {
      expect(tester.getRect(find.text(text)).right, 340, reason: text);
    }
    expect(tester.getRect(find.text('Günün bulmacası')).left, 72 + 16);
    expect(
      tester.getRect(find.text('Sudoku')).top -
          tester.getRect(find.text('Günün bulmacası')).bottom,
      2,
    );
    expect(
      tester
          .widgetList<ListItem>(find.byType(ListItem))
          .map((item) => item.divider),
      [false, true],
    );
    final number = tester.widget<RichText>(richText('240 kredi')).text;
    final sizes = <double?>[];
    number.visitChildren((span) {
      if (span.toPlainText(includeSemanticsLabels: false).isNotEmpty) {
        sizes.add(span.style?.fontSize);
      }
      return true;
    });
    expect(sizes, contains(AppText.display.fontSize));
  });

  testWidgets('%130 yazı boyutunda ve en uzun değerlerde metin kesilmez', (
    tester,
  ) async {
    wallet
      ..balance = 2147483647
      ..held = 2147483647
      ..entries = [
        entry(
          LedgerType.adminAdjust,
          -2147483647,
          balanceAfter: 2147483647,
          note: 'Uzun gerekçe ' * 15,
        ),
        entry(
          LedgerType.escrowRelease,
          9,
          id: 'e2',
          relatedName: 'Calculus 1-2 eğitimi veriyorum',
          feeAmount: 1,
        ),
      ];
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
