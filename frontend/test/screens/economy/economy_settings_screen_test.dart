import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/economy_setting.dart';
import 'package:kampusmentor/screens/economy/economy_settings_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_economy_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const updated = 'Ayar güncellendi.';
const rangeError = '0–20 arasında bir tam sayı yaz.';

void main() {
  late FakeEconomyService economy;

  setUp(() => economy = FakeEconomyService());

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true)..roles = ['student', 'admin'],
      economy: economy,
      scale: scale,
    );
    // Defter'in okuması sayılmaz.
    economy.calls.clear();
    await openScreen(
      tester,
      (services, state) =>
          EconomySettingsScreen(services: services, state: state),
    );
  }

  Finder row(String title) =>
      find.ancestor(of: find.text(title), matching: find.byType(InkWell)).first;

  List<String> rowTexts(WidgetTester tester, String title) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: row(title), matching: find.byType(Text)),
    ))
      text.data!,
  ];

  final sheet = find.byType(BottomSheet);

  Future<void> openReward(WidgetTester tester) =>
      tapAndSettle(tester, row('Bulmaca ödülü'));

  Future<void> save(WidgetTester tester, String value) async {
    await tester.enterText(field('Kredi'), value);
    await tapAndSettle(tester, button('Kaydet'));
  }

  testWidgets('yedi ayar sırasıyla, birimleriyle görünür', (tester) async {
    await open(tester);

    expect(find.text('Ekonomi ayarları'), findsOneWidget);
    expect(
      find.text(
        'Değişiklik sonraki işlemlerde geçerli olur. Geçmiş işlemler '
        'değişmez.',
      ),
      findsOneWidget,
    );
    const rows = [
      ['Hoş geldin bonusu', 'İlk girişte, bir kez', '50 kredi'],
      ['Bulmaca ödülü', 'Kazanılan her bulmaca', '2 kredi'],
      ['Günlük ödül sınırı', 'Günde ödül alınan en çok bulmaca', '3'],
      ['Seri uzunluğu', 'Bonus için gereken ardışık gün', '7 gün'],
      ['Seri bonusu', 'Seri tamamlanınca', '50 kredi'],
      ['Kesinti oranı', 'Tamamlanan işten yakılan', '%10'],
      ['Otomatik tamamlanma', 'Teslimden sonra yanıt gelmezse', '48 saat'],
    ];
    var top = 0.0;
    for (final texts in rows) {
      expect(rowTexts(tester, texts.first), texts);
      final rect = tester.getRect(row(texts.first));
      expect(rect.top, greaterThan(top), reason: texts.first);
      top = rect.top;
    }
  });

  testWidgets('pencere ayarın adı, alanı ve şu anki değeriyle açılır', (
    tester,
  ) async {
    const windows = {
      'Hoş geldin bonusu': ('Kredi', '50', '0–1000', '50'),
      'Bulmaca ödülü': ('Kredi', '2', '0–20', '2'),
      'Günlük ödül sınırı': ('Bulmaca', '3', '0–3', '3'),
      'Seri uzunluğu': ('Gün', '7', '2–30', '7'),
      'Seri bonusu': ('Kredi', '50', '0–500', '50'),
      'Kesinti oranı': ('Yüzde', '10', '0–50', '10'),
      'Otomatik tamamlanma': ('Saat', '48', '1–168', '48'),
    };
    await open(tester);
    for (final MapEntry(key: title, value: (label, text, range, current))
        in windows.entries) {
      await tapAndSettle(tester, row(title));
      expect(
        find.descendant(of: sheet, matching: find.text(title)),
        findsOneWidget,
      );
      expect(textOf(tester, label), text);
      expect(
        find.text('$range arasında bir tam sayı. Şu an $current.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, button('Geri dön'));
      expect(sheet, findsNothing);
    }
    expect(economy.calls, ['fetchSettings']);
  });

  testWidgets('sınır dışındaki değer gönderilmez', (tester) async {
    await open(tester);
    await openReward(tester);

    for (final value in ['21', '', '-1', '2,5', '0x5', '9' * 30]) {
      await save(tester, value);
      expect(find.text(rangeError), findsOneWidget, reason: value);
    }
    expect(sheet, findsOneWidget);
    expect(economy.calls, ['fetchSettings']);
  });

  testWidgets('[FR-023] kaydedilen değer satırda görünür, pencere kapanır', (
    tester,
  ) async {
    await open(tester);
    await openReward(tester);
    await save(tester, ' 3 ');

    expect(economy.calls.last, 'updateSetting game_reward|3');
    expect(sheet, findsNothing);
    expect(rowTexts(tester, 'Bulmaca ödülü').last, '3 kredi');
    expect(rowTexts(tester, 'Seri bonusu').last, '50 kredi');
    expect(find.text(updated), findsOneWidget);

    await openReward(tester);
    expect(textOf(tester, 'Kredi'), '3');
  });

  testWidgets('sunucu hatasında pencere açık kalır, yazılan silinmez', (
    tester,
  ) async {
    economy.failures['updateSetting'] = AppErrorCode.network;
    await open(tester);
    await openReward(tester);
    await save(tester, '3');

    // Hata pencerenin içindedir; arkasında kalıp gözden kaçmaz.
    expect(
      find.descendant(of: sheet, matching: find.text(network)),
      findsOneWidget,
    );
    final error = tester.getRect(find.text(network));
    expect(error.top, greaterThan(tester.getRect(field('Kredi')).bottom));
    expect(error.bottom, lessThan(tester.getRect(button('Kaydet')).top));
    expect(textOf(tester, 'Kredi'), '3');
    expect(rowTexts(tester, 'Bulmaca ödülü').last, '2 kredi');
    expect(find.text(updated), findsNothing);

    // Hata yeni denemede kalkar.
    final saving = economy.pending['updateSetting'] = Completer();
    await tester.tap(button('Kaydet'));
    await tester.pump();
    expect(find.text(network), findsNothing);

    saving.complete();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(rowTexts(tester, 'Bulmaca ödülü').last, '3 kredi');
  });

  testWidgets('kaydederken ikinci dokunuş yok sayılır', (tester) async {
    final saving = economy.pending['updateSetting'] = Completer();
    await open(tester);
    await openReward(tester);
    await tester.enterText(field('Kredi'), '3');
    await tester.tap(button('Kaydet'));
    await tester.pump();
    await tester.tap(button('Kaydet'), warnIfMissed: false);
    await tester.pump();
    expect(economy.calls, ['fetchSettings', 'updateSetting game_reward|3']);

    saving.complete();
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });

  testWidgets('kaydederken pencere elle kapatılırsa ekran açık kalır', (
    tester,
  ) async {
    final saving = economy.pending['updateSetting'] = Completer();
    await open(tester);
    await openReward(tester);
    await tester.enterText(field('Kredi'), '3');
    await tester.tap(button('Kaydet'));
    await tester.pump();
    await tester.tap(button('Geri dön'));
    // Yanıt, pencere kapanırken gelir.
    await tester.pump(const Duration(milliseconds: 20));
    saving.complete();
    await tester.pumpAndSettle();

    expect(sheet, findsNothing);
    expect(rowTexts(tester, 'Bulmaca ödülü').last, '3 kredi');
    expect(find.text(updated), findsOneWidget);
  });

  testWidgets('yükleme hatası ekranda gösterilir, yeniden denenir', (
    tester,
  ) async {
    economy.outages['fetchSettings'] = AppErrorCode.network;
    await open(tester);
    expect(find.text(network), findsOneWidget);
    expect(find.text('Bulmaca ödülü'), findsNothing);
    economy.outages.clear();

    await tapAndSettle(tester, button('Tekrar dene'));
    expect(find.text(network), findsNothing);
    expect(find.text('Bulmaca ödülü'), findsOneWidget);
  });

  testWidgets('aşağı çekince yenilenir; yenilenemezse satırlar kalır', (
    tester,
  ) async {
    Future<void> pull() async {
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
    }

    await open(tester);
    economy.settings['platform_fee_percent'] = 15;
    await pull();
    expect(rowTexts(tester, 'Kesinti oranı').last, '%15');

    economy.failures['fetchSettings'] = AppErrorCode.network;
    await pull();
    expect(find.text(network), findsOneWidget);
    expect(rowTexts(tester, 'Kesinti oranı').last, '%15');
  });

  testWidgets('ölçüler', (tester) async {
    await open(tester);
    final first = tester.getRect(row('Hoş geldin bonusu'));
    final intro = tester.getRect(find.textContaining('Değişiklik sonraki'));
    expect((first.left, first.right), (16.0, 344.0));
    expect(first.top - intro.bottom, 12);
    final title = tester.getRect(find.text('Hoş geldin bonusu'));
    final description = tester.getRect(find.text('İlk girişte, bir kez'));
    expect(title.top - first.top, 11);
    expect(description.top - title.bottom, 2);
    expect(first.bottom - description.bottom, 11);
    expect(tester.getRect(find.text('50 kredi').first).right, 344);
  });

  for (final setting in EconomySetting.values) {
    test('${setting.title}: sınırlar kabul edilir, dışı edilmez', () {
      expect(setting.parse('${setting.min}'), setting.min);
      expect(setting.parse('${setting.max}'), setting.max);
      expect(setting.parse('${setting.min - 1}'), isNull);
      expect(setting.parse('${setting.max + 1}'), isNull);
    });
  }

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
    await openReward(tester);
    await save(tester, '21');
    expectNoClippedText(tester);
  });
}
