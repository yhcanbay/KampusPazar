import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/auth/login_screen.dart';
import 'package:kampusmentor/screens/auth/register_screen.dart';
import 'package:kampusmentor/screens/auth/verify_email_screen.dart';
import 'package:kampusmentor/screens/home/home_shell.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

const wrongCode = 'Kod yanlış ya da süresi dolmuş.';
const tooMany = 'Çok sık denedin. Biraz bekleyip tekrar dene.';

void main() {
  late FakeAuthService auth;

  setUp(() => auth = FakeAuthService());

  /// Giriş ekranından, doğrulanmamış hesapla açar.
  Future<AppState> openFromLogin(
    WidgetTester tester, {
    double scale = 1,
  }) async {
    final state = await pumpApp(tester, auth, scale: scale);
    auth.failures['signIn'] = AppErrorCode.emailNotConfirmed;
    await tester.enterText(field('Okul e-postası'), elifEmail);
    await tester.enterText(field('Şifre'), 'abc12345');
    await tapAndSettle(tester, button('Giriş yap'));
    auth.calls.clear();
    return state;
  }

  /// Kayıt formunu gönderip açar.
  Future<AppState> openFromRegister(WidgetTester tester) async {
    final state = await pumpApp(tester, auth);
    await tapAndSettle(tester, richText('Hesabın yok mu? Kayıt ol'));
    await tester.enterText(field('Ad soyad'), 'Elif Aydın');
    await select(tester, 'Üniversite', 'Örnek Üniversitesi');
    await tester.enterText(field('Okul e-postası'), elifEmail);
    await select(tester, 'Bölüm', 'Matematik');
    await select(tester, 'Sınıf', '4. sınıf');
    await tester.enterText(field('Şifre'), 'ikinci123');
    await tapAndSettle(tester, button('Kayıt ol'));
    auth.calls.clear();
    return state;
  }

  Future<void> verify(WidgetTester tester, {String code = '123456'}) async {
    await tester.enterText(field('Kod'), code);
    await tapAndSettle(tester, button('Doğrula'));
  }

  testWidgets('ölçüler tasarımdaki gibidir', (tester) async {
    await openFromLogin(tester);

    final icon = tester.getRect(find.byIcon(Icons.mail_outline));
    final title = tester.getRect(find.text('E-postanı doğrula'));
    final verifyButton = tester.getRect(button('Doğrula'));
    final resend = tester.getRect(button('Tekrar gönder'));
    // Üst çubuk 56 birimdir.
    expect(icon.top, closeTo(56 + 110, 0.01));
    expect(icon.center.dx, 180);
    expect(title.top - icon.bottom, closeTo(14, 0.01));
    expect(resend.top - verifyButton.bottom, closeTo(14, 0.01));
    expect((verifyButton.left, verifyButton.right), (16, 344));
    expect(
      find.text(
        '$elifEmail adresine 6 haneli bir kod gönderdik. Kod 1 saat '
        'geçerlidir.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Gelmediyse istenmeyen klasörüne bak.'), findsOneWidget);
  });

  testWidgets('kod yalnız rakamdır ve 6 hanedir', (tester) async {
    await openFromLogin(tester);

    await tester.enterText(field('Kod'), '12a4');
    await tapAndSettle(tester, button('Doğrula'));
    expect(textOf(tester, 'Kod'), '124');
    expect(find.text('6 haneli kodu yaz.'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await tester.enterText(field('Kod'), '123 4567');
    expect(textOf(tester, 'Kod'), '123456');
  });

  testWidgets('girişten gelinince kod oturumu açar, form yazılmaz', (
    tester,
  ) async {
    await openFromLogin(tester);

    await verify(tester);

    expect(auth.calls, [
      'verifySignup $elifEmail|123456|',
      'fetchProfile',
      'fetchRoles',
      // Defter, seri için profili yeniden okur.
      'fetchProfile',
    ]);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(find.byType(VerifyEmailScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('[FR-001 AC6, FR-003 AC3] kayıttan gelinince önce son form '
      'yazılır, sonra kabuk açılır', (tester) async {
    final state = await openFromRegister(tester);

    await verify(tester);

    expect(auth.calls, [
      'verifySignup $elifEmail|123456|geçici',
      'applySignupForm ikinci123|Elif Aydın|d2|4',
      'fetchProfile',
      'fetchRoles',
      // Defter, seri için profili yeniden okur.
      'fetchProfile',
    ]);
    expect(state.status, SessionStatus.signedIn);
    expect(find.byType(HomeShell), findsOneWidget);
    expect(auth.hasSession, isTrue);
  });

  testWidgets('[FR-003 AC4] yanlış kodla oturum açılmaz', (tester) async {
    final state = await openFromRegister(tester);
    auth.failures['verifySignup'] = AppErrorCode.invalidCode;

    await verify(tester);

    expect(find.text(wrongCode), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(state.status, SessionStatus.signedOut);
    expect(auth.calls, ['verifySignup $elifEmail|123456|geçici']);

    await verify(tester, code: '654321');
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('bilgiler yazılamazsa kod yeniden istenmez', (tester) async {
    await openFromRegister(tester);
    auth.failures['applySignupForm'] = AppErrorCode.network;

    await verify(tester);

    expect(
      find.text('İnternet bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(field('Kod')).enabled, isFalse);
    // Geri sayım bitse de kapalı kalır.
    await tester.pump(const Duration(seconds: 61));
    expect(isEnabled(tester, button('Tekrar gönder')), isFalse);

    auth.calls.clear();
    await tapAndSettle(tester, button('Doğrula'));
    expect(auth.calls.first, startsWith('applySignupForm'));
    expect(auth.calls, isNot(contains(startsWith('verifySignup'))));
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('bilgiler yazılmadan çıkılırsa oturum kapanır, giriş ekranı '
      'açılır', (tester) async {
    final state = await openFromRegister(tester);
    auth.failures['applySignupForm'] = AppErrorCode.network;
    await verify(tester);
    expect(auth.hasSession, isTrue);

    await tapAndSettle(tester, find.byIcon(Icons.arrow_back));

    expect(auth.calls.last, 'signOut');
    expect(auth.hasSession, isFalse);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);
    expect(state.status, SessionStatus.signedOut);
  });

  testWidgets('işlem sürerken geri dönülmez', (tester) async {
    await openFromRegister(tester);
    final waiting = auth.pending['verifySignup'] = Completer();
    await tester.enterText(field('Kod'), '123456');
    await tester.tap(button('Doğrula'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(VerifyEmailScreen), findsOneWidget);

    waiting.complete();
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
  });

  testWidgets('askıdaki hesapta giriş ekranı nedeniyle açılır', (tester) async {
    await openFromLogin(tester);
    auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;

    await verify(tester);

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(VerifyEmailScreen), findsNothing);
    expect(
      find.text('Hesabın askıya alındı. Giriş yapamazsın.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'form yazılırken askı anlaşılırsa giriş ekranı nedeniyle açılır',
    (tester) async {
      await openFromRegister(tester);
      auth.failures['applySignupForm'] = AppErrorCode.accountSuspended;

      await verify(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(
        find.text('Hesabın askıya alındı. Giriş yapamazsın.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('[Tekrar gönder] 59\'dan geri sayar ve 60 saniye kapalı kalır', (
    tester,
  ) async {
    await openFromLogin(tester);

    await tester.tap(button('Tekrar gönder'));
    await tester.pump();
    expect(auth.calls, ['resendSignup $elifEmail']);
    expect(find.text('Yeni kod gönderildi.'), findsOneWidget);
    expect(isEnabled(tester, button('Tekrar gönder (59)')), isFalse);

    await tester.pump(const Duration(seconds: 14));
    expect(button('Tekrar gönder (45)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 45));
    expect(isEnabled(tester, button('Tekrar gönder (0)')), isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(isEnabled(tester, button('Tekrar gönder')), isTrue);
  });

  testWidgets('kayıttan gelinince geri sayım hemen başlar', (tester) async {
    await openFromRegister(tester);

    expect(button('Tekrar gönder'), findsNothing);
    expect(
      find.textContaining(RegExp(r'^Tekrar gönder \(5\d\)$')),
      findsOneWidget,
    );
  });

  testWidgets('[FR-003 AC5] sık istekte bekleme metni çıkar, geri sayım '
      'başlamaz', (tester) async {
    await openFromLogin(tester);
    auth.failures['resendSignup'] = AppErrorCode.tooManyRequests;
    await tester.enterText(field('Kod'), '1234');

    await tester.tap(button('Tekrar gönder'));
    await tester.pump();

    expect(find.text(tooMany), findsOneWidget);
    expect(isEnabled(tester, button('Tekrar gönder')), isTrue);
    expect(textOf(tester, 'Kod'), '1234');
  });

  testWidgets('%130 yazı ölçeğinde metinler kesilmez', (tester) async {
    await openFromLogin(tester, scale: 1.3);
    await tapAndSettle(tester, button('Doğrula'));
    expectNoClippedText(tester);
  });
}
