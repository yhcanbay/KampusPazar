import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/models/report_group.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/moderation/moderation_screen.dart';
import 'package:kampusmentor/screens/moderation/report_review_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/option_list.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/fake_profile_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const stateChanged = 'Bu arada durum değişti. Ekran yenilendi.';
const saved = 'Karar kaydedildi.';
const gone = 'Bu içerik artık yok.';
const alreadySuspended = 'Bu hesap zaten askıda.';
const onlyAdmin = 'Bu hesabı yalnız admin askıya alabilir.';
const adminAccount = 'Admin hesabı askıya alınamaz.';
const suspendQuestion = 'Kullanıcı askıya alınsın mı?';
const effects =
    'Bekleyen ve süren işleri iptal edilir, emanetteki krediler alıcılara '
    'döner.';

const onur = ListingOwner(
  id: 'onur',
  fullName: 'Onur Tekin',
  avatarUrl: null,
  ratingAvg: 0,
  ratingCount: 0,
  departmentName: 'Fizik',
  classYear: 2,
);

void main() {
  late FakeModerationService moderation;
  late FakeAuthService auth;
  late FakeListingService listings;

  setUp(() {
    auth = FakeAuthService(hasSession: true)..roles = ['student', 'moderator'];
    listings = FakeListingService()..listings = [calculus(owner: onur)];
    moderation = FakeModerationService()
      ..openReports = [reportGroup()]
      ..reports = [
        report(
          reason: ReportReason.academicDishonesty,
          details: 'Sınav sorusu satıyor.',
        ),
      ]
      ..content = ReportedListing(calculus(owner: onur));
  });

  /// İncelemeyi, listesinin üstünde açar.
  Future<void> open(
    WidgetTester tester, {
    ReportTarget targetType = ReportTarget.listing,
    double scale = 1,
  }) async {
    await pumpApp(
      tester,
      auth,
      moderation: moderation,
      listings: listings,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => ModerationScreen(services: services, state: state),
    );
    moderation.calls.clear();
    await openScreen(
      tester,
      (services, state) => ReportReviewScreen(
        services: services,
        state: state,
        targetType: targetType,
        targetId: 'a',
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  /// Çekerek yenilemenin isteği göndermesini bekler; süren gösterge
  /// `pumpAndSettle` ile beklenemez.
  Future<void> pumpRefresh(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(ReportReviewScreen),
        matching: find.byType(Text),
      ),
    ))
      ?text.data,
  ];

  final save = button('Kararı kaydet');
  final close = button('Şikâyeti kapat');
  final reviewScreen = find.byType(ReportReviewScreen);

  ListOption<ReportDecision> option(WidgetTester tester, String label) => tester
      .widget<OptionList<ReportDecision>>(
        find.byType(OptionList<ReportDecision>),
      )
      .options
      .singleWhere((option) => option.label == label);

  Future<void> choose(WidgetTester tester, String label) =>
      tapAndSettle(tester, find.text(label));

  Future<void> refresh(WidgetTester tester) async {
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, 500),
    );
    await tester.pumpAndSettle();
  }

  List<String> resolved() => [
    for (final call in moderation.calls)
      if (call.startsWith('resolveReport')) call,
  ];

  void expectBackInList(WidgetTester tester, String message) {
    expect(reviewScreen, findsNothing);
    expect(find.byType(ModerationScreen), findsOneWidget);
    expect(find.text(message), findsOneWidget);
  }

  group('içerik', () {
    testWidgets('ilan: kart, şikâyet ve kararlar', (tester) async {
      await open(tester);
      expect(texts(tester), [
        'İnceleme',
        'İlan şikâyeti',
        'Calculus 1-2 eğitimi veriyorum',
        '30',
        calculus().description,
        'Teklif · Onur Tekin',
        ...['Neden', 'Akademik dürüstlüğe aykırı'],
        ...['Şikâyet eden', 'Can Demir · Bugün 12.10'],
        ...['Ayrıntı', 'Can Demir: Sınav sorusu satıyor.'],
        'Karar',
        'İlanı kaldır',
        'İlanı kaldır ve kullanıcıyı askıya al',
        'Şikâyeti reddet',
        'Kararı kaydet',
      ]);
      expect(moderation.calls, [
        'fetchReportsOf listing|a',
        'fetchContent listing|a|r1',
        'fetchAccount onur',
      ]);
      expect(isEnabled(tester, save), isFalse);
    });

    testWidgets('mesaj: yalnız metni ve yazanı', (tester) async {
      moderation
        ..content = const ReportedMessage(
          authorId: 'onur',
          authorName: 'Onur Tekin',
          body: 'Paranı peşin gönder.',
          isRemoved: false,
        )
        ..reports = [report()];
      await open(tester, targetType: ReportTarget.message);
      expect(texts(tester), [
        'İnceleme',
        'Mesaj şikâyeti',
        ...['Paranı peşin gönder.', 'Onur Tekin'],
        ...['Neden', 'Spam ya da reklam'],
        ...['Şikâyet eden', 'Can Demir · Bugün 12.10'],
        'Karar',
        'Mesajı kaldır',
        'Mesajı kaldır ve kullanıcıyı askıya al',
        'Şikâyeti reddet',
        'Kararı kaydet',
      ]);
    });

    testWidgets('değerlendirme: yıldızlar, yorum ve yazanı', (tester) async {
      moderation.content = ReportedReview(review());
      await open(tester, targetType: ReportTarget.review);
      expect(texts(tester).skip(1).take(3), [
        'Değerlendirme şikâyeti',
        ...['Geç geldi.', 'Elif Aydın'],
      ]);
      expect(find.byIcon(Icons.star), findsNWidgets(4));
      expect(find.byIcon(Icons.star_border), findsOneWidget);
      expect(find.text('Değerlendirmeyi kaldır'), findsOneWidget);
      expect(
        find.text('Değerlendirmeyi kaldır ve kullanıcıyı askıya al'),
        findsOneWidget,
      );
    });

    testWidgets('yorumsuz değerlendirmede yıldızlar ve yazanı kalır', (
      tester,
    ) async {
      moderation.content = ReportedReview(review(comment: null));
      await open(tester, targetType: ReportTarget.review);
      expect(texts(tester).skip(1).take(3), [
        'Değerlendirme şikâyeti',
        'Elif Aydın',
        'Neden',
      ]);
    });

    testWidgets('kullanıcı: kimlik kartı ve iki karar', (tester) async {
      moderation.content = const ReportedUser(selin);
      await open(tester, targetType: ReportTarget.user);
      expect(texts(tester), [
        'İnceleme',
        'Kullanıcı şikâyeti',
        ...['SK', 'Selin Koç', 'Matematik, 4. sınıf', 'Örnek Üniversitesi'],
        ...['4,8 (12)', selin.bio],
        ...['Neden', 'Akademik dürüstlüğe aykırı'],
        ...['Şikâyet eden', 'Can Demir · Bugün 12.10'],
        ...['Ayrıntı', 'Can Demir: Sınav sorusu satıyor.'],
        'Karar',
        'Kullanıcıyı askıya al',
        'Şikâyeti reddet',
        'Kararı kaydet',
      ]);
    });

    testWidgets('birden çok şikâyette nedenin önünde de ad yazar', (
      tester,
    ) async {
      moderation.reports = [
        report(details: 'Aynı ilanı on kez açtı.'),
        report(
          id: 'r2',
          reporter: 'Kerem Tunç',
          reason: ReportReason.fraud,
          at: DateTime(2026, 12, 20, 13),
        ),
      ];
      await open(tester);
      expect(texts(tester).skip(6).take(8), [
        'Neden',
        'Can Demir: Spam ya da reklam',
        'Kerem Tunç: Dolandırıcılık ya da yanıltıcı bilgi',
        'Şikâyet eden',
        'Can Demir · Bugün 12.10',
        'Kerem Tunç · Bugün 13.00',
        'Ayrıntı',
        'Can Demir: Aynı ilanı on kez açtı.',
      ]);
    });

    testWidgets('ilan kartı ilanı, kullanıcı kartı profili açar', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Teklif · Onur Tekin'));
      expect(
        tester
            .widget<ListingDetailScreen>(find.byType(ListingDetailScreen))
            .listingId,
        'a',
      );

      moderation.content = const ReportedUser(selin);
      await open(tester, targetType: ReportTarget.user);
      await tapAndSettle(tester, find.text('Matematik, 4. sınıf'));
      expect(
        tester.widget<UserProfileScreen>(find.byType(UserProfileScreen)).userId,
        'selin',
      );
    });

    testWidgets('ölçüler', (tester) async {
      await open(tester);
      final card = tester.getRect(
        find
            .ancestor(
              of: find.text('Teklif · Onur Tekin'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      final title = tester.getRect(find.text('İlan şikâyeti'));
      expect((card.left, card.width), (16, 360 - 32));
      expect(card.top, closeTo(title.bottom + 16, 0.01));
      final heading = tester.getRect(find.text(calculus().title));
      expect(heading.left, card.left + 12);
      expect(tester.getRect(find.byType(CreditCircle)).right, card.right - 12);
      expect(
        tester.getRect(find.text('Teklif · Onur Tekin')).bottom,
        closeTo(card.bottom - 10, 0.01),
      );
      expect(tester.getRect(save).width, 360 - 32);
    });

    testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
      moderation.reports = [
        for (var i = 0; i < 3; i++)
          report(
            id: '$i',
            reporter: 'Ad Soyad ' * 6,
            details: 'Uzun ayrıntı ' * 38,
          ),
      ];
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
    });
  });

  group('karar', () {
    for (final (type, label, question, detail) in [
      (
        ReportTarget.listing,
        'İlanı kaldır',
        'İlan kaldırılsın mı?',
        'Bekleyen başvurular reddedilir ve ilan yeniden açılamaz.',
      ),
      (
        ReportTarget.message,
        'Mesajı kaldır',
        'Mesaj kaldırılsın mı?',
        "Yerinde 'Bu mesaj kaldırıldı' yazar.",
      ),
      (
        ReportTarget.review,
        'Değerlendirmeyi kaldır',
        'Değerlendirme kaldırılsın mı?',
        'Puan ortalamasından da çıkar.',
      ),
    ]) {
      testWidgets('$label onay ister, sonra listeye döner', (tester) async {
        await open(tester, targetType: type);
        await choose(tester, label);
        await tapAndSettle(tester, save);
        expect(find.text(question), findsOneWidget);
        expect(find.text(detail), findsOneWidget);
        await tester.tap(button('Geri dön'));
        await tester.pumpAndSettle();
        expect(resolved(), isEmpty);
        expect(isEnabled(tester, save), isTrue);

        await tapAndSettle(tester, save);
        moderation.openReports = [];
        await tester.tap(button(label));
        await tester.pumpAndSettle();
        expect(resolved(), ['resolveReport r1|removeContent']);
        expectBackInList(tester, saved);
        expect(find.text('Şikâyetler (0)'), findsOneWidget);
      });
    }

    testWidgets('kaldırma ve askıda yalnız askı onayı sorulur', (tester) async {
      await open(tester);
      await choose(tester, 'İlanı kaldır ve kullanıcıyı askıya al');
      await tapAndSettle(tester, save);
      expect(find.text(suspendQuestion), findsOneWidget);
      expect(
        find.text("İlan kaldırılır, Onur Tekin'in erişimi kesilir. $effects"),
        findsOneWidget,
      );
      await tester.tap(button('Askıya al'));
      await tester.pumpAndSettle();
      expect(resolved(), ['resolveReport r1|removeAndSuspend']);
      expectBackInList(tester, saved);
    });

    testWidgets('kullanıcı şikâyetinde askı onayı erişimle başlar', (
      tester,
    ) async {
      moderation.content = const ReportedUser(selin);
      await open(tester, targetType: ReportTarget.user);
      await choose(tester, 'Kullanıcıyı askıya al');
      await tapAndSettle(tester, save);
      expect(
        find.text("Selin Koç'un erişimi kesilir. $effects"),
        findsOneWidget,
      );
      await tester.tap(button('Askıya al'));
      await tester.pumpAndSettle();
      expect(resolved(), ['resolveReport r1|suspend']);
    });

    testWidgets('reddetmek onay sormaz', (tester) async {
      await open(tester);
      await choose(tester, 'Şikâyeti reddet');
      await tapAndSettle(tester, save);
      expect(resolved(), ['resolveReport r1|dismiss']);
      expectBackInList(tester, saved);
    });

    testWidgets('moderatör, başka moderatör için askıyı seçemez', (
      tester,
    ) async {
      moderation.account = const ReportedAccount(
        isSuspended: false,
        roles: {'student', 'moderator'},
      );
      await open(tester);
      const label = 'İlanı kaldır ve kullanıcıyı askıya al';
      expect(option(tester, label).enabled, isFalse);
      expect(find.text(onlyAdmin), findsOneWidget);
      await choose(tester, label);
      expect(isEnabled(tester, save), isFalse);

      await choose(tester, 'İlanı kaldır');
      expect(isEnabled(tester, save), isTrue);
    });

    testWidgets('admin, moderatör için askıyı seçebilir', (tester) async {
      auth.roles = ['student', 'admin'];
      moderation.account = const ReportedAccount(
        isSuspended: false,
        roles: {'student', 'moderator'},
      );
      await open(tester);
      expect(
        option(tester, 'İlanı kaldır ve kullanıcıyı askıya al').enabled,
        isTrue,
      );
      expect(find.text(onlyAdmin), findsNothing);
    });

    for (final role in ['moderator', 'admin']) {
      testWidgets('[36] admin hesabı askıya alınamaz ($role)', (tester) async {
        auth.roles = ['student', role];
        moderation
          ..content = const ReportedUser(selin)
          ..account = const ReportedAccount(
            isSuspended: false,
            roles: {'student', 'admin'},
          );
        await open(tester, targetType: ReportTarget.user);
        expect(option(tester, 'Kullanıcıyı askıya al').enabled, isFalse);
        expect(find.text(adminAccount), findsOneWidget);
        await choose(tester, 'Kullanıcıyı askıya al');
        expect(isEnabled(tester, save), isFalse);
      });
    }

    testWidgets('kaydedilemezse ekran ve seçim kalır', (tester) async {
      await open(tester);
      moderation.failures['resolveReport'] = AppErrorCode.network;
      await choose(tester, 'Şikâyeti reddet');
      await tapAndSettle(tester, save);
      expect(find.text(network), findsOneWidget);
      expect(reviewScreen, findsOneWidget);
      await tapAndSettle(tester, save);
      expect(resolved(), hasLength(2));
      expectBackInList(tester, saved);
    });

    testWidgets('kaydedilirken seçim değişmez ve ekran yenilenmez', (
      tester,
    ) async {
      await open(tester);
      await choose(tester, 'Şikâyeti reddet');
      final slow = moderation.pending['resolveReport'] = Completer();
      moderation.onResolve = () => moderation.reports = [];
      await tester.tap(save);
      await tester.pump();
      await tester.tap(find.text('İlanı kaldır'));
      await tester.tap(find.text('Teklif · Onur Tekin'));
      await tester.pump();
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(
        tester
            .widget<OptionList<ReportDecision>>(
              find.byType(OptionList<ReportDecision>),
            )
            .value,
        ReportDecision.dismiss,
      );
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 500),
      );
      await pumpRefresh(tester);
      expect(find.text(stateChanged), findsNothing);
      expect(
        moderation.calls.where((call) => call.startsWith('fetchReportsOf')),
        hasLength(1),
      );

      slow.complete();
      await tester.pumpAndSettle();
      expect(resolved(), ['resolveReport r1|dismiss']);
      expectBackInList(tester, saved);
    });

    testWidgets('yoldaki yenileme, kaydedilen kararı başkasınınki sanmaz', (
      tester,
    ) async {
      await open(tester);
      await choose(tester, 'Şikâyeti reddet');
      final slowRead = moderation.pending['fetchReportsOf'] = Completer();
      final slowSave = moderation.pending['resolveReport'] = Completer();
      moderation.reports = [];
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 500),
      );
      await pumpRefresh(tester);
      expect(
        moderation.calls.where((call) => call.startsWith('fetchReportsOf')),
        hasLength(2),
      );
      await tester.tap(save);
      await tester.pump();
      slowRead.complete();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(stateChanged), findsNothing);
      expect(reviewScreen, findsOneWidget);
      slowSave.complete();
      await tester.pumpAndSettle();
      expectBackInList(tester, saved);
    });

    testWidgets('birden çok şikâyette karar, en eskisiyle gönderilir', (
      tester,
    ) async {
      moderation.reports = [report(), report(id: 'r2')];
      await open(tester);
      await choose(tester, 'Şikâyeti reddet');
      await tapAndSettle(tester, save);
      expect(resolved(), ['resolveReport r1|dismiss']);
    });

    testWidgets('kaydedilirken geri dönülünce liste kapanmaz', (tester) async {
      await open(tester);
      await choose(tester, 'Şikâyeti reddet');
      final slow = moderation.pending['resolveReport'] = Completer();
      await tester.tap(save);
      await tester.pump();
      await tester.tap(find.byTooltip('Geri').last);
      await tester.pump();
      slow.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ModerationScreen), findsOneWidget);
    });
  });

  group('kapanmış kayıtlar', () {
    testWidgets('[38] kaldırılan içerikte yalnız [Şikâyeti kapat] kalır', (
      tester,
    ) async {
      moderation.content = null;
      await open(tester);
      expect(texts(tester), [
        'İnceleme',
        'İlan şikâyeti',
        gone,
        ...['Neden', 'Akademik dürüstlüğe aykırı'],
        ...['Şikâyet eden', 'Can Demir · Bugün 12.10'],
        ...['Ayrıntı', 'Can Demir: Sınav sorusu satıyor.'],
        'Şikâyeti kapat',
      ]);
      await tapAndSettle(tester, close);
      expect(resolved(), ['resolveReport r1|close']);
      expectBackInList(tester, saved);
    });

    testWidgets('askıdaki kullanıcının kartı kalır, şikâyet kapatılır', (
      tester,
    ) async {
      moderation
        ..content = const ReportedUser(selin)
        ..account = const ReportedAccount(isSuspended: true, roles: {});
      await open(tester, targetType: ReportTarget.user);
      expect(find.text('Selin Koç'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(alreadySuspended)).dy,
        greaterThan(tester.getBottomLeft(find.text(selin.bio!)).dy),
      );
      expect(find.text('Can Demir · Bugün 12.10'), findsOneWidget);
      expect(find.text('Karar'), findsNothing);
      expect(save, findsNothing);
      await tapAndSettle(tester, close);
      expect(resolved(), ['resolveReport r1|close']);
    });

    testWidgets('askıdaki kişinin içeriği yine kaldırılabilir', (tester) async {
      moderation.account = const ReportedAccount(
        isSuspended: true,
        roles: {'student'},
      );
      await open(tester);
      expect(find.text(alreadySuspended), findsNothing);
      expect(find.text('İlanı kaldır'), findsOneWidget);
    });

    testWidgets('açık şikâyet kalmadıysa listeye dönülür', (tester) async {
      moderation.reports = [];
      await open(tester);
      expectBackInList(tester, stateChanged);
    });

    testWidgets('karar verilirken şikâyet kapandıysa listeye dönülür', (
      tester,
    ) async {
      await open(tester);
      moderation
        ..onResolve = (() => moderation.reports = [])
        ..failures['resolveReport'] = AppErrorCode.stateChanged;
      await choose(tester, 'Şikâyeti reddet');
      await tapAndSettle(tester, save);
      expectBackInList(tester, stateChanged);
    });

    testWidgets('karar verilirken içerik kalktıysa kalkmış hâli görünür', (
      tester,
    ) async {
      await open(tester);
      moderation
        ..onResolve = (() => moderation.content = null)
        ..failures['resolveReport'] = AppErrorCode.stateChanged;
      await choose(tester, 'İlanı kaldır');
      await tapAndSettle(tester, save);
      await tester.tap(button('İlanı kaldır'));
      await tester.pumpAndSettle();
      expect(find.text(stateChanged), findsOneWidget);
      expect(find.text(gone), findsOneWidget);
      expect(isEnabled(tester, close), isTrue);
    });

    testWidgets('yenilenince seçim, verilebiliyorsa kalır', (tester) async {
      await open(tester);
      await choose(tester, 'İlanı kaldır ve kullanıcıyı askıya al');
      await refresh(tester);
      expect(isEnabled(tester, save), isTrue);

      moderation.account = const ReportedAccount(
        isSuspended: false,
        roles: {'student', 'moderator'},
      );
      await refresh(tester);
      expect(isEnabled(tester, save), isFalse);
      expect(find.text(onlyAdmin), findsOneWidget);
    });

    testWidgets('onay sorusu açıkken gelen yanıt ekranı kapatmaz', (
      tester,
    ) async {
      await open(tester);
      await choose(tester, 'İlanı kaldır');
      final slow = moderation.pending['fetchReportsOf'] = Completer();
      moderation.reports = [];
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, 500),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(save);
      await tester.pump(const Duration(seconds: 1));
      slow.complete();
      await tester.pumpAndSettle();
      expect(find.text('İlan kaldırılsın mı?'), findsOneWidget);
      expect(reviewScreen, findsOneWidget);
    });
  });

  group('yükleme', () {
    testWidgets('okunamazsa hata görünür ve yeniden denenir', (tester) async {
      moderation.failures['fetchContent'] = AppErrorCode.network;
      await open(tester);
      expect(texts(tester), ['İnceleme', network, 'Tekrar dene']);
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('İlan şikâyeti'), findsOneWidget);
    });

    testWidgets('yenileme başarısızsa eski bilgiler kalır', (tester) async {
      await open(tester);
      moderation.failures['fetchReportsOf'] = AppErrorCode.network;
      await refresh(tester);
      expect(find.text(network), findsOneWidget);
      expect(find.text('İlan şikâyeti'), findsOneWidget);
    });

    testWidgets('ilandan dönünce yenilenir', (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Teklif · Onur Tekin'));
      moderation.content = null;
      await tester.tap(find.byTooltip('Geri').last);
      await tester.pumpAndSettle();
      expect(find.text(gone), findsOneWidget);
    });
  });
}
