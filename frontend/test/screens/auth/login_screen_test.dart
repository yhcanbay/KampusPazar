import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/auth/forgot_password_screen.dart';
import 'package:kampusmentor/screens/auth/login_screen.dart';
import 'package:kampusmentor/screens/auth/register_screen.dart';
import 'package:kampusmentor/screens/auth/verify_email_screen.dart';
import 'package:kampusmentor/screens/home/home_shell.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

const suspended = 'Hesabın askıya alındı. Giriş yapamazsın.';
const lost = 'Oturumun kapandı. Yeniden giriş yap.';

void main() {
  late FakeAuthService auth;

  setUp(() => auth = FakeAuthService());

  Future<void> logIn(
    WidgetTester tester, {
    String password = 'abc12345',
  }) async {
    await tester.enterText(
      field('Okul e-postası'),
      ' Elif.Aydin@ogr.ornekuni.edu.tr ',
    );
    await tester.enterText(field('Şifre'), password);
    await tapAndSettle(tester, button('Giriş yap'));
  }

  testWidgets('alanlar ve bağlantılar sırayla görünür, üst çubuk yoktur', (
    tester,
  ) async {
    await pumpApp(tester, auth);

    final texts = [
      find.text('KampüsMentör'),
      find.text('Yardım et, kredi kazan. Kredinle yardım al.'),
      find.text('Okul e-postası'),
      find.text('Şifre'),
      richText('Şifremi unuttum'),
      button('Giriş yap'),
      richText('Hesabın yok mu? Kayıt ol'),
    ].map((finder) => tester.getTopLeft(finder).dy).toList();
    expect(texts, [...texts]..sort());
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('ölçüler tasarımdaki gibidir', (tester) async {
    await pumpApp(tester, auth);

    final title = tester.getRect(find.text('KampüsMentör'));
    final slogan = tester.getRect(
      find.text('Yardım et, kredi kazan. Kredinle yardım al.'),
    );
    final emailLabel = tester.getRect(find.text('Okul e-postası'));
    final email = tester.getRect(field('Okul e-postası'));
    final passwordLabel = tester.getRect(find.text('Şifre'));
    final password = tester.getRect(field('Şifre'));
    final forgot = tester.getRect(richText('Şifremi unuttum'));
    final submit = tester.getRect(button('Giriş yap'));
    final register = tester.getRect(richText('Hesabın yok mu? Kayıt ol'));

    expect(title.top, 120);
    expect(title.left, 16);
    expect(slogan.top - title.bottom, closeTo(6, 0.01));
    expect(emailLabel.top - slogan.bottom, closeTo(34, 0.01));
    expect(passwordLabel.top - email.bottom, closeTo(16, 0.01));
    expect(forgot.top - password.bottom, closeTo(12, 0.01));
    expect(forgot.right, closeTo(344, 1));
    expect((submit.left, submit.right), (16, 344));
    expect(register.top - submit.bottom, closeTo(24, 0.01));
    expect(register.center.dx, closeTo(180, 1));
  });

  testWidgets('boş alanların altında hata yazar, istek gitmez', (tester) async {
    await pumpApp(tester, auth);

    await tapAndSettle(tester, button('Giriş yap'));

    expect(find.text('Bu alanı doldur.'), findsNWidgets(2));
    expect(auth.calls, isEmpty);
  });

  testWidgets('doğru bilgiyle kabuk Defter sekmesiyle açılır', (tester) async {
    await pumpApp(tester, auth);

    await logIn(tester);

    expect(auth.calls.first, 'signIn $elifEmail|abc12345');
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('yanlış bilgi şifre alanının altında yazar, form korunur', (
    tester,
  ) async {
    await pumpApp(tester, auth);
    auth.failures['signIn'] = AppErrorCode.invalidCredentials;

    await logIn(tester, password: 'yanlis123');

    final error = find.text('E-posta ya da şifre yanlış.');
    expect(
      tester.getTopLeft(error).dy,
      greaterThan(tester.getBottomLeft(field('Şifre')).dy),
    );
    expect(
      tester.getBottomLeft(error).dy,
      lessThan(tester.getTopLeft(richText('Şifremi unuttum')).dy),
    );
    expect(textOf(tester, 'Şifre'), 'yanlis123');
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('[FR-003 AC1] doğrulanmamış hesapta doğrulama ekranı açılır', (
    tester,
  ) async {
    final state = await pumpApp(tester, auth);
    auth.failures['signIn'] = AppErrorCode.emailNotConfirmed;

    await logIn(tester);

    expect(find.byType(VerifyEmailScreen), findsOneWidget);
    expect(find.textContaining(elifEmail, findRichText: true), findsOneWidget);
    expect(isEnabled(tester, button('Tekrar gönder')), isTrue);
    expect(state.status, SessionStatus.signedOut);
  });

  testWidgets('askıdaki hesapta neden düğmenin üstünde yazar ve yeni denemede '
      'kalkar', (tester) async {
    await pumpApp(tester, auth);
    auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;

    await logIn(tester);

    expect(find.byType(HomeShell), findsNothing);
    expect(
      tester.getBottomLeft(find.text(suspended)).dy,
      lessThan(tester.getTopLeft(button('Giriş yap')).dy),
    );
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(textOf(tester, 'Okul e-postası'), isNotEmpty);

    auth.pending['signIn'] = Completer();
    await tester.tap(button('Giriş yap'));
    await tester.pump();
    expect(find.text(suspended), findsNothing);
  });

  testWidgets('bağlantı hatası mesajla gösterilir, form korunur', (
    tester,
  ) async {
    await pumpApp(tester, auth);
    auth.failures['signIn'] = AppErrorCode.network;

    await logIn(tester);

    expect(
      find.text('İnternet bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );
    expect(textOf(tester, 'Şifre'), 'abc12345');
    expect(isEnabled(tester, button('Giriş yap')), isTrue);
  });

  testWidgets('gönderme sürerken alanlar kapalı, ikinci dokunma etkisizdir', (
    tester,
  ) async {
    await pumpApp(tester, auth);
    final waiting = auth.pending['signIn'] = Completer();
    await tester.enterText(field('Okul e-postası'), elifEmail);
    await tester.enterText(field('Şifre'), 'abc12345');

    await tester.tap(button('Giriş yap'));
    await tester.pump();
    await tester.tap(button('Giriş yap'), warnIfMissed: false);
    await tester.tap(richText('Şifremi unuttum'), warnIfMissed: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<TextField>(field('Şifre')).enabled, isFalse);
    expect(auth.calls, hasLength(1));
    expect(find.byType(ForgotPasswordScreen), findsNothing);

    waiting.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('"Şifremi unuttum" yazılmış e-postayı taşır', (tester) async {
    await pumpApp(tester, auth);
    await tester.enterText(field('Okul e-postası'), elifEmail);

    await tapAndSettle(tester, richText('Şifremi unuttum'));

    expect(find.byType(ForgotPasswordScreen), findsOneWidget);
    expect(textOf(tester, 'Okul e-postası'), elifEmail);
  });

  testWidgets('"Kayıt ol" kayıt ekranını açar', (tester) async {
    await pumpApp(tester, auth);

    await tapAndSettle(tester, richText('Hesabın yok mu? Kayıt ol'));

    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  group('kayıtlı oturum', () {
    setUp(() => auth = FakeAuthService(hasSession: true));

    testWidgets('açılışta okunurken gösterge, sonra kabuk görünür', (
      tester,
    ) async {
      final reading = auth.pending['fetchProfile'] = Completer();
      await pumpApp(tester, auth, settle: false);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(HomeShell), findsNothing);

      reading.complete();
      await tester.pumpAndSettle();
      expect(find.byType(HomeShell), findsOneWidget);
    });

    testWidgets('askıdaysa giriş ekranı nedeniyle açılır', (tester) async {
      auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;

      await pumpApp(tester, auth);

      expect(find.text(suspended), findsOneWidget);
      expect(find.byType(HomeShell), findsNothing);
      expect(auth.hasSession, isFalse);
    });

    testWidgets('bağlantı yoksa hata görünür, "Tekrar dene" kabuğu açar', (
      tester,
    ) async {
      auth.failures['fetchProfile'] = AppErrorCode.network;

      await pumpApp(tester, auth);
      expect(
        find.text('İnternet bağlantını kontrol edip tekrar dene.'),
        findsOneWidget,
      );
      expect(find.byType(LoginScreen), findsNothing);
      expect(auth.hasSession, isTrue);

      await tapAndSettle(tester, button('Tekrar dene'));
      expect(find.byType(HomeShell), findsOneWidget);
    });

    testWidgets('[FR-004 AC3] sunucuda geçersiz olunca üstteki ekranlar da '
        'kapanır', (tester) async {
      await pumpApp(tester, auth);
      final context = tester.element(find.byType(HomeShell));
      unawaited(
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const Text('korumalı')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('korumalı'), findsOneWidget);

      auth.loseSession();
      await tester.pump();
      await tester.pump();

      expect(find.text(lost), findsOneWidget);
      expect(find.text('korumalı', skipOffstage: false), findsNothing);
      expect(find.byType(HomeShell, skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('%130 yazı ölçeğinde metinler kesilmez', (tester) async {
    await pumpApp(tester, auth, scale: 1.3);
    await tapAndSettle(tester, button('Giriş yap'));
    expectNoClippedText(tester);
  });
}
