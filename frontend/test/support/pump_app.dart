import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/app.dart';
import 'package:kampusmentor/services/app_services.dart';
import 'package:kampusmentor/state/app_state.dart';

import 'fake_auth_service.dart';

/// Uygulamayı 360 × 800 birimde, [auth] sahtesiyle açar. [settle] `false` ise
/// açılışta süren istek beklenmez.
Future<AppState> pumpApp(
  WidgetTester tester,
  FakeAuthService auth, {
  double scale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final services = AppServices(auth: auth);
  final state = AppState(services);
  addTearDown(state.dispose);
  await tester.pumpWidget(KampusMentorApp(services: services, state: state));
  unawaited(state.openSession());
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
  return state;
}

/// Adı [label] olan giriş alanı.
Finder field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
  matching: find.byType(TextField),
);

/// Adı [label] olan düğme.
Finder button(String label) => find.widgetWithText(TextButton, label);

/// Metni [text] olan bağlantı ya da biçimli metin.
Finder richText(String text) => find.text(text, findRichText: true);

String textOf(WidgetTester tester, String label) =>
    tester.widget<TextField>(field(label)).controller!.text;

bool isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<TextButton>(button).onPressed != null;

/// Öğeyi görünür yapıp dokunur ve ekranın durulmasını bekler.
Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Seçim alanında [option] seçeneğini seçer.
Future<void> select(WidgetTester tester, String label, String option) async {
  await tapAndSettle(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label == label &&
          widget.properties.button == true,
    ),
  );
  await tapAndSettle(tester, find.text(option).last);
}

/// Ekrandaki hiçbir metin kesilmemiş, düzen taşmamış olmalı.
void expectNoClippedText(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final paragraph
      in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: paragraph.text.toPlainText(),
    );
  }
}
