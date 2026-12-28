import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/screens/auth/new_password_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';

import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeAuthService auth;

  setUp(() => auth = FakeAuthService());

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(tester, auth, scale: scale);
    await tapAndSettle(tester, richText('Şifremi unuttum'));
  }

  testWidgets('açıklama, alan ve düğme 16 birim arayla dizilir', (
    tester,
  ) async {
    await open(tester);

    final note = tester.getRect(
      find.text(
        'Okul e-postanı yaz. Yeni şifre belirlemen için sana 6 haneli bir kod '
        'gönderelim.',
      ),
    );
    final label = tester.getRect(find.text('Okul e-postası'));
    final input = tester.getRect(field('Okul e-postası'));
    final send = tester.getRect(button('Kod gönder'));
    expect(note.top, closeTo(56 + 16, 0.01));
    expect(label.top - note.bottom, closeTo(16, 0.01));
    expect(send.top - input.bottom, closeTo(16, 0.01));
    expect((send.left, send.right), (16, 344));
  });

  testWidgets('boş alanda hata yazar', (tester) async {
    await open(tester);

    await tapAndSettle(tester, button('Kod gönder'));

    expect(find.text('Bu alanı doldur.'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('kod istenir ve Yeni şifre ekranı e-postayla açılır', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(
      field('Okul e-postası'),
      ' Elif.Aydin@ogr.ornekuni.edu.tr',
    );

    await tapAndSettle(tester, button('Kod gönder'));

    expect(auth.calls, ['requestReset $elifEmail']);
    expect(find.byType(NewPasswordScreen), findsOneWidget);
    expect(find.textContaining(elifEmail, findRichText: true), findsOneWidget);
  });

  testWidgets('bağlantı hatasında mesaj çıkar, ekran değişmez', (tester) async {
    await open(tester);
    auth.failures['requestReset'] = AppErrorCode.network;
    await tester.enterText(field('Okul e-postası'), elifEmail);

    await tapAndSettle(tester, button('Kod gönder'));

    expect(
      find.text('İnternet bağlantını kontrol edip tekrar dene.'),
      findsOneWidget,
    );
    expect(find.byType(NewPasswordScreen), findsNothing);
    expect(textOf(tester, 'Okul e-postası'), elifEmail);
  });

  testWidgets('gönderme sürerken alan kapalıdır', (tester) async {
    await open(tester);
    final waiting = auth.pending['requestReset'] = Completer();
    await tester.enterText(field('Okul e-postası'), elifEmail);

    await tester.tap(button('Kod gönder'));
    await tester.pump();
    await tester.tap(button('Kod gönder'), warnIfMissed: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(tester.widget<TextField>(field('Okul e-postası')).enabled, isFalse);
    expect(auth.calls, hasLength(1));
    waiting.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('%130 yazı ölçeğinde metinler kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    await tapAndSettle(tester, button('Kod gönder'));
    expectNoClippedText(tester);
  });
}
