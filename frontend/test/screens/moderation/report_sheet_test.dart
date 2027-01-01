import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/report_group.dart';
import 'package:kampusmentor/screens/moderation/report_sheet.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/widgets/page_scaffold.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const missing = 'Ne olduğunu yaz.';
const sent = 'Şikâyetin alındı. Moderatör inceleyecek.';
const optional = 'Ayrıntı (isteğe bağlı)';
const required = 'Ayrıntı';

void main() {
  late FakeModerationService moderation;

  setUp(() => moderation = FakeModerationService());

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      moderation: moderation,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, _) => PageScaffold(
        title: 'Deneme',
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showReportSheet(
              context,
              services.moderation,
              ReportTarget.listing,
              'a',
            ),
            child: const Text('Aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
  }

  final send = button('Gönder');
  Future<void> choose(WidgetTester tester, ReportReason reason) =>
      tapAndSettle(tester, find.text(reason.label));

  testWidgets('nedenler sırayla görünür; seçilmeden [Gönder] pasiftir', (
    tester,
  ) async {
    await open(tester);
    var above = tester.getTopLeft(find.text('Neden?')).dy;
    for (final text in [
      'Spam ya da reklam',
      'Hakaret ya da uygunsuz içerik',
      'Dolandırıcılık ya da yanıltıcı bilgi',
      'Akademik dürüstlüğe aykırı',
      'Ör. sınavda yardım istemek',
      'Diğer',
      optional,
      'Moderatöre yardımcı olacak bilgiyi yaz.',
      '0/500',
    ]) {
      final top = tester.getTopLeft(find.text(text)).dy;
      expect(top, greaterThan(above), reason: text);
      above = top;
    }
    expect(isEnabled(tester, send), isFalse);

    await choose(tester, ReportReason.fraud);
    expect(isEnabled(tester, send), isTrue);
  });

  testWidgets('şikâyet kırpılmış ayrıntıyla gider, pencere kapanır', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, ReportReason.academicDishonesty);
    await tester.enterText(field(optional), '  Sınav sorusu satıyor. ');
    await tapAndSettle(tester, send);
    expect(moderation.calls, [
      'createReport listing|a|academicDishonesty|Sınav sorusu satıyor.',
    ]);
    expect(send, findsNothing);
    expect(find.text(sent), findsOneWidget);
  });

  testWidgets('[37] "Diğer"de ayrıntı zorunludur', (tester) async {
    await open(tester);
    await choose(tester, ReportReason.other);
    expect(find.text(required), findsOneWidget);
    expect(find.text(optional), findsNothing);

    await tester.enterText(field(required), '   ');
    await tapAndSettle(tester, send);
    expect(find.text(missing), findsOneWidget);
    expect(moderation.calls, isEmpty);

    // Başka neden seçilince ayrıntı yine isteğe bağlıdır.
    await choose(tester, ReportReason.abuse);
    expect(find.text(missing), findsNothing);
    expect(find.text(optional), findsOneWidget);

    await choose(tester, ReportReason.other);
    await tester.enterText(field(required), 'Numaramı istedi.');
    await tapAndSettle(tester, send);
    expect(moderation.calls, ['createReport listing|a|other|Numaramı istedi.']);
  });

  testWidgets('501. karakter yazılamaz', (tester) async {
    await open(tester);
    await tester.enterText(field(optional), 'ş' * 500);
    await tester.enterText(field(optional), 'ş' * 501);
    await tester.pump();
    expect(find.text('500/500'), findsOneWidget);
  });

  testWidgets('önceki şikâyeti açıksa pencere kapanır ve nedeni yazar', (
    tester,
  ) async {
    moderation.failures['createReport'] = AppErrorCode.alreadyExists;
    await open(tester);
    await choose(tester, ReportReason.spam);
    await tapAndSettle(tester, send);
    expect(send, findsNothing);
    expect(find.text('Bunu zaten şikâyet ettin.'), findsOneWidget);
    expect(find.text(sent), findsNothing);
  });

  testWidgets('gönderilemezse pencere, seçim ve ayrıntı kalır', (tester) async {
    moderation.failures['createReport'] = AppErrorCode.network;
    await open(tester);
    await choose(tester, ReportReason.spam);
    await tester.enterText(field(optional), 'Reklam');
    await tapAndSettle(tester, send);
    expect(find.text(network), findsOneWidget);
    expect(textOf(tester, optional), 'Reklam');

    await tapAndSettle(tester, send);
    expect(moderation.calls, [
      'createReport listing|a|spam|Reklam',
      'createReport listing|a|spam|Reklam',
    ]);
    expect(find.text(sent), findsOneWidget);
  });

  testWidgets('gönderilirken seçim değişmez, istek yinelenmez', (tester) async {
    final slow = moderation.pending['createReport'] = Completer();
    await open(tester);
    await choose(tester, ReportReason.spam);
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    await tester.tap(find.byType(TextButton).last, warnIfMissed: false);
    await tester.tap(find.text('Diğer'));
    await tester.pump();
    expect(find.text(optional), findsOneWidget);
    expect(moderation.calls, hasLength(1));

    // Elle kapatılan pencere, altındaki ekranı kapatmaz.
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('Deneme'), findsOneWidget);
    expect(find.text(sent), findsOneWidget);
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    await choose(tester, ReportReason.other);
    await tapAndSettle(tester, send);
    expectNoClippedText(tester);
  });
}
