import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/app.dart';
import 'package:kampusmentor/services/app_services.dart';
import 'package:kampusmentor/state/app_state.dart';

import 'fake_admin_service.dart';
import 'fake_auth_service.dart';
import 'fake_block_service.dart';
import 'fake_booking_service.dart';
import 'fake_chat_service.dart';
import 'fake_economy_service.dart';
import 'fake_favorite_service.dart';
import 'fake_game_service.dart';
import 'fake_home_service.dart';
import 'fake_listing_service.dart';
import 'fake_moderation_service.dart';
import 'fake_notification_service.dart';
import 'fake_photo_service.dart';
import 'fake_profile_service.dart';
import 'fake_wallet_service.dart';

/// Uygulamayı 360 × 800 birimde, sahte servislerle açar. [settle] `false` ise
/// açılışta süren istek beklenmez.
Future<AppState> pumpApp(
  WidgetTester tester,
  FakeAuthService auth, {
  FakeWalletService? wallet,
  FakeEconomyService? economy,
  FakeProfileService? profiles,
  FakePhotoService? photos,
  FakeListingService? listings,
  FakeFavoriteService? favorites,
  FakeBookingService? bookings,
  FakeChatService? chat,
  FakeGameService? games,
  FakeNotificationService? notifications,
  FakeHomeService? home,
  FakeModerationService? moderation,
  FakeBlockService? blocks,
  FakeAdminService? admin,
  FakePendingAdjustmentStore? pendingAdjustments,
  double scale = 1,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final services = AppServices(
    auth: auth,
    wallet: wallet ?? FakeWalletService(),
    economy: economy ?? FakeEconomyService(),
    profiles: profiles ?? FakeProfileService(),
    photos: photos ?? FakePhotoService(),
    listings: listings ?? FakeListingService(),
    favorites: favorites ?? FakeFavoriteService(listings),
    bookings: bookings ?? FakeBookingService(),
    chat: chat ?? FakeChatService(),
    games: games ?? FakeGameService(),
    notifications: notifications ?? FakeNotificationService(),
    home: home ?? FakeHomeService(),
    moderation: moderation ?? FakeModerationService(),
    blocks: blocks ?? FakeBlockService(),
    admin: admin ?? FakeAdminService(),
    pendingAdjustments: pendingAdjustments ?? FakePendingAdjustmentStore(),
  );
  final state = AppState(services);
  addTearDown(state.dispose);
  await tester.pumpWidget(KampusMentorApp(services: services, state: state));
  unawaited(state.openSession());
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
  return state;
}

/// Açık uygulamada, kabuğun üstüne [build]'in verdiği ekranı açar. [settle]
/// `false` ise ekranın süren isteği beklenmez.
Future<void> openScreen(
  WidgetTester tester,
  Widget Function(AppServices services, AppState state) build, {
  bool settle = true,
}) async {
  final app = tester.widget<KampusMentorApp>(find.byType(KampusMentorApp));
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => build(app.services, app.state)),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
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
  // Metin yazılınca başlayan kaydırma, öğeyi yerinden oynatmasın.
  await tester.pumpAndSettle();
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
