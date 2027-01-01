import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/report_group.dart';
import 'package:kampusmentor/screens/moderation/dispute_review_screen.dart';
import 'package:kampusmentor/screens/moderation/moderation_screen.dart';
import 'package:kampusmentor/screens/moderation/report_review_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const noReports = 'Bekleyen şikâyet yok.';
const noDisputes = 'Bekleyen itiraz yok.';

void main() {
  late FakeModerationService moderation;

  setUp(
    () => moderation = FakeModerationService()
      ..openReports = [reportGroup()]
      ..disputes = [dispute(statusChangedAt: DateTime(2026, 12, 19, 9))],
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
      (services, state) => ModerationScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  /// Görünen metinler, yukarıdan aşağıya.
  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(ModerationScreen),
        matching: find.byType(Text),
      ),
    ))
      ?text.data,
  ];

  testWidgets('şikâyet: tür, neden ve tarih; tek şikâyette sayı yazmaz', (
    tester,
  ) async {
    await open(tester);
    expect(texts(tester), [
      'Şikâyetler ve itirazlar',
      ...['Şikâyetler (1)', 'İtirazlar (1)'],
      'Bugün\n12.10',
      'İlan: Calculus 1-2 eğitimi veriyorum',
      'Akademik dürüstlüğe aykırı',
    ]);
  });

  testWidgets('satırın adı şikâyet edilene göre değişir', (tester) async {
    moderation.openReports = [
      reportGroup(
        targetType: ReportTarget.message,
        title: 'Can Demir',
        reasons: [ReportReason.fraud, ReportReason.other],
        count: 3,
      ),
      reportGroup(targetType: ReportTarget.review, title: 'Elif Aydın'),
      reportGroup(targetType: ReportTarget.user, title: 'Onur Tekin'),
    ];
    await open(tester);
    expect(texts(tester).skip(2), [
      'İtirazlar (1)',
      'Bugün\n12.10',
      'Mesaj: Can Demir',
      'Dolandırıcılık ya da yanıltıcı bilgi, Diğer',
      '3 şikâyet',
      'Bugün\n12.10',
      'Değerlendirme: Elif Aydın',
      'Akademik dürüstlüğe aykırı',
      'Bugün\n12.10',
      'Kullanıcı: Onur Tekin',
      'Akademik dürüstlüğe aykırı',
    ]);
    expect(find.text('Şikâyetler (3)'), findsOneWidget);
  });

  testWidgets('itiraz: ilan, iki taraf ve kredi', (tester) async {
    await open(tester);
    await tester.tap(find.text('İtirazlar (1)'));
    await tester.pumpAndSettle();
    expect(texts(tester).skip(3), [
      'Dün',
      'Calculus 1-2 eğitimi veriyorum',
      'Yardım alan: Elif Aydın',
      'Yardım eden: Selin Koç',
      '30',
    ]);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('ok ve kredi satırda dikey ortalanır', (tester) async {
    await open(tester);
    double center(Finder finder) => tester.getCenter(finder).dy;
    final arrow = find.byIcon(Icons.chevron_right);
    expect(center(arrow), closeTo(center(find.byType(ListItem)), 0.6));
    expect(tester.widget<Icon>(arrow).color, AppColors.textSecondary);

    await tester.tap(find.text('İtirazlar (1)'));
    await tester.pumpAndSettle();
    expect(
      center(find.byType(CreditCircle)),
      closeTo(center(find.byType(ListItem)), 0.6),
    );
  });

  testWidgets('boş listelerde sayı 0 yazar', (tester) async {
    moderation
      ..openReports = []
      ..disputes = [];
    await open(tester);
    expect(find.text(noReports), findsOneWidget);
    expect(find.text(noDisputes), findsNothing);
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
    expect(find.text('Şikâyetler (0)'), findsOneWidget);

    await tester.tap(find.text('İtirazlar (0)'));
    await tester.pumpAndSettle();
    expect(find.text(noDisputes), findsOneWidget);
    expect(find.text(noReports), findsNothing);
  });

  testWidgets('yüklenirken sayı yazmaz; biri okunamazsa öteki görünür', (
    tester,
  ) async {
    moderation.outages['fetchDisputes'] = AppErrorCode.network;
    await open(tester);
    expect(find.text('Şikâyetler (1)'), findsOneWidget);
    expect(find.text('İtirazlar'), findsOneWidget);
    expect(find.text(network), findsNothing);

    await tester.tap(find.text('İtirazlar'));
    await tester.pumpAndSettle();
    expect(find.text(network), findsOneWidget);

    moderation.outages.clear();
    final slow = moderation.pending['fetchDisputes'] = Completer();
    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();
    expect(find.text('İtirazlar'), findsOneWidget);
    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('İtirazlar (1)'), findsOneWidget);
    expect(find.text('Yardım alan: Elif Aydın'), findsOneWidget);
  });

  testWidgets('geç gelen eski yanıt sayıyı değiştirmez', (tester) async {
    await open(tester);
    final slow = moderation.pending['fetchOpenReports'] = Completer();
    final state = tester.state(find.byType(ModerationScreen)) as dynamic;
    // ignore: avoid_dynamic_calls
    unawaited(state.reload() as Future<void>);
    await tester.pump();
    moderation
      ..pending.clear()
      ..openReports = [];
    // ignore: avoid_dynamic_calls
    unawaited(state.reload() as Future<void>);
    await tester.pumpAndSettle();
    expect(find.text('Şikâyetler (0)'), findsOneWidget);

    slow.complete();
    await tester.pumpAndSettle();
    expect(find.text('Şikâyetler (0)'), findsOneWidget);
    expect(find.text(noReports), findsOneWidget);
  });

  testWidgets('satırlar incelemeyi açar; dönünce iki liste de yenilenir', (
    tester,
  ) async {
    moderation.reports = [report()];
    await open(tester);
    await tester.tap(find.byType(ListItem));
    await tester.pumpAndSettle();
    final review = tester.widget<ReportReviewScreen>(
      find.byType(ReportReviewScreen),
    );
    expect((review.targetType, review.targetId), (ReportTarget.listing, 'a'));

    moderation.openReports = [
      reportGroup(targetId: 'b'),
      reportGroup(targetId: 'c'),
    ];
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('Şikâyetler (2)'), findsOneWidget);

    await tester.tap(find.text('İtirazlar (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ListItem));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DisputeReviewScreen>(find.byType(DisputeReviewScreen))
          .bookingId,
      'a',
    );
    moderation.disputes = [];
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text(noDisputes), findsOneWidget);
    expect(find.text('İtirazlar (0)'), findsOneWidget);
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    moderation.openReports = [
      for (var i = 0; i < 12; i++)
        reportGroup(
          targetId: '$i',
          title: 'Diferansiyel denklemler sınavına birlikte hazırlanalım',
          reasons: ReportReason.values,
          count: 12,
        ),
    ];
    await open(tester, scale: 1.3);
    expect(find.text('Şikâyetler (12)'), findsOneWidget);
    expectNoClippedText(tester);
  });
}
