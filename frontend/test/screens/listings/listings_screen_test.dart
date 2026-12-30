import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_form_screen.dart';
import 'package:kampusmentor/screens/listings/listings_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/app_segment.dart';
import 'package:kampusmentor/widgets/count_badge.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const noResult = 'Aramana uyan ilan yok.';
const noListing = 'Henüz ilan yok.';

void main() {
  late FakeAuthService auth;
  late FakeListingService listings;
  late AppState state;

  setUp(() {
    auth = FakeAuthService(hasSession: true);
    listings = FakeListingService()..listings = [java(), calculus()];
  });

  List<String> searches() => [
    for (final call in listings.calls)
      if (call.startsWith('search ')) call.substring('search '.length),
  ];

  Future<void> openTab(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(tester, auth, listings: listings, scale: scale);
    state.selectTab(1);
    await tester.pumpAndSettle();
  }

  /// Ekranı sabit saatle, kabuğun üstünde açar.
  Future<void> openWithClock(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(tester, auth, listings: listings, scale: scale);
    await openScreen(
      tester,
      (services, state) => ListingsScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField).first, text);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  Future<void> openFilter(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Filtrele'));
    await tester.pumpAndSettle();
  }

  /// Filtre düğmesinin rozetindeki sayı; alt menüde de rozetler vardır.
  int filterCount(WidgetTester tester) => tester
      .widget<CountBadge>(
        find.descendant(
          of: find.byType(ListingsScreen),
          matching: find.byType(CountBadge),
        ),
      )
      .count;

  /// Satırdaki bütün metinler; yıldız simgesinin yerinde "￼" durur.
  List<String> rowTexts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(ListItem), matching: find.byType(Text)),
    ))
      text.data ?? text.textSpan!.toPlainText(),
  ];

  testWidgets('satırlarda başlık, tür, yapılış şekli, sahip ve kredi görünür', (
    tester,
  ) async {
    listings.listings.add(
      calculus(
        id: 'puansiz',
        title: 'Bitirme projesi',
        type: ListingType.request,
        deliveryMode: DeliveryMode.both,
        price: 1200,
        owner: const ListingOwner(
          id: 'mert',
          fullName: 'Mert Kaya',
          avatarUrl: null,
          ratingAvg: 0,
          ratingCount: 0,
          departmentName: 'Fizik',
          classYear: 1,
        ),
        createdAt: DateTime(2026, 12, 18, 9),
      ),
    );
    await openWithClock(tester);

    expect(rowTexts(tester), [
      ...['Java ödevinde hata ayıklama', 'İstek · Uzaktan'],
      ...['Elif Aydın · \uFFFC 4,8', '20'],
      ...['Calculus 1-2 eğitimi veriyorum', 'Teklif · Yüz yüze'],
      ...['Selin Koç · \uFFFC 4,8', '30'],
      ...['Bitirme projesi', 'İstek · İkisi de', 'Mert Kaya', '1200'],
    ]);
    expect(find.text('Bugün\n13.05'), findsOneWidget);
    expect(find.text('Bugün\n12.10'), findsOneWidget);
    expect(find.text('18 Ara'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Selin Koç · ★ 4,8')), findsOneWidget);
    // Kendi ilanı da listededir; zil P-13'te eklenir.
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);
  });

  testWidgets('ölçüler ve renkler', (tester) async {
    await openTab(tester);

    final field = tester.getRect(find.byType(TextField));
    final filter = tester.getRect(
      find.ancestor(
        of: find.byIcon(Icons.tune),
        matching: find.byType(IconButton),
      ),
    );
    expect(field.topLeft, const Offset(20, 56 + 12));
    expect(field.height, 48);
    expect(filter.size, const Size(48, 48));
    expect(filter.top, field.top);
    expect(filter.left, field.right + 8);
    expect(filter.right, 360 - 20);

    final segment = tester.getRect(find.byType(AppSegment<ListingType?>));
    expect(segment.top, field.bottom + 12);
    expect((segment.left, segment.right), (20, 340));

    final style = tester
        .widget<IconButton>(
          find.ancestor(
            of: find.byIcon(Icons.tune),
            matching: find.byType(IconButton),
          ),
        )
        .style!;
    expect(style.side!.resolve({}), const BorderSide(color: AppColors.primary));
    expect(style.backgroundColor!.resolve({}), AppColors.surface);

    final add = tester.getRect(button('İlan ver'));
    final bar = tester.getRect(find.byType(NavigationBar));
    expect(add.height, 48);
    expect(add.right, 360 - 16);
    expect(add.bottom, bar.top - 16);
    final icon = tester.getRect(find.byIcon(Icons.add));
    expect(tester.getRect(find.text('İlan ver')).left, icon.right + 8);
    expect(tester.widget<Icon>(find.byIcon(Icons.add)).color, Colors.white);
    expect(find.byType(CreditCircle), findsNWidgets(2));
  });

  testWidgets('satır detayı, [İlan ver] formu açar; dönünce liste yenilenir', (
    tester,
  ) async {
    await openTab(tester);
    await tapAndSettle(tester, find.text('Calculus 1-2 eğitimi veriyorum'));
    expect(
      tester
          .widget<ListingDetailScreen>(find.byType(ListingDetailScreen))
          .listingId,
      'a',
    );

    listings.calls.clear();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(searches(), ['|||||||0']);

    await tester.tap(button('İlan ver'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListingFormScreen>(find.byType(ListingFormScreen)).listing,
      isNull,
    );
  });

  group('arama ve tür', () {
    testWidgets('arama yalnız ara tuşuyla çalışır, boş arama kalkar', (
      tester,
    ) async {
      await openTab(tester);
      listings.calls.clear();
      await tester.enterText(find.byType(TextField), '  python ');
      await tester.pumpAndSettle();
      expect(searches(), isEmpty);

      await search(tester, '  python ');
      expect(searches(), ['python|||||||0']);

      await search(tester, '');
      expect(searches().last, '|||||||0');
    });

    testWidgets('tür seçilince arama ve filtreler korunur', (tester) async {
      await openTab(tester);
      await search(tester, 'java');
      await tapAndSettle(tester, find.text('İstekler'));
      expect(searches().last, 'java|request||||||0');
      await tapAndSettle(tester, find.text('Teklifler'));
      expect(searches().last, 'java|offer||||||0');
      await tapAndSettle(tester, find.text('Hepsi'));
      expect(searches().last, 'java|||||||0');
    });

    testWidgets('sorgu değişince eski satırlar değil gösterge görünür', (
      tester,
    ) async {
      await openTab(tester);
      final waiting = listings.pending['search'] = Completer<void>();
      await tester.tap(find.text('Teklifler'));
      await tester.pump();
      expect(find.byType(ListItem), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      waiting.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ListItem), findsNWidgets(2));
    });
  });

  group('filtre penceresi', () {
    testWidgets('[FR-075 AC1] [FR-075 AC6] seçimler birlikte uygulanır', (
      tester,
    ) async {
      await openTab(tester);
      await search(tester, 'ders');
      await openFilter(tester);
      expect(find.text('Bütün kategoriler'), findsOneWidget);
      expect(find.text('Bütün üniversiteler'), findsOneWidget);

      await select(tester, 'Kategori', 'Matematik');
      expect(find.text('Dersler › Matematik'), findsOneWidget);
      await tapAndSettle(tester, find.text('Yüz yüze'));
      await select(tester, 'Üniversite', 'Örnek Üniversitesi');
      await tester.enterText(field('En az kredi'), '10');
      await tester.enterText(field('En çok kredi'), ' 40 ');
      await tapAndSettle(tester, button('Uygula'));

      expect(button('Uygula'), findsNothing);
      expect(searches().last, 'ders||c11|inPerson|u1|10|40|0');
      expect(filterCount(tester), 5);
      expect(find.text('5'), findsOneWidget);

      // Yeniden açılınca seçimler durur.
      await openFilter(tester);
      expect(find.text('Dersler › Matematik'), findsOneWidget);
      expect(textOf(tester, 'En çok kredi'), '40');
    });

    testWidgets('kategori listesinde alt kategori girintili durur', (
      tester,
    ) async {
      await openTab(tester);
      await openFilter(tester);
      await tapAndSettle(tester, find.text('Bütün kategoriler'));

      double left(String text) => tester.getRect(find.text(text).last).left;
      double top(String text) => tester.getRect(find.text(text).last).top;
      final names = [
        ...['Dersler', 'Matematik', 'Programlama', 'Ödev ve proje'],
      ];
      expect(names.map(top).toList(), [...names.map(top)]..sort());
      expect(left('Matematik'), left('Dersler') + 20);
      expect(left('Ödev ve proje'), left('Dersler'));
      expect(find.text('Dersler › Matematik'), findsNothing);
    });

    testWidgets('[Temizle] alanları boşaltır, [Uygula] olmadan uygulanmaz', (
      tester,
    ) async {
      await openTab(tester);
      await openFilter(tester);
      await select(tester, 'Kategori', 'Dersler');
      await tapAndSettle(tester, find.text('Uzaktan'));
      await select(tester, 'Üniversite', 'Örnek Üniversitesi');
      await tester.enterText(field('En az kredi'), '10');
      await tapAndSettle(tester, button('Uygula'));
      expect(searches().last, '||c1|online|u1|10||0');

      listings.calls.clear();
      await openFilter(tester);
      await tapAndSettle(tester, button('Temizle'));
      expect(find.text('Bütün kategoriler'), findsOneWidget);
      expect(textOf(tester, 'En az kredi'), '');
      expect(searches(), isEmpty);

      // Pencere dışına dokununca seçimler eski hâlinde kalır.
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(searches(), isEmpty);
      expect(filterCount(tester), 4);

      await openFilter(tester);
      await tapAndSettle(tester, button('Temizle'));
      await tapAndSettle(tester, button('Uygula'));
      expect(searches(), ['|||||||0']);
      expect(filterCount(tester), 0);
    });

    for (final (min, max, minError, maxError) in [
      ('0', '', 'Kredi 1 ya da daha büyük bir tam sayı olmalı.', null),
      ('1,5', '', 'Kredi 1 ya da daha büyük bir tam sayı olmalı.', null),
      ('2147483648', '', 'Kredi tutarı desteklenen sınırı aşıyor.', null),
      ('41', '40', 'En az kredi, en çok krediden büyük olamaz.', null),
      ('', '0', null, 'Kredi 1 ya da daha büyük bir tam sayı olmalı.'),
      ('', '2147483648', null, 'Kredi tutarı desteklenen sınırı aşıyor.'),
    ]) {
      testWidgets('geçersiz kredi uygulanmaz: en az "$min", en çok "$max"', (
        tester,
      ) async {
        await openTab(tester);
        await openFilter(tester);
        listings.calls.clear();
        await tester.enterText(field('En az kredi'), min);
        await tester.enterText(field('En çok kredi'), max);
        await tapAndSettle(tester, button('Uygula'));

        final error = tester.getRect(find.text((minError ?? maxError)!));
        final wrong = tester.getRect(
          field(minError != null ? 'En az kredi' : 'En çok kredi'),
        );
        expect(error.top, greaterThanOrEqualTo(wrong.bottom));
        expect(error.left, greaterThanOrEqualTo(wrong.left));
        expect(error.right, lessThanOrEqualTo(wrong.right));
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(button('Uygula'), findsOneWidget);
        expect(searches(), isEmpty);
      });
    }

    testWidgets('en az ve en çok kredi eşit olabilir; sınırlar geçerlidir', (
      tester,
    ) async {
      await openTab(tester);
      for (final price in ['1', '2147483647']) {
        await openFilter(tester);
        await tester.enterText(field('En az kredi'), price);
        await tester.enterText(field('En çok kredi'), price);
        await tapAndSettle(tester, button('Uygula'));
        expect(searches().last, '|||||$price|$price|0');
      }
    });

    testWidgets('kredi alanları eşit genişlikte ve 12 aralıklıdır', (
      tester,
    ) async {
      await openTab(tester);
      await openFilter(tester);
      final min = tester.getRect(field('En az kredi'));
      final max = tester.getRect(field('En çok kredi'));
      expect(min.width, max.width);
      expect(max.left, min.right + 12);
    });

    testWidgets('üniversiteler okunamazsa pencere açılmaz, mesaj görünür', (
      tester,
    ) async {
      await openTab(tester);
      auth.failures['fetchUniversities'] = AppErrorCode.network;
      await openFilter(tester);
      expect(find.text(network), findsOneWidget);
      expect(button('Uygula'), findsNothing);
      await openFilter(tester);
      expect(button('Uygula'), findsOneWidget);
    });
  });

  group('boş liste', () {
    setUp(() => listings.listings = []);

    testWidgets('hiç ilan yoksa [İlan ver] formu açar', (tester) async {
      await openTab(tester);
      expect(find.text(noListing), findsOneWidget);
      expect(find.byIcon(Icons.search_off), findsOneWidget);
      await tester.tap(button('İlan ver').first);
      await tester.pumpAndSettle();
      expect(find.byType(ListingFormScreen), findsOneWidget);
    });

    testWidgets('tür seçimi de filtredir; [Filtreleri temizle] sıfırlar', (
      tester,
    ) async {
      await openTab(tester);
      await tapAndSettle(tester, find.text('İstekler'));
      expect(find.text(noResult), findsOneWidget);

      await search(tester, 'kimya');
      await openFilter(tester);
      await tapAndSettle(tester, find.text('Uzaktan'));
      await tapAndSettle(tester, button('Uygula'));
      expect(searches().last, 'kimya|request||online||||0');

      await tapAndSettle(tester, button('Filtreleri temizle'));
      expect(searches().last, '|||||||0');
      expect(find.text(noListing), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(filterCount(tester), 0);
    });
  });

  testWidgets('[FR-075 AC2] 45 ilan 20, 20 ve 5 gelir; son satır düğmenin '
      'altında kalmaz', (tester) async {
    listings.listings = [
      for (var i = 1; i <= 45; i++) calculus(id: '$i', title: 'İlan no $i'),
    ];
    await openTab(tester);
    for (var i = 0; i < 40; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(searches(), ['|||||||0', '|||||||20', '|||||||40']);

    final last = tester.getRect(
      find.ancestor(
        of: find.text('İlan no 45'),
        matching: find.byType(ListItem),
      ),
    );
    final add = tester.getRect(button('İlan ver'));
    expect(last.bottom, lessThanOrEqualTo(add.top));
    expect(last.bottom, tester.getRect(find.byType(NavigationBar)).top - 80);
  });

  testWidgets('ilk yükleme hatası ekranda görünür ve yeniden denenir', (
    tester,
  ) async {
    listings.failures['search'] = AppErrorCode.network;
    await openWithClock(tester);
    expect(find.text(network), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(button('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.byType(ListItem), findsNWidgets(2));
  });

  group('openListings', () {
    AppSegment<ListingType?> segment(WidgetTester tester) =>
        tester.widget(find.byType(AppSegment<ListingType?>));

    testWidgets('sekme ilk kez türüyle açılır', (tester) async {
      state = await pumpApp(tester, auth, listings: listings);
      state.openListings(type: ListingType.request);
      await tester.pumpAndSettle();
      expect(state.selectedTab, 1);
      expect(segment(tester).value, ListingType.request);
      expect(searches().toSet(), {'|request||||||0'});
    });

    testWidgets('arama ve filtreleri temizler; her çağrıda yeniden uygulanır', (
      tester,
    ) async {
      await openTab(tester);
      state.openListings(type: ListingType.request);
      await tester.pumpAndSettle();
      expect(searches().last, '|request||||||0');

      await search(tester, 'fizik');
      await openFilter(tester);
      await tester.enterText(field('En az kredi'), '10');
      await tapAndSettle(tester, button('Uygula'));
      await tapAndSettle(tester, find.text('Teklifler'));
      expect(searches().last, 'fizik|offer||||10||0');

      state.selectTab(0);
      await tester.pumpAndSettle();
      state.openListings(type: ListingType.request);
      await tester.pumpAndSettle();
      expect(searches().last, '|request||||||0');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
      expect(filterCount(tester), 0);
    });

    testWidgets('sekme değişip dönülünce seçimler korunur', (tester) async {
      await openTab(tester);
      await search(tester, 'fizik');
      await tapAndSettle(tester, find.text('Teklifler'));
      state.selectTab(0);
      await tester.pumpAndSettle();
      listings.calls.clear();
      state.selectTab(1);
      await tester.pumpAndSettle();
      expect(searches(), ['fizik|offer||||||0']);
      expect(segment(tester).value, ListingType.offer);
    });
  });

  testWidgets('%130 yazı boyutunda liste ve filtre taşmaz', (tester) async {
    listings.listings = [
      calculus(
        title: 'Bitirme projesi için mobil uygulama desteği arıyorum, lütfen',
        price: 2147483647,
      ),
    ];
    await openTab(tester, scale: 1.3);
    expectNoClippedText(tester);
    await openFilter(tester);
    await tester.enterText(field('En az kredi'), '2147483648');
    await tapAndSettle(tester, button('Uygula'));
    expectNoClippedText(tester);
  });
}
