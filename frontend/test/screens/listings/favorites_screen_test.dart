import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/listings/favorites_screen.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listings_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/empty_view.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_favorite_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const noneText =
    'Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün.';
const hiddenText =
    'Favori ilanların şu an yayında değil. Yeniden yayınlanınca burada '
    'görünür.';
const calculusTitle = 'Calculus 1-2 eğitimi veriyorum';

void main() {
  late FakeListingService listings;
  late FakeFavoriteService favorites;
  late AppState state;

  setUp(() {
    listings = FakeListingService()
      ..listings = [java(owner: selinOwner), calculus()];
    favorites = FakeFavoriteService(listings)..ids.add('a');
  });

  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    bool settle = true,
  }) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      listings: listings,
      favorites: favorites,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => FavoritesScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
      settle: settle,
    );
  }

  final rows = find.byType(ListItem);

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
  }

  testWidgets('satır İlanlar\'dakiyle aynıdır, çıkarma düğmesi yoktur', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Favoriler'), findsOneWidget);
    expect(rows, findsOneWidget);
    for (final text in [
      calculusTitle,
      'Teklif · Yüz yüze',
      '30',
      'Bugün\n12.10',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(richText('Selin Koç · \uFFFC 4,8'), findsOneWidget);
    expect(
      find.descendant(of: rows, matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(favorites.named('hasAny'), isEmpty);
  });

  testWidgets('[FR-071 AC1] detayda eklenen ilan listeye girer, çıkarılan '
      'listeden düşer', (tester) async {
    favorites.ids.clear();
    await open(tester);
    expect(find.text(noneText), findsOneWidget);

    Future<void> toggle(String tooltip) async {
      await openScreen(
        tester,
        (services, state) => ListingDetailScreen(
          services: services,
          state: state,
          listingId: 'a',
        ),
      );
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      await back(tester);
    }

    await toggle('Favorilere ekle');
    expect(find.text(calculusTitle), findsOneWidget);
    await toggle('Favorilerden çıkar');
    expect(rows, findsNothing);
    expect(find.text(noneText), findsOneWidget);
  });

  testWidgets('satır ilanın detayını açar', (tester) async {
    await open(tester);
    await tester.tap(find.text(calculusTitle));
    await tester.pumpAndSettle();
    final detail = tester.widget<ListingDetailScreen>(
      find.byType(ListingDetailScreen),
    );
    expect(detail.listingId, 'a');
    expect(find.byTooltip('Favorilerden çıkar'), findsOneWidget);
  });

  testWidgets('[FR-071 AC3] duraklatılan ilan düşer, yeniden yayınlanınca '
      'geri gelir', (tester) async {
    Future<void> reloadWith(ListingStatus status) async {
      listings.listings = [calculus(status: status)];
      await tester.fling(
        find.byType(CustomScrollView).last,
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
    }

    await open(tester);
    await reloadWith(ListingStatus.paused);
    expect(rows, findsNothing);
    expect(find.text(hiddenText), findsOneWidget);
    expect(find.text(noneText), findsNothing);

    await reloadWith(ListingStatus.active);
    expect(find.text(calculusTitle), findsOneWidget);
    expect(find.text(hiddenText), findsNothing);
  });

  group('boş', () {
    testWidgets('hiç favori yoksa kalbi anlatan metin görünür', (tester) async {
      favorites.ids.clear();
      await open(tester);
      expect(find.text(noneText), findsOneWidget);
      expect(find.text(hiddenText), findsNothing);
      expect(button('İlanlara göz at'), findsOneWidget);
    });

    testWidgets('bütün favoriler gizliyse yayında olmadıkları yazar', (
      tester,
    ) async {
      listings.listings = [calculus(status: ListingStatus.closed)];
      await open(tester);
      expect(find.text(hiddenText), findsOneWidget);
      expect(find.text(noneText), findsNothing);
      expect(button('İlanlara göz at'), findsOneWidget);
    });

    testWidgets('gizli favori de çıkarılınca metin değişir', (tester) async {
      listings.listings = [calculus(status: ListingStatus.paused)];
      await open(tester);
      favorites.ids.clear();
      await tester.fling(
        find.byType(CustomScrollView).last,
        const Offset(0, 300),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text(noneText), findsOneWidget);
    });

    testWidgets('[İlanlara göz at] İlanlar sekmesini açar', (tester) async {
      favorites.ids.clear();
      await open(tester);
      expect(state.selectedTab, isNot(AppState.listingsTab));
      await tester.tap(button('İlanlara göz at'));
      await tester.pumpAndSettle();
      expect(find.byType(FavoritesScreen), findsNothing);
      expect(state.selectedTab, AppState.listingsTab);
      expect(find.byType(ListingsScreen), findsOneWidget);
    });

    testWidgets('sola hizalıdır; öğelerin arası 12', (tester) async {
      favorites.ids.clear();
      await open(tester);
      final icon = find.descendant(
        of: find.byType(EmptyView),
        matching: find.byIcon(Icons.favorite_border),
      );
      final text = tester.getRect(find.text(noneText));
      final action = tester.getRect(button('İlanlara göz at'));
      expect(tester.getRect(icon).left, text.left);
      expect(action.left, text.left);
      expect(text.top - tester.getRect(icon).bottom, 12);
      expect(action.top - text.bottom, closeTo(12, 0.01));
      expect(tester.widget<Icon>(icon).color, AppColors.textSecondary);
    });
  });

  testWidgets('okunamazsa hata görünür; boş metni de okunamazsa aynıdır', (
    tester,
  ) async {
    favorites
      ..ids.clear()
      ..failures['fetch'] = AppErrorCode.network
      ..failures['hasAny'] = AppErrorCode.network;
    await open(tester);
    for (var attempt = 0; attempt < 2; attempt++) {
      expect(find.text(network), findsOneWidget);
      expect(find.byType(EmptyView), findsNothing);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
    }
    expect(find.text(noneText), findsOneWidget);
  });

  testWidgets('okuma sürerken ekrandan çıkılabilir', (tester) async {
    favorites
      ..ids.clear()
      ..pending['hasAny'] = Completer();
    await open(tester, settle: false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    favorites.pending.remove('hasAny')!.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('20\'şer yüklenir', (tester) async {
    listings.listings = [
      for (var i = 0; i < 25; i++) calculus(id: '$i', title: 'İlan numara $i'),
    ];
    favorites.ids.addAll([for (var i = 0; i < 25; i++) '$i']);
    await open(tester);
    expect(favorites.named('fetch'), ['fetch 0']);
    await tester.scrollUntilVisible(
      find.text('İlan numara 24'),
      400,
      scrollable: find
          .descendant(
            of: find.byType(FavoritesScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(favorites.named('fetch'), ['fetch 0', 'fetch 20']);
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
    listings.listings = [java(owner: selinOwner)];
    await tester.fling(
      find.byType(CustomScrollView).last,
      const Offset(0, 300),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text(hiddenText), findsOneWidget);
    expectNoClippedText(tester);
  });
}
