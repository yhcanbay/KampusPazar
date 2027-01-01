import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/chat/dispute_chat_screen.dart';
import 'package:kampusmentor/screens/moderation/dispute_review_screen.dart';
import 'package:kampusmentor/screens/moderation/moderation_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const stateChanged = 'Bu arada durum değişti. Ekran yenilendi.';
const saved = 'Karar kaydedildi.';
const noNote = 'Gerekçe yaz.';
const refund = 'Krediyi yardım alana iade et';
const release = 'Krediyi yardım edene aktar';
const question = 'Karar kaydedilsin mi?';

void main() {
  late FakeModerationService moderation;

  setUp(
    () => moderation = FakeModerationService()
      ..disputes = [dispute()]
      ..disputeMessages = [disputeMessage('a')],
  );

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true)..roles = ['student', 'moderator'],
      moderation: moderation,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => ModerationScreen(services: services, state: state),
    );
    moderation.calls.clear();
    await openScreen(
      tester,
      (services, _) => DisputeReviewScreen(
        services: services,
        bookingId: 'a',
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(DisputeReviewScreen),
        matching: find.byType(Text),
      ),
    ))
      ?text.data,
  ];

  final save = button('Kararı kaydet');
  final reviewScreen = find.byType(DisputeReviewScreen);

  Future<void> decide(
    WidgetTester tester,
    String option, {
    String note = 'Mesajlar dersin yapılmadığını gösteriyor.',
  }) async {
    await tapAndSettle(tester, find.text(option));
    await tester.enterText(field('Gerekçe'), note);
    await tapAndSettle(tester, save);
  }

  List<String> resolved() => [
    for (final call in moderation.calls)
      if (call.startsWith('resolveDispute')) call,
  ];

  void expectBackInList(WidgetTester tester, String message) {
    expect(reviewScreen, findsNothing);
    expect(find.byType(ModerationScreen), findsOneWidget);
    expect(find.text(message), findsOneWidget);
  }

  testWidgets('iş, taraflar, itiraz nedeni ve kararlar görünür', (
    tester,
  ) async {
    await open(tester);
    expect(texts(tester), [
      'İnceleme',
      'İtiraz',
      ...['Calculus 1-2 eğitimi veriyorum', '30'],
      ...['Yardım alan', 'Elif Aydın'],
      ...['Yardım eden', 'Selin Koç'],
      ...['Kabul', 'Dün'],
      ...['İtiraz nedeni', 'Ders yapılmadı.'],
      'Sohbetin tamamını oku',
      'Karar',
      ...[refund, '30 kredi'],
      ...[release, '27 kredi, %10 kesinti'],
      ...['Gerekçe', 'İki taraf da görür.', '0/500'],
      'Kararı kaydet',
    ]);
    expect(isEnabled(tester, save), isFalse);
  });

  testWidgets('teslim edilen işte "Tamamlandı" satırı da vardır', (
    tester,
  ) async {
    moderation.disputes = [
      dispute(deliveredAt: DateTime(2026, 12, 20, 14, 20)),
    ];
    await open(tester);
    expect(texts(tester).sublist(8, 12), [
      ...['Kabul', 'Dün'],
      ...['Tamamlandı', 'Bugün 14.20'],
    ]);
  });

  testWidgets('sohbet açılır; dönünce karar ve gerekçe kalır', (tester) async {
    await open(tester);
    await tapAndSettle(tester, find.text(refund));
    await tester.enterText(field('Gerekçe'), 'Ders yapılmamış.');
    await tapAndSettle(tester, button('Sohbetin tamamını oku'));
    expect(find.byType(DisputeChatScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Geri').last);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'Gerekçe'), 'Ders yapılmamış.');
    expect(isEnabled(tester, save), isTrue);
  });

  testWidgets('[1] [FR-044 AC1] gerekçesiz karar kaydedilmez', (tester) async {
    await open(tester);
    await decide(tester, refund, note: '   ');
    expect(find.text(noNote), findsOneWidget);
    expect(find.text(question), findsNothing);
    expect(resolved(), isEmpty);

    await decide(tester, refund, note: ' Ders yapılmamış. ');
    expect(find.text(noNote), findsNothing);
    expect(find.text(question), findsOneWidget);
  });

  testWidgets('gerekçe hatası, alan ekranın altındayken de görünür olur', (
    tester,
  ) async {
    await open(tester);
    tester.view.physicalSize = const Size(360, 600);
    await tapAndSettle(tester, find.text(refund));
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    final buttonTop = tester.getTopLeft(save).dy;
    expect(tester.getTopLeft(field('Gerekçe')).dy, greaterThan(buttonTop));

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.text(noNote)).dy, lessThan(buttonTop));
  });

  testWidgets('[39] aktarımda net tutar ve kesinti yazar', (tester) async {
    await open(tester);
    await decide(tester, release);
    expect(find.text(question), findsOneWidget);
    expect(
      find.text(
        'Yardım edene 27 kredi geçer, 3 kredi kesilir. Karar geri alınamaz.',
      ),
      findsOneWidget,
    );
    await tester.tap(button('Geri dön'));
    await tester.pumpAndSettle();
    expect(resolved(), isEmpty);

    await tapAndSettle(tester, save);
    moderation.disputes = [];
    await tester.tap(button('Kararı kaydet').last);
    await tester.pumpAndSettle();
    expect(resolved(), [
      'resolveDispute a|completed|Mesajlar dersin yapılmadığını gösteriyor.',
    ]);
    expectBackInList(tester, saved);
    expect(find.text('İtirazlar (0)'), findsOneWidget);
  });

  testWidgets('[39] iadede emanetin tamamı yazar', (tester) async {
    await open(tester);
    await decide(tester, refund, note: ' Ders yapılmamış. ');
    expect(
      find.text(
        '30 kredi yardım alana hemen iade edilir. Karar geri alınamaz.',
      ),
      findsOneWidget,
    );
    await tester.tap(button('Kararı kaydet').last);
    await tester.pumpAndSettle();
    expect(resolved(), ['resolveDispute a|refunded|Ders yapılmamış.']);
    expectBackInList(tester, saved);
  });

  testWidgets('itiraz çözülmüşse listeye dönülür', (tester) async {
    moderation.disputes = [];
    await open(tester);
    expectBackInList(tester, stateChanged);
  });

  testWidgets('karar verilirken çözüldüyse listeye dönülür', (tester) async {
    await open(tester);
    moderation
      ..onResolve = (() => moderation.disputes = [])
      ..failures['resolveDispute'] = AppErrorCode.stateChanged;
    await decide(tester, refund);
    await tester.tap(button('Kararı kaydet').last);
    await tester.pumpAndSettle();
    expectBackInList(tester, stateChanged);
  });

  testWidgets('kaydedilemezse karar ve gerekçe kalır', (tester) async {
    await open(tester);
    moderation.failures['resolveDispute'] = AppErrorCode.network;
    await decide(tester, refund, note: 'Ders yapılmamış.');
    await tester.tap(button('Kararı kaydet').last);
    await tester.pumpAndSettle();
    expect(find.text(network), findsOneWidget);
    expect(textOf(tester, 'Gerekçe'), 'Ders yapılmamış.');
    expect(isEnabled(tester, save), isTrue);
  });

  testWidgets('501. karakter yazılamaz', (tester) async {
    await open(tester);
    await tester.enterText(field('Gerekçe'), 'ş' * 500);
    await tester.enterText(field('Gerekçe'), 'ş' * 501);
    await tester.pump();
    expect(find.text('500/500'), findsOneWidget);
  });

  testWidgets('%130 yazı boyutunda en büyük değerlerde metin kesilmez', (
    tester,
  ) async {
    moderation.disputes = [dispute(price: 2147483647, feePercent: 50)];
    await open(tester, scale: 1.3);
    await decide(tester, release);
    expectNoClippedText(tester);
  });
}
