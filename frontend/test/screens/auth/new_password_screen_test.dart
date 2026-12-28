import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/auth/login_screen.dart';
import 'package:kampusmentor/screens/auth/new_password_screen.dart';
import 'package:kampusmentor/screens/home/home_shell.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeAuthService auth;

  setUp(() => auth = FakeAuthService());

  Future<AppState> open(WidgetTester tester, {double scale = 1}) async {
    final state = await pumpApp(tester, auth, scale: scale);
    await tester.enterText(field('Okul e-postası'), elifEmail);
    await tapAndSettle(tester, richText('Şifremi unuttum'));
    await tapAndSettle(tester, button('Kod gönder'));
    auth.calls.clear();
    return state;
  }

  Future<void> save(
    WidgetTester tester, {
    String code = '123456',
    String password = 'yeni12345',
  }) async {
    if (tester.widget<TextField>(field('Kod')).enabled!) {
      await tester.enterText(field('Kod'), code);
    }
    await tester.enterText(field('Yeni şifren'), password);
    await tapAndSettle(tester, button('Kaydet'));
  }

  testWidgets('metin ve ölçüler tasarımdaki gibidir', (tester) async {
    await open(tester);

    final note = tester.getRect(
      richText(
        '$elifEmail adresiyle bir hesap varsa 6 haneli bir kod gönderdik. Kod '
        '1 saat geçerlidir.',
      ),
    );
    final codeLabel = tester.getRect(find.text('Kod'));
    final password = tester.getRect(field('Yeni şifren'));
    final rule = tester.getRect(
      find.text('En az 8 karakter; en az bir harf ve bir rakam.'),
    );
    final saveButton = tester.getRect(button('Kaydet'));
    expect(note.top, closeTo(56 + 16, 0.01));
    expect(codeLabel.top - note.bottom, closeTo(16, 0.01));
    expect(rule.top - password.bottom, closeTo(4, 0.01));
    expect(saveButton.top - rule.bottom, closeTo(16, 0.01));
    expect((saveButton.left, saveButton.right), (16, 344));
    expect(find.text('Gelmediyse istenmeyen klasörüne bak.'), findsOneWidget);
  });

  testWidgets('kod ve şifre kuralları', (tester) async {
    await open(tester);

    await save(tester, code: '123', password: 'abc1234');

    expect(find.text('6 haneli kodu yaz.'), findsOneWidget);
    expect(
      find.text(
        'Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam içermeli.',
      ),
      findsOneWidget,
    );
    expect(auth.calls, isEmpty);
  });

  testWidgets('[FR-005 AC1] kaydedince oturum kapanır, giriş ekranı ve mesaj '
      'görünür', (tester) async {
    final state = await open(tester);

    await save(tester);

    expect(auth.calls, [
      'verifyReset $elifEmail|123456',
      'saveNewPassword yeni12345',
      'signOut',
    ]);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(NewPasswordScreen), findsNothing);
    expect(find.text('Şifren değişti.'), findsOneWidget);
    expect(state.status, SessionStatus.signedOut);
    expect(state.loginNotice, isNull);
  });

  testWidgets('[FR-005 AC1] yanlış kodla şifre kaydedilmez', (tester) async {
    await open(tester);
    auth.failures['verifyReset'] = AppErrorCode.invalidCode;

    await save(tester);

    expect(find.text('Kod yanlış ya da süresi dolmuş.'), findsOneWidget);
    expect(auth.calls, ['verifyReset $elifEmail|123456']);
    expect(textOf(tester, 'Yeni şifren'), 'yeni12345');
  });

  testWidgets('eskisiyle aynı şifrede kod yeniden istenmez', (tester) async {
    await open(tester);
    auth.failures['saveNewPassword'] = AppErrorCode.samePassword;

    await save(tester);
    expect(find.text('Yeni şifren eskisinden farklı olmalı.'), findsOneWidget);
    expect(tester.widget<TextField>(field('Kod')).enabled, isFalse);
    expect(find.byType(HomeShell), findsNothing);

    auth.calls.clear();
    await save(tester, password: 'baska12345');
    expect(auth.calls, ['saveNewPassword baska12345', 'signOut']);
    expect(find.text('Şifren değişti.'), findsOneWidget);
  });

  testWidgets('[FR-005 AC3] şifre kaydedilmeden çıkılırsa oturum kapanır', (
    tester,
  ) async {
    final state = await open(tester);
    auth.failures['saveNewPassword'] = AppErrorCode.network;
    await save(tester);
    expect(auth.hasSession, isTrue);
    expect(state.status, SessionStatus.signedOut);

    await tapAndSettle(tester, find.byIcon(Icons.arrow_back));

    expect(auth.calls.last, 'signOut');
    expect(auth.hasSession, isFalse);
    expect(find.byType(HomeShell), findsNothing);
  });

  testWidgets('işlem sürerken alanlar kapalıdır ve geri dönülmez', (
    tester,
  ) async {
    await open(tester);
    final waiting = auth.pending['verifyReset'] = Completer();
    await tester.enterText(field('Kod'), '123456');
    await tester.enterText(field('Yeni şifren'), 'yeni12345');
    await tester.tap(button('Kaydet'));
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(NewPasswordScreen), findsOneWidget);
    expect(tester.widget<TextField>(field('Yeni şifren')).enabled, isFalse);

    waiting.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('[Tekrar gönder] geri sayarak açılır ve kodu yeniden ister', (
    tester,
  ) async {
    await open(tester);
    expect(
      find.textContaining(RegExp(r'^Tekrar gönder \(5\d\)$')),
      findsOneWidget,
    );

    await tester.pump(const Duration(seconds: 60));
    await tester.tap(button('Tekrar gönder'));
    await tester.pump();

    expect(auth.calls, ['requestReset $elifEmail']);
    expect(find.text('Yeni kod gönderildi.'), findsOneWidget);
    expect(isEnabled(tester, button('Tekrar gönder (59)')), isFalse);
  });

  testWidgets('%130 yazı ölçeğinde metinler kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    await save(tester, code: '1', password: 'a');
    expectNoClippedText(tester);
  });
}
