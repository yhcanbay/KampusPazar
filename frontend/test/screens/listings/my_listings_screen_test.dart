import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_form_screen.dart';
import 'package:kampusmentor/screens/listings/my_listings_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/pump_app.dart';

void main() {
  late FakeListingService listings;

  setUp(() => listings = FakeListingService());

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      listings: listings,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => MyListingsScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  List<String?> rowTexts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(ListItem), matching: find.byType(Text)),
    ))
      text.data,
  ];

  testWidgets('durum, bekleyen başvuru ve kontenjan görünür', (tester) async {
    listings
      ..listings = [
        java(),
        calculus(owner: elifOwner, capacity: 3),
        java(id: 'kapali', status: ListingStatus.closed),
        java(id: 'duran', status: ListingStatus.paused),
        java(id: 'kalkan', status: ListingStatus.removed),
      ]
      ..pendingCounts = {'b': 2}
      ..activeCounts = {'a': 2};
    await open(tester);

    const title = 'Java ödevinde hata ayıklama';
    expect(rowTexts(tester), [
      ...[title, 'İstek · Yayında', '2 başvuru bekliyor', '20'],
      ...['Calculus 1-2 eğitimi veriyorum', 'Teklif · Yayında'],
      ...['Kontenjan: 3 kişi, 2 yer dolu', '30'],
      ...[title, 'İstek · Kapalı', '20'],
      ...[title, 'İstek · Duraklatıldı', '20'],
      ...[title, 'İstek · Kaldırıldı', '20'],
    ]);
    expect(find.text('İlanlarım'), findsOneWidget);
    expect(find.text('Bugün\n12.10'), findsOneWidget);
  });

  testWidgets('satır detayı açar; dönünce liste yenilenir', (tester) async {
    listings.listings = [java()];
    await open(tester);
    await tester.tap(find.byType(ListItem));
    await tester.pumpAndSettle();
    expect(find.byType(ListingDetailScreen), findsOneWidget);

    listings
      ..listings = [java(status: ListingStatus.closed)]
      ..calls.clear();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(listings.calls, ['fetchMine 0']);
    expect(find.text('İstek · Kapalı'), findsOneWidget);
  });

  testWidgets('ilan yoksa [İlan ver] formu açar', (tester) async {
    await open(tester);
    expect(find.text('Henüz ilanın yok.'), findsOneWidget);
    expect(find.byIcon(Icons.search_off), findsOneWidget);
    // Biri boş durumda, biri listenin üstünde.
    expect(button('İlan ver'), findsNWidgets(2));
    await tester.tap(button('İlan ver').first);
    await tester.pumpAndSettle();
    expect(find.byType(ListingFormScreen), findsOneWidget);
  });

  testWidgets('yükleme hatası yeniden denenir', (tester) async {
    listings
      ..listings = [java()]
      ..failures['fetchMine'] = AppErrorCode.network;
    await open(tester);
    await tester.tap(button('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.byType(ListItem), findsOneWidget);
  });

  testWidgets('%130 yazı boyutunda taşmaz', (tester) async {
    listings
      ..listings = [calculus(owner: elifOwner, capacity: 99, price: 2147483647)]
      ..pendingCounts = {'a': 120}
      ..activeCounts = {'a': 99};
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
