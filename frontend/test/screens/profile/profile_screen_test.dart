import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/screens/admin/stats_screen.dart';
import 'package:kampusmentor/screens/admin/users_screen.dart';
import 'package:kampusmentor/screens/economy/economy_settings_screen.dart';
import 'package:kampusmentor/screens/economy/ledger_screen.dart';
import 'package:kampusmentor/screens/listings/favorites_screen.dart';
import 'package:kampusmentor/screens/listings/my_listings_screen.dart';
import 'package:kampusmentor/screens/moderation/blocked_users_screen.dart';
import 'package:kampusmentor/screens/moderation/moderation_screen.dart';
import 'package:kampusmentor/screens/profile/edit_profile_screen.dart';
import 'package:kampusmentor/screens/profile/profile_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/user_avatar.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/fake_photo_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const bio =
    'Java ve veri yapılarında yardımcı olabilirim. Matematikte yardıma açığım.';

/// Çizimdeki Elif: 4,7 puan, 9 değerlendirme.
Profile elifWith({
  String? bio = bio,
  String? avatarUrl,
  double ratingAvg = 4.7,
  int ratingCount = 9,
  int classYear = 3,
}) => Profile(
  id: elif.id,
  fullName: elif.fullName,
  university: elif.university,
  department: elif.department,
  classYear: classYear,
  bio: bio,
  avatarUrl: avatarUrl,
  ratingAvg: ratingAvg,
  ratingCount: ratingCount,
  currentStreak: 0,
  lastPlayDate: null,
  signupBonusGiven: true,
);

void main() {
  late FakeAuthService auth;
  late FakeWalletService wallet;
  late FakePhotoService photos;
  late FakeModerationService moderation;
  late AppState state;

  setUp(() {
    auth = FakeAuthService(hasSession: true)..profile = elifWith();
    wallet = FakeWalletService();
    photos = FakePhotoService();
    moderation = FakeModerationService();
  });

  Future<void> openTab(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(
      tester,
      auth,
      wallet: wallet,
      photos: photos,
      moderation: moderation,
      scale: scale,
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Ekrandaki metinler, yukarıdan aşağıya ve soldan sağa.
  List<String> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(ProfileScreen),
        matching: find.byType(Text),
      ),
    ))
      ?text.data,
  ];

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  const identity = [
    'Profil',
    'EA',
    'Elif Aydın',
    'Bilgisayar Mühendisliği, 3. sınıf',
    'Örnek Üniversitesi',
  ];

  testWidgets('öğrenci: kimlik, puan, hakkında yazısı ve menü görünür', (
    tester,
  ) async {
    await openTab(tester);
    expect(texts(tester), [
      ...identity,
      '4,7 (9)',
      bio,
      'Profili düzenle',
      ...['Kredi hareketleri', '240 kredi'],
      'İlanlarım',
      'Favoriler',
      ...['Değerlendirmelerim', '9'],
      'Engellenenler',
      'Çıkış yap',
    ]);
    expect(find.byTooltip('Geri'), findsNothing);
  });

  testWidgets('"Yönetim" bölümünü yalnız admin görür', (tester) async {
    auth.roles = ['student', 'moderator'];
    await openTab(tester);
    expect(find.text('Yönetim'), findsNothing);
    expect(find.text('Ekonomi ayarları'), findsNothing);
    expect(find.text('İstatistikler'), findsNothing);

    auth.roles = ['student', 'admin'];
    await state.openSession();
    await tester.pumpAndSettle();
    await openTab(tester);
    expect(texts(tester).sublist(8), [
      ...['Kredi hareketleri', '240 kredi'],
      'İlanlarım',
      'Favoriler',
      ...['Değerlendirmelerim', '9'],
      'Engellenenler',
      ...['Moderasyon', 'Şikâyetler ve itirazlar', 'Kullanıcılar'],
      ...['Yönetim', 'Ekonomi ayarları', 'İstatistikler'],
      'Çıkış yap',
    ]);
  });

  group('"Moderasyon" bölümü', () {
    testWidgets('öğrenci görmez, sayılar da istenmez', (tester) async {
      await openTab(tester);
      expect(find.text('Moderasyon'), findsNothing);
      expect(find.text('Şikâyetler ve itirazlar'), findsNothing);
      expect(find.text('Kullanıcılar'), findsNothing);
      expect(moderation.calls, isEmpty);
    });

    testWidgets('moderatör "Kullanıcılar" ekranını açar', (tester) async {
      auth.roles = ['student', 'moderator'];
      await openTab(tester);
      await tapAndSettle(tester, find.text('Kullanıcılar'));
      expect(find.byType(UsersScreen), findsOneWidget);
    });

    testWidgets('moderatör iki sekmenin toplamını görür; dönünce yenilenir', (
      tester,
    ) async {
      auth.roles = ['student', 'moderator'];
      moderation
        ..openReports = [
          for (final id in ['a', 'b', 'c']) reportGroup(targetId: id),
        ]
        ..disputes = [dispute()];
      await openTab(tester);
      expect(find.text('4 açık'), findsOneWidget);

      await tapAndSettle(tester, find.text('Şikâyetler ve itirazlar'));
      expect(find.byType(ModerationScreen), findsOneWidget);
      moderation
        ..openReports = []
        ..disputes = [];
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('Şikâyetler ve itirazlar'), findsOneWidget);
      expect(find.textContaining('açık'), findsNothing);
    });

    testWidgets('sayı okunamazsa eskisi kalır ve mesaj görünür', (
      tester,
    ) async {
      auth.roles = ['student', 'admin'];
      moderation.disputes = [dispute()];
      await openTab(tester);
      moderation.failures['fetchDisputes'] = AppErrorCode.network;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 açık'), findsOneWidget);
      expect(find.text(network), findsOneWidget);
    });
  });

  testWidgets('değerlendirme ve hakkında yazısı yoksa', (tester) async {
    auth.profile = elifWith(bio: null, ratingAvg: 0, ratingCount: 0);
    await openTab(tester);
    expect(texts(tester), [
      ...identity,
      'Henüz değerlendirme yok',
      'Profili düzenle',
      ...['Kredi hareketleri', '240 kredi'],
      'İlanlarım',
      'Favoriler',
      'Değerlendirmelerim',
      'Engellenenler',
      'Çıkış yap',
    ]);
    expect(find.byIcon(Icons.star), findsNothing);
    expect(
      styleOf(tester, 'Henüz değerlendirme yok').color,
      AppColors.textSecondary,
    );
  });

  testWidgets('altıncı sınıf değeri adıyla yazar', (tester) async {
    auth.profile = elifWith(classYear: 6);
    await openTab(tester);
    expect(
      find.text('Bilgisayar Mühendisliği, Yüksek lisans / diğer'),
      findsOneWidget,
    );
  });

  testWidgets('bakiye hiç okunamadıysa kredi yazmaz', (tester) async {
    wallet.outages['fetchBalance'] = AppErrorCode.network;
    state = await pumpApp(tester, auth, wallet: wallet);
    expect(state.balance, isNull);
    await openScreen(
      tester,
      (services, state) => ProfileScreen(services: services, state: state),
    );

    expect(find.text('Kredi hareketleri'), findsOneWidget);
    expect(find.textContaining(' kredi'), findsNothing);
    expect(find.text(network), findsOneWidget);
  });

  testWidgets('yenileme başarısızsa eski bilgiler kalır ve mesaj görünür', (
    tester,
  ) async {
    await openTab(tester);
    auth.failures['fetchProfile'] = AppErrorCode.network;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text(network), findsOneWidget);
    expect(find.text('Elif Aydın'), findsOneWidget);
    expect(find.text('240 kredi'), findsOneWidget);
  });

  group('satırların açtığı ekranlar', () {
    for (final (label, screen) in [
      ('Profili düzenle', EditProfileScreen),
      ('Kredi hareketleri', LedgerScreen),
      ('İlanlarım', MyListingsScreen),
      ('Favoriler', FavoritesScreen),
      ('Değerlendirmelerim', UserProfileScreen),
      ('Engellenenler', BlockedUsersScreen),
      ('Ekonomi ayarları', EconomySettingsScreen),
      ('İstatistikler', StatsScreen),
    ]) {
      testWidgets('$label; geri dönünce profil ve bakiye yenilenir', (
        tester,
      ) async {
        auth.roles = ['student', 'admin'];
        await openTab(tester);
        await tapAndSettle(tester, find.text(label));
        expect(find.byType(screen), findsOneWidget);

        auth.profile = elifWith(ratingCount: 10);
        wallet.balance = 190;
        await tester.tap(find.byTooltip('Geri'));
        await tester.pumpAndSettle();

        expect(find.byType(screen), findsNothing);
        expect(find.text('4,7 (10)'), findsOneWidget);
        expect(find.text('190 kredi'), findsOneWidget);
      });
    }

    testWidgets('Değerlendirmelerim kullanıcının kendi kimliğiyle açılır', (
      tester,
    ) async {
      await openTab(tester);
      await tapAndSettle(tester, find.text('Değerlendirmelerim'));
      final screen = tester.widget<UserProfileScreen>(
        find.byType(UserProfileScreen),
      );
      expect(screen.userId, 'elif');
    });
  });

  testWidgets('[FR-004] Çıkış yap onay sormadan giriş ekranını açar', (
    tester,
  ) async {
    await openTab(tester);
    await tapAndSettle(tester, find.text('Çıkış yap'));

    expect(auth.calls.last, 'signOut');
    expect(button('Giriş yap'), findsOneWidget);
    expect(find.byType(ProfileScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fotoğraf varsa baş harflerin yerinde görünür', (tester) async {
    auth.profile = elifWith(avatarUrl: 'elif/a.png');
    photos.stored['elif/a.png'] = pngBytes;
    await openTab(tester);
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('EA'), findsNothing);
  });

  testWidgets('fotoğraf indirilemezse baş harfler görünür', (tester) async {
    auth.profile = elifWith(avatarUrl: 'elif/a.png');
    await openTab(tester);
    expect(photos.calls, contains('load elif/a.png'));
    expect(find.text('EA'), findsOneWidget);
    expect(find.text('Elif Aydın'), findsOneWidget);
  });

  testWidgets('ölçüler, yazı biçimleri ve renkler', (tester) async {
    auth.roles = ['student', 'admin'];
    await openTab(tester);

    final avatar = tester.getRect(find.byType(UserAvatar));
    expect(avatar, const Rect.fromLTWH(16, 56 + 16, 72, 72));
    final name = tester.getRect(find.text('Elif Aydın'));
    expect(name.left, avatar.right + 12);
    expect(name.top, avatar.top);
    // Kimlik bölümünün yüksekliği yazıların toplamıdır.
    final rating = tester.getRect(find.text('4,7 (9)'));
    expect(tester.getRect(find.text(bio)).top, closeTo(rating.bottom + 16, 1));

    final edit = tester.getRect(button('Profili düzenle'));
    expect(edit.top, closeTo(tester.getRect(find.text(bio)).bottom + 16, 1));
    expect(edit.width, 360 - 32);

    Rect row(String label) => tester.getRect(
      find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
    );
    expect(row('Kredi hareketleri').top, edit.bottom + 16);
    expect(row('Kredi hareketleri').height, greaterThanOrEqualTo(50));
    expect(row('İlanlarım').top, row('Kredi hareketleri').bottom);
    expect(row('Favoriler').top, row('İlanlarım').bottom);
    expect(row('Değerlendirmelerim').top, row('Favoriler').bottom);
    expect(row('Engellenenler').top, row('Değerlendirmelerim').bottom);
    expect(find.byIcon(Icons.block), findsOneWidget);
    expect(find.byIcon(Icons.list_alt), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    final icon = tester.getRect(find.byIcon(Icons.receipt_long_outlined));
    expect(
      tester.getRect(find.text('Kredi hareketleri')).left,
      icon.right + 12,
    );
    for (final (title, before, first) in [
      ('Moderasyon', 'Engellenenler', 'Şikâyetler ve itirazlar'),
      ('Yönetim', 'Kullanıcılar', 'Ekonomi ayarları'),
    ]) {
      final section = tester.getRect(find.text(title));
      expect(section.top, closeTo(row(before).bottom + 16, 0.01));
      expect(row(first).top, closeTo(section.bottom + 6, 0.01));
    }
    expect(row('Kullanıcılar').top, row('Şikâyetler ve itirazlar').bottom);
    expect(find.byIcon(Icons.flag_outlined), findsOneWidget);
    expect(find.byIcon(Icons.group_outlined), findsOneWidget);
    expect(row('İstatistikler').top, row('Ekonomi ayarları').bottom);
    expect(find.byIcon(Icons.bar_chart), findsOneWidget);
    expect(row('Çıkış yap').top, row('İstatistikler').bottom + 16);

    for (final (text, size, weight, color) in [
      ('Elif Aydın', 22, FontWeight.w700, AppColors.primary),
      (identity[3], 15, FontWeight.w400, AppColors.textSecondary),
      (identity[4], 15, FontWeight.w400, AppColors.textSecondary),
      ('4,7 (9)', 15, FontWeight.w400, AppColors.text),
      (bio, 16, FontWeight.w400, AppColors.text),
      ('Kredi hareketleri', 16, FontWeight.w400, AppColors.text),
      ('240 kredi', 15, FontWeight.w400, AppColors.textSecondary),
      ('Yönetim', 16, FontWeight.w700, AppColors.text),
    ]) {
      final style = styleOf(tester, text);
      expect(
        (style.fontSize, style.fontWeight, style.color),
        (size, weight, color),
        reason: text,
      );
    }
    final star = tester.widget<Icon>(find.byIcon(Icons.star));
    expect((star.size, star.color), (16, AppColors.text));
    expect(icon.size, const Size(24, 24));
    // Çıkış yap ekran açmaz; sağında ok yoktur.
    expect(find.byIcon(Icons.chevron_right), findsNWidgets(9));
  });

  testWidgets('%130 yazı boyutunda en uzun değerlerde metin kesilmez', (
    tester,
  ) async {
    auth
      ..roles = ['student', 'admin']
      ..profile = elifWith(bio: 'Uzun bir hakkında yazısı. ' * 11);
    wallet.balance = 2147483647;
    moderation.disputes = [for (var i = 0; i < 120; i++) dispute(id: '$i')];
    await openTab(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
