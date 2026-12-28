import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/auth/login_screen.dart';
import 'package:kampusmentor/screens/auth/register_screen.dart';
import 'package:kampusmentor/screens/auth/verify_email_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';

import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

const empty = 'Bu alanı doldur.';
const passwordRule =
    'Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam içermeli.';

void main() {
  late FakeAuthService auth;

  setUp(() => auth = FakeAuthService());

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(tester, auth, scale: scale);
    await tapAndSettle(tester, richText('Hesabın yok mu? Kayıt ol'));
  }

  Future<void> fill(
    WidgetTester tester, {
    String fullName = 'Elif Aydın',
    String email = elifEmail,
    String password = 'abc12345',
  }) async {
    await tester.enterText(field('Ad soyad'), fullName);
    await select(tester, 'Üniversite', 'Örnek Üniversitesi');
    await tester.enterText(field('Okul e-postası'), email);
    await select(tester, 'Bölüm', 'Bilgisayar Mühendisliği');
    await select(tester, 'Sınıf', '3. sınıf');
    await tester.enterText(field('Şifre'), password);
  }

  Future<void> submit(WidgetTester tester) =>
      tapAndSettle(tester, button('Kayıt ol'));

  Iterable<String> signUps() =>
      auth.calls.where((call) => call.startsWith('signUp'));

  testWidgets('alanlar sırayla görünür; aralar 14 ve 16 birimdir', (
    tester,
  ) async {
    await open(tester);

    final labels = [
      'Ad soyad',
      'Üniversite',
      'Okul e-postası',
      'Bölüm',
      'Sınıf',
      'Şifre',
    ].map((label) => tester.getRect(find.text(label))).toList();
    final tops = [for (final label in labels) label.top];
    expect(tops, [...tops]..sort());
    expect(
      labels[1].top - tester.getRect(field('Ad soyad')).bottom,
      closeTo(14, 0.01),
    );
    final helper = tester.getRect(
      find.text('En az 8 karakter; en az bir harf ve bir rakam.'),
    );
    final button_ = tester.getRect(button('Kayıt ol'));
    final link = tester.getRect(richText('Zaten hesabın var mı? Giriş yap'));
    expect(button_.top - helper.bottom, closeTo(14, 0.01));
    expect((button_.left, button_.right), (16, 344));
    expect(link.top - button_.bottom, closeTo(16, 0.01));
    expect(link.center.dx, closeTo(180, 1));
  });

  testWidgets(
    '[FR-001 AC1] geçerli form gönderilir ve doğrulama ekranı açılır',
    (tester) async {
      await open(tester);
      await fill(
        tester,
        fullName: ' Elif Aydın ',
        email: ' ELIF.AYDIN@OGR.ornekuni.edu.tr ',
      );

      await submit(tester);

      expect(signUps(), ['signUp $elifEmail|abc12345| Elif Aydın |u1|d1|3']);
      expect(find.byType(VerifyEmailScreen), findsOneWidget);
      expect(
        find.textContaining(elifEmail, findRichText: true),
        findsOneWidget,
      );
    },
  );

  testWidgets('boş formda her alanın altında hata yazar', (tester) async {
    await open(tester);

    await submit(tester);

    expect(find.text(empty), findsNWidgets(6));
    expect(signUps(), isEmpty);
  });

  testWidgets('ad soyad kırpılınca 2–60 karakter olmalı', (tester) async {
    await open(tester);
    await fill(tester, fullName: ' A ');
    await submit(tester);
    expect(find.text('Ad soyad 2–60 karakter olmalı.'), findsOneWidget);

    await tester.enterText(field('Ad soyad'), 'a' * 61);
    await submit(tester);
    expect(find.text('Ad soyad 2–60 karakter olmalı.'), findsOneWidget);
    expect(signUps(), isEmpty);

    await tester.enterText(field('Ad soyad'), 'İ' * 60);
    await submit(tester);
    expect(signUps(), hasLength(1));
  });

  testWidgets('[FR-001 AC2] e-posta üniversitenin alan adıyla bitmeli', (
    tester,
  ) async {
    await open(tester);
    await fill(tester);
    const error = 'E-postan @ogr.ornekuni.edu.tr ile bitmeli.';

    for (final email in [
      'elif@gmail.com',
      'elif@ogr.kuzey.edu.tr',
      'elif@sahte-ogr.ornekuni.edu.tr',
      '@ogr.ornekuni.edu.tr',
      'elif',
    ]) {
      await tester.enterText(field('Okul e-postası'), email);
      await submit(tester);
      expect(find.text(error), findsOneWidget, reason: email);
    }
    expect(signUps(), isEmpty);
  });

  testWidgets('[FR-001 AC3] yalnız kayda açık üniversiteler seçilebilir', (
    tester,
  ) async {
    auth.universities = [university];
    await open(tester);

    await tapAndSettle(tester, find.text('Seç').first);

    expect(find.text('Örnek Üniversitesi'), findsOneWidget);
    expect(find.text('Kuzey Üniversitesi'), findsNothing);
  });

  testWidgets('[FR-001 AC4] şifre kuralı', (tester) async {
    await open(tester);
    await fill(tester);

    for (final password in ['abc1234', 'abcdefgh', '12345678', 'ışğçöü12']) {
      await tester.enterText(field('Şifre'), password);
      await submit(tester);
      expect(find.text(passwordRule), findsOneWidget, reason: password);
    }
    expect(signUps(), isEmpty);

    await tester.enterText(field('Şifre'), 'abc12345');
    await submit(tester);
    expect(signUps(), hasLength(1));
  });

  testWidgets(
    'üniversite seçilmeden bölüm kapalıdır; değişince seçim silinir',
    (tester) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Bölüm'));
      expect(find.text('Matematik'), findsNothing);

      await select(tester, 'Üniversite', 'Örnek Üniversitesi');
      await select(tester, 'Bölüm', 'Matematik');
      expect(find.text('Matematik'), findsOneWidget);

      await select(tester, 'Üniversite', 'Kuzey Üniversitesi');
      expect(find.text('Matematik'), findsNothing);
      await select(tester, 'Bölüm', 'Fizik');
      expect(find.text('Fizik'), findsOneWidget);
    },
  );

  testWidgets('bölümler okunamazsa mesaj çıkar; yeniden seçince denenir', (
    tester,
  ) async {
    await open(tester);
    auth.failures['fetchDepartments'] = AppErrorCode.network;

    await select(tester, 'Üniversite', 'Örnek Üniversitesi');
    expect(
      find.text('İnternet bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );

    await select(tester, 'Üniversite', 'Örnek Üniversitesi');
    await select(tester, 'Bölüm', 'Matematik');
    expect(find.text('Matematik'), findsOneWidget);
  });

  testWidgets('geç gelen bölüm listesi yeni üniversiteninkini ezmez', (
    tester,
  ) async {
    await open(tester);
    final slow = auth.pending['fetchDepartments'] = Completer();
    await select(tester, 'Üniversite', 'Örnek Üniversitesi');
    auth.pending.clear();
    await select(tester, 'Üniversite', 'Kuzey Üniversitesi');

    slow.complete();
    await tester.pumpAndSettle();

    await select(tester, 'Bölüm', 'Fizik');
    expect(find.text('Fizik'), findsOneWidget);
  });

  testWidgets('sınıf seçenekleri', (tester) async {
    await open(tester);

    await tapAndSettle(tester, find.text('Seç').last);

    for (final label in [
      '1. sınıf',
      '2. sınıf',
      '3. sınıf',
      '4. sınıf',
      '5. sınıf',
      'Yüksek lisans / diğer',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('[FR-001 AC5] var olan hesapta hata yazar; "Giriş yap" giriş '
      'ekranını açar', (tester) async {
    await open(tester);
    await fill(tester);
    auth.failures['signUp'] = AppErrorCode.emailTaken;

    await submit(tester);
    final error = richText('Bu e-postayla bir hesap var. Giriş yap.');
    expect(error, findsOneWidget);
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(textOf(tester, 'Şifre'), 'abc12345');

    await tapAndSettle(tester, error);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('[FR-003 AC5] sık istekte bekleme metni çıkar, form korunur', (
    tester,
  ) async {
    await open(tester);
    await fill(tester);
    auth.failures['signUp'] = AppErrorCode.tooManyRequests;

    await submit(tester);

    expect(
      find.text('Çok sık denedin. Biraz bekleyip tekrar dene.'),
      findsOneWidget,
    );
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(textOf(tester, 'Ad soyad'), 'Elif Aydın');
    expect(textOf(tester, 'Okul e-postası'), elifEmail);
    expect(textOf(tester, 'Şifre'), 'abc12345');
    expect(find.text('Bilgisayar Mühendisliği'), findsOneWidget);
    expect(find.text('3. sınıf'), findsOneWidget);
  });

  testWidgets('gönderme sürerken alanlar kapalıdır', (tester) async {
    await open(tester);
    await fill(tester);
    final waiting = auth.pending['signUp'] = Completer();

    await tester.ensureVisible(button('Kayıt ol'));
    await tester.pump();
    await tester.tap(button('Kayıt ol'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    for (final label in ['Ad soyad', 'Okul e-postası', 'Şifre']) {
      expect(tester.widget<TextField>(field(label)).enabled, isFalse);
    }
    waiting.complete();
    await tester.pumpAndSettle();
    expect(signUps(), hasLength(1));
  });

  testWidgets('üniversiteler okunamazsa hata görünür, yeniden denenir', (
    tester,
  ) async {
    auth.failures['fetchUniversities'] = AppErrorCode.network;
    await open(tester);
    expect(field('Ad soyad'), findsNothing);

    await tapAndSettle(tester, button('Tekrar dene'));

    expect(field('Ad soyad'), findsOneWidget);
  });

  testWidgets('"Zaten hesabın var mı?" giriş ekranına döner', (tester) async {
    await open(tester);

    await tapAndSettle(tester, richText('Zaten hesabın var mı? Giriş yap'));

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('%130 yazı ölçeğinde metinler kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    await submit(tester);
    expectNoClippedText(tester);
  });
}
