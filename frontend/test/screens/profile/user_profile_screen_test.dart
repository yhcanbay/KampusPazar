import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/models/review.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_block_service.dart';
import '../../support/fake_moderation_service.dart' hide review;
import '../../support/fake_profile_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';

void main() {
  late FakeProfileService profiles;
  late FakeModerationService moderation;
  late FakeBlockService blocks;

  setUp(() {
    profiles = FakeProfileService();
    moderation = FakeModerationService();
    blocks = FakeBlockService();
  });

  Review review(
    String id,
    int rating, {
    String? comment = 'İntegrali açık anlattı.',
    String reviewerId = 'elif',
    String reviewer = 'Elif Aydın',
    DateTime? createdAt,
  }) => Review(
    id: id,
    rating: rating,
    comment: comment,
    reviewerId: reviewerId,
    reviewerName: reviewer,
    createdAt: createdAt ?? DateTime(2026, 12, 20, 9),
  );

  Future<void> open(
    WidgetTester tester, {
    String userId = 'selin',
    double scale = 1,
  }) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      profiles: profiles,
      moderation: moderation,
      blocks: blocks,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => UserProfileScreen(
        services: services,
        state: state,
        userId: userId,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(UserProfileScreen),
        matching: find.byType(Text),
      ),
    ))
      ?text.data,
  ];

  const identity = [
    'Profil',
    'SK',
    'Selin Koç',
    'Matematik, 4. sınıf',
    'Örnek Üniversitesi',
  ];

  testWidgets('kimlik ve değerlendirmeler görünür; e-posta ve bakiye '
      'görünmez', (tester) async {
    profiles.reviews = [
      review('r1', 5),
      review(
        'r2',
        4,
        comment: null,
        reviewerId: 'can',
        reviewer: 'Can Demir',
        createdAt: DateTime(2026, 12, 9, 22, 15),
      ),
    ];
    await open(tester);

    expect(texts(tester), [
      ...identity,
      '4,8 (12)',
      'Analiz ve lineer cebir anlatmayı seviyorum.',
      'Değerlendirmeler (12)',
      ...['İntegrali açık anlattı.', 'Elif Aydın · Bugün'],
      'Can Demir · 9 Ara',
    ]);
    expect(find.textContaining('@'), findsNothing);
    expect(find.textContaining('kredi'), findsNothing);
  });

  group('şikâyet', () {
    final menus = find.byTooltip('Diğer seçenekler');

    Future<void> report(WidgetTester tester, Finder menu) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Spam ya da reklam'));
      await tapAndSettle(tester, button('Gönder'));
    }

    testWidgets('kullanıcı ve başkasının değerlendirmesi şikâyet edilir', (
      tester,
    ) async {
      profiles.reviews = [
        review('r1', 5),
        review('r2', 4, reviewerId: 'can', reviewer: 'Can Demir'),
      ];
      await open(tester);
      // Üst çubukta ve Can'ın satırında; kendi değerlendirmesinde menü yok.
      expect(menus, findsNWidgets(2));
      expect(
        tester.getCenter(menus.last).dy,
        greaterThan(tester.getRect(find.text('Elif Aydın · Bugün')).bottom),
      );

      await report(tester, menus.first);
      expect(moderation.calls, ['createReport user|selin|spam|']);
      moderation.calls.clear();

      await report(tester, menus.last);
      expect(moderation.calls, ['createReport review|r2|spam|']);
    });

    testWidgets('kendi profilinde menü yok, değerlendirmelerde var', (
      tester,
    ) async {
      profiles.reviews = [
        review('r1', 5, reviewerId: 'can', reviewer: 'Can Demir'),
      ];
      await open(tester, userId: 'elif');
      expect(menus, findsOneWidget);
      await report(tester, menus);
      expect(moderation.calls, ['createReport review|r1|spam|']);
    });
  });

  group('engelleme', () {
    const question = 'Bu kişi engellensin mi?';
    final menu = find.byTooltip('Diğer seçenekler');

    Future<void> choose(WidgetTester tester, String option) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }

    /// Menüdeki seçenekler, yukarıdan aşağıya.
    Future<List<String?>> options(WidgetTester tester) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      final labels = [
        for (final item in tester.widgetList<PopupMenuItem<VoidCallback>>(
          find.byType(PopupMenuItem<VoidCallback>),
        ))
          (item.child! as Text).data,
      ];
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      return labels;
    }

    testWidgets('onaydan sonra engeller; [Geri dön] engellemez', (
      tester,
    ) async {
      await open(tester);
      expect(await options(tester), ['Şikâyet et', 'Engelle']);

      await choose(tester, 'Engelle');
      expect(find.text(question), findsOneWidget);
      expect(
        find.text(
          'Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren '
          'işleriniz devam eder.',
        ),
        findsOneWidget,
      );
      await tester.tap(button('Geri dön'));
      await tester.pumpAndSettle();
      expect(blocks.calls, ['isBlockedByMe selin']);

      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(blocks.calls.last, 'block selin');
      expect(find.text(question), findsNothing);
      expect(find.text('Kişi engellendi.'), findsOneWidget);
      expect(await options(tester), ['Şikâyet et', 'Engeli kaldır']);
    });

    testWidgets('engeli kaldırmak onay sormaz', (tester) async {
      blocks.blocked = [blockedUser(id: 'selin')];
      await open(tester);
      await choose(tester, 'Engeli kaldır');
      expect(blocks.calls.last, 'unblock selin');
      expect(find.text('Engel kaldırıldı.'), findsOneWidget);
      expect(await options(tester), ['Şikâyet et', 'Engelle']);
    });

    testWidgets('işlem başarısızsa hata görünür, seçenek değişmez', (
      tester,
    ) async {
      blocks.failures['block'] = AppErrorCode.network;
      await open(tester);
      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.text('Kişi engellendi.'), findsNothing);
      expect(await options(tester), ['Şikâyet et', 'Engelle']);
    });

    testWidgets('engel okunamazsa yeniden denenir', (tester) async {
      blocks
        ..blocked = [blockedUser(id: 'selin')]
        ..failures['isBlockedByMe'] = AppErrorCode.network;
      await open(tester);
      expect(await options(tester), ['Şikâyet et']);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(await options(tester), ['Şikâyet et', 'Engeli kaldır']);
    });

    testWidgets('kendi profilinde engel okunmaz', (tester) async {
      await open(tester, userId: 'elif');
      expect(menu, findsNothing);
      expect(blocks.calls, isEmpty);
    });
  });

  testWidgets('yıldızlar: dolular mavi, boşlar gri; ekran okuyucu sayıyı '
      'söyler', (tester) async {
    final semantics = tester.ensureSemantics();
    profiles.reviews = [review('r1', 4)];
    await open(tester);

    Iterable<Icon> icons(IconData icon) =>
        tester.widgetList<Icon>(find.byIcon(icon));
    // İlk dolu yıldız puan satırındadır.
    expect(icons(Icons.star).skip(1).map((star) => (star.size, star.color)), [
      for (var i = 0; i < 4; i++) (16.0, AppColors.primary),
    ]);
    expect(icons(Icons.star_border).map((star) => (star.size, star.color)), [
      (16.0, AppColors.textSecondary),
    ]);
    // Satır ekran okuyucuya tek parça okunur.
    expect(
      find.bySemanticsLabel(RegExp('^5 üzerinden 4 yıldız\n')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('değerlendirme yoksa başlık yerine boş durum görünür', (
    tester,
  ) async {
    profiles.profiles['selin'] = const Profile(
      id: 'selin',
      fullName: 'Selin Koç',
      university: university,
      department: Department(id: 'd2', name: 'Matematik'),
      classYear: 4,
      bio: null,
      avatarUrl: null,
      ratingAvg: 0,
      ratingCount: 0,
      currentStreak: 0,
      lastPlayDate: null,
      signupBonusGiven: true,
    );
    await open(tester);

    expect(texts(tester), [
      ...identity,
      'Henüz değerlendirme yok',
      'Henüz değerlendirme yok.',
    ]);
    final icon = tester.widget<Icon>(find.byIcon(Icons.star_border));
    expect((icon.size, icon.color), (48, AppColors.textSecondary));
  });

  testWidgets('kimlik okunamazsa yalnız hata görünür; yeniden denenir', (
    tester,
  ) async {
    profiles
      ..reviews = [review('r1', 5)]
      ..failures['fetchProfile'] = AppErrorCode.network;
    await open(tester);
    expect(texts(tester), ['Profil', network, 'Tekrar dene']);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Selin Koç'), findsOneWidget);
    expect(find.text('Elif Aydın · Bugün'), findsOneWidget);
  });

  testWidgets('değerlendirmeler okunamazsa kimliğin altında hata görünür', (
    tester,
  ) async {
    profiles.failures['fetchReviews'] = AppErrorCode.unexpected;
    await open(tester);
    expect(find.text('Selin Koç'), findsOneWidget);
    expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('[FR-046] 45 değerlendirme 20, 20 ve 5 satır olarak yüklenir', (
    tester,
  ) async {
    profiles.reviews = [
      for (var i = 0; i < 45; i++) review('$i', 5, comment: 'Yorum $i'),
    ];
    await open(tester);

    List<String> pages() => [
      for (final call in profiles.calls)
        if (call.startsWith('fetchReviews')) call,
    ];
    expect(pages(), ['fetchReviews selin|0']);
    for (var i = 0; i < 4; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -3000),
        8000,
      );
      await tester.pumpAndSettle();
    }
    expect(pages(), [
      for (final offset in [0, 20, 40]) 'fetchReviews selin|$offset',
    ]);
    expect(find.text('Yorum 44'), findsOneWidget);
    expect(
      profiles.calls.where((call) => call == 'fetchProfile selin').length,
      1,
    );
  });

  testWidgets('aşağı çekince profil ve değerlendirmeler yenilenir', (
    tester,
  ) async {
    await open(tester);
    profiles.reviews = [review('r1', 5)];
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Elif Aydın · Bugün'), findsOneWidget);
    expect(
      profiles.calls.where((call) => call == 'fetchProfile selin').length,
      2,
    );
  });

  testWidgets('ölçüler', (tester) async {
    profiles.reviews = [review('r1', 5), review('r2', 5, reviewer: 'Can')];
    await open(tester);

    final title = tester.getRect(find.text('Değerlendirmeler (12)'));
    expect(title.left, 16);
    // İlk yıldız puan satırındadır.
    final stars = tester.getRect(find.byIcon(Icons.star).at(1));
    // Başlığın altında 6, çizginin altında 10 birim boşluk vardır.
    expect(stars.top, closeTo(title.bottom + 6 + 10, 0.01));
    final comment = tester.getRect(find.text('İntegrali açık anlattı.').first);
    expect(comment.top, stars.bottom + 2);
    final signature = tester.getRect(find.text('Elif Aydın · Bugün'));
    expect(signature.top, comment.bottom + 2);
  });

  testWidgets('%130 yazı boyutunda ve uzun yorumda metin kesilmez', (
    tester,
  ) async {
    profiles.reviews = [
      review('r1', 1, comment: 'Uzun yorum ' * 45, reviewer: 'Ad Soyad ' * 6),
    ];
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
