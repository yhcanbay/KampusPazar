import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/screens/profile/edit_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/app_avatar.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_photo_service.dart';
import '../../support/fake_profile_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const unexpected = 'Bir şeyler ters gitti. Tekrar dene.';
const saved = 'Profilin güncellendi.';
const invalidPhoto = "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli.";
const oldPhoto = 'elif/eski.png';

Profile elifWith({String? avatarUrl, String? bio}) => Profile(
  id: elif.id,
  fullName: elif.fullName,
  university: elif.university,
  department: elif.department,
  classYear: elif.classYear,
  bio: bio,
  avatarUrl: avatarUrl,
  ratingAvg: elif.ratingAvg,
  ratingCount: elif.ratingCount,
  currentStreak: elif.currentStreak,
  lastPlayDate: elif.lastPlayDate,
  signupBonusGiven: true,
);

void main() {
  late FakeAuthService auth;
  late FakeProfileService profiles;
  late FakePhotoService photos;

  setUp(() {
    auth = FakeAuthService(hasSession: true);
    profiles = FakeProfileService(auth: auth);
    photos = FakePhotoService(
      onAccountSuspended: () => auth.onAccountSuspended?.call(),
    )..stored[oldPhoto] = pngBytes;
  });

  /// Profil sekmesinden düzenleme ekranını açar.
  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      auth,
      profiles: profiles,
      photos: photos,
      scale: scale,
    );
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, button('Profili düzenle'));
    photos.calls.clear();
  }

  Future<void> pick(WidgetTester tester, String path) async {
    photos.picks.add(pickedPhoto(path));
    await tapAndSettle(tester, richText('Fotoğraf seç'));
  }

  Future<void> save(WidgetTester tester) async {
    // Önceki denemenin mesajı düğmenin üstünü örter; kapanması beklenir.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, button('Kaydet'));
  }

  /// Fotoğraf işlemleri; okuma ve seçme sayılmaz.
  List<String> writes() => [
    for (final call in photos.calls)
      if (call.startsWith('upload') || call.startsWith('remove')) call,
  ];

  final initials = find.descendant(
    of: find.byType(EditProfileScreen),
    matching: find.text('EA'),
  );

  testWidgets('form kayıtlı bilgilerle açılır', (tester) async {
    auth.profile = elifWith(bio: 'Java anlatırım.');
    await open(tester);

    expect(textOf(tester, 'Ad soyad'), 'Elif Aydın');
    expect(find.text('Bilgisayar Mühendisliği'), findsOneWidget);
    expect(find.text('3. sınıf'), findsOneWidget);
    expect(textOf(tester, 'Hakkında'), 'Java anlatırım.');
    expect(find.text('15/300'), findsOneWidget);
    expect(find.text('JPG ya da PNG, en çok 2 MB'), findsOneWidget);
    expect(find.text(elifEmail), findsOneWidget);
    expect(find.text('Örnek Üniversitesi'), findsOneWidget);
    expect(find.text('E-posta ve üniversite değiştirilemez.'), findsOneWidget);
    expect(richText('Fotoğrafı kaldır'), findsNothing);
    expect(isEnabled(tester, button('Kaydet')), isTrue);
  });

  testWidgets('[FR-007 AC1] değişen bilgiler profilde görünür', (tester) async {
    await open(tester);
    await tester.enterText(field('Ad soyad'), ' Elif Yılmaz ');
    await select(tester, 'Bölüm', 'Matematik');
    await select(tester, 'Sınıf', 'Yüksek lisans / diğer');
    await tester.enterText(field('Hakkında'), 'Merhaba');
    await save(tester);

    expect(profiles.calls, ['updateProfile  Elif Yılmaz |d2|6|Merhaba|null']);
    expect(find.byType(EditProfileScreen), findsNothing);
    expect(find.text(saved), findsOneWidget);
    expect(find.text('Matematik, Yüksek lisans / diğer'), findsOneWidget);
    expect(find.text('Merhaba'), findsOneWidget);
    expect(writes(), isEmpty);
  });

  testWidgets('ad 2–60 karakter değilse gönderilmez', (tester) async {
    const error = 'Ad soyad 2–60 karakter olmalı.';
    await open(tester);
    for (final name in ['', '  ', ' E ', 'E' * 61]) {
      await tester.enterText(field('Ad soyad'), name);
      await save(tester);
      expect(find.text(error), findsOneWidget, reason: '"$name"');
    }
    expect(profiles.calls, isEmpty);

    await tester.enterText(field('Ad soyad'), 'E' * 60);
    await save(tester);
    expect(find.text(saved), findsOneWidget);
  });

  testWidgets('hakkında yazısı 300 karakteri geçemez', (tester) async {
    await open(tester);
    await tester.enterText(field('Hakkında'), 'a' * 300);
    await tester.enterText(field('Hakkında'), 'a' * 301);
    await tester.pump();
    expect(textOf(tester, 'Hakkında'), hasLength(300));
    expect(find.text('300/300'), findsOneWidget);
  });

  testWidgets('bölümler okunurken yükleniyor, okunamazsa hata görünür', (
    tester,
  ) async {
    await pumpApp(tester, auth, profiles: profiles, photos: photos);
    final reading = auth.pending['fetchDepartments'] = Completer<void>();
    auth.failures['fetchDepartments'] = AppErrorCode.network;
    final app = tester.state<NavigatorState>(find.byType(Navigator));
    expect(app.canPop(), isFalse);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(button('Profili düzenle'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(button('Kaydet'), findsNothing);

    reading.complete();
    await tester.pumpAndSettle();
    expect(find.text(network), findsOneWidget);
    expect(button('Kaydet'), findsNothing);

    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(button('Kaydet'), findsOneWidget);
  });

  testWidgets('kayıt hatasında form korunur; ikinci deneme kaydeder', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(field('Hakkında'), 'Merhaba');
    profiles.failures['updateProfile'] = AppErrorCode.network;
    await save(tester);
    expect(find.text(network), findsOneWidget);
    expect(textOf(tester, 'Hakkında'), 'Merhaba');

    await save(tester);
    expect(find.text(saved), findsOneWidget);
  });

  group('fotoğraf', () {
    testWidgets('seçilen fotoğraf önizlenir; Kaydet\'e basılmadan yüklenmez', (
      tester,
    ) async {
      await open(tester);
      expect(initials, findsOneWidget);
      await pick(tester, 'elif/yeni.png');

      expect(initials, findsNothing);
      expect(
        find.descendant(
          of: find.byType(EditProfileScreen),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(richText('Fotoğrafı kaldır'), findsOneWidget);
      expect(writes(), isEmpty);

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(writes(), isEmpty);
      expect(profiles.calls, isEmpty);
    });

    testWidgets('vazgeçince hiçbir şey değişmez', (tester) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      await tapAndSettle(tester, richText('Fotoğraf seç'));
      expect(initials, findsNothing);
      await save(tester);
      expect(profiles.calls, ['updateProfile Elif Aydın|d1|3||$oldPhoto']);
      expect(writes(), isEmpty);
    });

    testWidgets('[ARCH-010] sıra: yükle, kaydet, eskiyi sil', (tester) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      await pick(tester, 'elif/yeni.png');
      final saving = profiles.pending['updateProfile'] = Completer<void>();
      await tester.ensureVisible(button('Kaydet'));
      await tester.pump();
      await tester.tap(find.text('Kaydet'));
      await tester.pump();
      expect(writes(), ['upload elif/yeni.png']);
      expect(profiles.calls, ['updateProfile Elif Aydın|d1|3||elif/yeni.png']);

      // Kaydederken düğmeye yeniden basılamaz.
      await tester.tap(
        find.byType(CircularProgressIndicator),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(writes(), hasLength(1));

      saving.complete();
      await tester.pumpAndSettle();
      expect(writes(), ['upload elif/yeni.png', 'remove $oldPhoto']);
      expect(find.text(saved), findsOneWidget);
      expect(photos.calls, contains('load elif/yeni.png'));
    });

    testWidgets('yüklenemezse profil güncellenmez', (tester) async {
      await open(tester);
      await pick(tester, 'elif/yeni.png');
      photos.failures['upload'] = AppErrorCode.unexpected;
      await save(tester);

      expect(find.text(unexpected), findsOneWidget);
      expect(profiles.calls, isEmpty);
      // Hesap etkinse yükleme hatası oturumu kapatmaz.
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(initials, findsNothing);
    });

    testWidgets('[ARCH-010] kesin rette yeni dosya silinir', (tester) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      await pick(tester, 'elif/yeni.png');
      profiles.failures['updateProfile'] = AppErrorCode.invalidInput;
      await save(tester);

      expect(find.text(unexpected), findsOneWidget);
      expect(writes(), ['upload elif/yeni.png', 'remove elif/yeni.png']);
    });

    for (final code in [AppErrorCode.network, AppErrorCode.unexpected]) {
      testWidgets('[ARCH-010] sonuç belirsizse (${code.name}) yeni dosya '
          'silinmez ve yeniden denemede aynısı kullanılır', (tester) async {
        auth.profile = elifWith(avatarUrl: oldPhoto);
        await open(tester);
        await pick(tester, 'elif/yeni.png');
        profiles.failures['updateProfile'] = code;
        await save(tester);
        expect(writes(), ['upload elif/yeni.png']);

        // İlk kayıt sunucuda yapılmış olabilir; sonraki ret de silmez.
        profiles.failures['updateProfile'] = AppErrorCode.forbidden;
        await save(tester);
        expect(writes(), ['upload elif/yeni.png', 'upload elif/yeni.png']);

        await save(tester);
        expect(find.text(saved), findsOneWidget);
        expect(writes().last, 'remove $oldPhoto');
        expect(auth.profile.avatarUrl, 'elif/yeni.png');
      });
    }

    testWidgets('belirsiz kayıttan sonra değiştirilen fotoğraf da silinir', (
      tester,
    ) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      await pick(tester, 'elif/bir.png');
      profiles.failures['updateProfile'] = AppErrorCode.network;
      await save(tester);
      await pick(tester, 'elif/iki.png');
      await save(tester);

      expect(writes(), [
        'upload elif/bir.png',
        'upload elif/iki.png',
        'remove $oldPhoto elif/bir.png',
      ]);
    });

    testWidgets('kaldırınca baş harfler görünür; dosya Kaydet\'ten sonra '
        'silinir', (tester) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      expect(initials, findsNothing);
      await tapAndSettle(tester, richText('Fotoğrafı kaldır'));
      expect(initials, findsOneWidget);
      expect(richText('Fotoğrafı kaldır'), findsNothing);
      expect(writes(), isEmpty);

      await save(tester);
      expect(profiles.calls, ['updateProfile Elif Aydın|d1|3||null']);
      expect(writes(), ['remove $oldPhoto']);
      expect(find.text('EA'), findsOneWidget);
    });

    testWidgets('seçilip kaldırılan fotoğraf yüklenmez', (tester) async {
      auth.profile = elifWith(avatarUrl: oldPhoto);
      await open(tester);
      await pick(tester, 'elif/yeni.png');
      await tapAndSettle(tester, richText('Fotoğrafı kaldır'));
      expect(initials, findsOneWidget);

      await save(tester);
      expect(profiles.calls, ['updateProfile Elif Aydın|d1|3||null']);
      expect(writes(), ['remove $oldPhoto']);
    });

    testWidgets('uygun olmayan dosyada hata fotoğrafın altında yazar', (
      tester,
    ) async {
      await open(tester);
      photos.failures['pick'] = AppErrorCode.invalidInput;
      await tapAndSettle(tester, richText('Fotoğraf seç'));
      expect(richText(invalidPhoto), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester.getRect(richText(invalidPhoto)).top,
        greaterThan(tester.getRect(find.byType(AppAvatar).last).bottom),
      );

      await pick(tester, 'elif/yeni.png');
      expect(richText(invalidPhoto), findsNothing);
    });

    testWidgets('okunamayan dosyada beklenmeyen hata görünür', (tester) async {
      await open(tester);
      photos.failures['pick'] = AppErrorCode.unexpected;
      await tapAndSettle(tester, richText('Fotoğraf seç'));
      expect(find.text(unexpected), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('[SEC-101] yükleme reddinde askı anlaşılırsa giriş ekranı '
        'askı metniyle açılır', (tester) async {
      await open(tester);
      await pick(tester, 'elif/yeni.png');
      photos.failures['upload'] = AppErrorCode.accountSuspended;
      await save(tester);

      expect(find.byType(EditProfileScreen), findsNothing);
      expect(
        richText('Hesabın askıya alındı. Giriş yapamazsın.'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(photos.calls.last, 'clear');
    });
  });

  testWidgets('kaydederken geri dönülürse sonuç profilde görünür', (
    tester,
  ) async {
    await open(tester);
    await select(tester, 'Bölüm', 'Matematik');
    final saving = profiles.pending['updateProfile'] = Completer<void>();
    await tester.ensureVisible(button('Kaydet'));
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await tester.pump();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pump(const Duration(seconds: 1));

    saving.complete();
    await tester.pumpAndSettle();
    expect(find.text('Matematik, 3. sınıf'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ölçüler ve renkler', (tester) async {
    auth.profile = elifWith(avatarUrl: oldPhoto);
    await open(tester);

    final avatar = tester.getRect(find.byType(AppAvatar).last);
    expect((avatar.left, avatar.size), (16, const Size(72, 72)));
    final icon = tester.getRect(find.byIcon(Icons.photo_camera_outlined));
    expect(icon.left, avatar.right + 12);
    for (final link in ['Fotoğraf seç', 'Fotoğrafı kaldır']) {
      final area = tester.getRect(
        find
            .ancestor(
              of: richText(link),
              matching: find.byType(GestureDetector),
            )
            .first,
      );
      expect(area.height, greaterThanOrEqualTo(48), reason: link);
      expect(area.left, avatar.right + 12, reason: link);
    }
    expect(tester.getRect(field('Hakkında')).height, greaterThanOrEqualTo(96));
    final info = tester.widget<Text>(find.text(elifEmail)).style!;
    expect((info.fontSize, info.color), (15, AppColors.textSecondary));
    expect(tester.getRect(button('Kaydet')).width, 360 - 32);
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    auth.profile = elifWith(avatarUrl: oldPhoto, bio: 'Uzun yazı ' * 30);
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
