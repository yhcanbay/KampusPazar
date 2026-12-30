import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_form_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/widgets/app_segment.dart';
import 'package:kampusmentor/widgets/app_select.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_economy_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const empty = 'Bu alanı doldur.';
const wholePrice = 'Kredi 1 ya da daha büyük bir tam sayı olmalı.';
const priceLimit = 'Kredi tutarı desteklenen sınırı aşıyor.';
const capacityRange = 'Kontenjan 1–99 arasında bir tam sayı olmalı.';
const capacityFull = 'Kontenjan, süren iş sayısından az olamaz.';
const description = 'Döngüyü birlikte inceleyelim, hatayı bulalım.';

void main() {
  late FakeListingService listings;
  late FakeEconomyService economy;

  setUp(() {
    listings = FakeListingService();
    economy = FakeEconomyService();
  });

  Future<void> openNew(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      listings: listings,
      economy: economy,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => ListingFormScreen(services: services, state: state),
    );
  }

  /// [listing]'in detayını açıp [Düzenle]'ye basar.
  Future<void> openEdit(WidgetTester tester, Listing listing) async {
    listings.listings = [listing];
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      listings: listings,
      economy: economy,
    );
    await openScreen(
      tester,
      (services, state) => ListingDetailScreen(
        services: services,
        state: state,
        listingId: listing.id,
      ),
    );
    await tapAndSettle(tester, button('Düzenle'));
    listings.calls.clear();
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(field('Başlık'), 'Java ödevinde hata ayıklama');
    await select(tester, 'Kategori', 'Programlama');
    await tester.enterText(field('Açıklama'), description);
    await tester.enterText(field('Kredi'), '20');
    await tester.pumpAndSettle();
  }

  AppSegment<ListingType> typeSegment(WidgetTester tester) =>
      tester.widget(find.byType(AppSegment<ListingType>));

  List<String> saves() => [
    for (final call in listings.calls)
      if (call.startsWith('create') || call.startsWith('update')) call,
  ];

  group('yeni ilan', () {
    testWidgets('başlangıç değerleri ve türe göre alanlar', (tester) async {
      await openNew(tester);
      expect(find.text('İlan ver'), findsOneWidget);
      expect(typeSegment(tester).value, ListingType.request);
      expect(find.text('0/80'), findsOneWidget);
      expect(find.text('0/2000'), findsOneWidget);
      expect(textOf(tester, 'Kredi'), '');
      expect(
        find.text('Birini kabul ettiğinde bakiyenden ayrılır.'),
        findsOneWidget,
      );
      expect(field('Kontenjan'), findsNothing);
      expect(field('Konum'), findsNothing);
      expect(
        tester
            .widget<AppSegment<DeliveryMode>>(
              find.byType(AppSegment<DeliveryMode>),
            )
            .value,
        DeliveryMode.online,
      );
      expect(button('Yayınla'), findsOneWidget);

      economy.settings['platform_fee_percent'] = 15;
      await tapAndSettle(tester, find.text('Yardım ediyorum'));
      expect(
        find.text('Her iş tamamlanınca %10 kesintiyle hesabına geçer.'),
        findsOneWidget,
      );
      expect(textOf(tester, 'Kontenjan'), '1');
      expect(
        find.text('Aynı anda kaç kişiye yardım edebilirsin?'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('İkisi de'));
      expect(field('Konum'), findsOneWidget);
      expect(find.text('Ör. Merkez kütüphane, 2. kat'), findsOneWidget);
    });

    testWidgets('[FR-030 AC1] kaydedilir ve detayı formun yerine açılır', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      expect(find.text('Dersler › Programlama'), findsOneWidget);
      await tapAndSettle(tester, button('Yayınla'));

      expect(saves(), [
        'create request|Java ödevinde hata ayıklama|c12|$description|20|1|'
            'online|',
      ]);
      final saved = listings.listings.single;
      expect(saved.ownerId, 'elif');
      expect(find.text('İlanın yayında.'), findsOneWidget);
      expect(find.byType(ListingFormScreen), findsNothing);
      expect(
        tester
            .widget<ListingDetailScreen>(find.byType(ListingDetailScreen))
            .listingId,
        saved.id,
      );
      // Geri dönünce form değil, formun açıldığı ekran gelir.
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
    });

    testWidgets('teklif: metinler kırpılır, kontenjan ve konum gönderilir', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      await tapAndSettle(tester, find.text('Yardım ediyorum'));
      await tapAndSettle(tester, find.text('Yüz yüze'));
      await tester.enterText(field('Başlık'), '  Fizik dersi ');
      await tester.enterText(field('Kontenjan'), ' 3 ');
      await tester.enterText(field('Konum'), ' Kantin ');
      await tapAndSettle(tester, button('Yayınla'));
      expect(saves(), [
        'create offer|Fizik dersi|c12|$description|20|3|inPerson|Kantin',
      ]);
    });

    testWidgets('görünmeyen kontenjan ve konum gönderilmez', (tester) async {
      await openNew(tester);
      await fill(tester);
      await tapAndSettle(tester, find.text('Yardım ediyorum'));
      await tapAndSettle(tester, find.text('Yüz yüze'));
      await tester.enterText(field('Kontenjan'), '0');
      await tester.enterText(field('Konum'), 'Kantin');
      await tapAndSettle(tester, find.text('Yardım istiyorum'));
      await tapAndSettle(tester, find.text('Uzaktan'));
      await tapAndSettle(tester, button('Yayınla'));
      expect(saves().single, endsWith('|20|1|online|'));
    });

    testWidgets('boş form gönderilmez; her alanın hatası altında yazar', (
      tester,
    ) async {
      await openNew(tester);
      await tapAndSettle(tester, find.text('Yardım ediyorum'));
      await tapAndSettle(tester, find.text('Yüz yüze'));
      await tester.enterText(field('Kontenjan'), '');
      await tapAndSettle(tester, button('Yayınla'));
      // Başlık, kategori, açıklama, kredi ve kontenjan.
      expect(find.text(empty), findsNWidgets(5));
      expect(find.text('Konumu yaz.'), findsOneWidget);
      expect(saves(), isEmpty);
      // Hiç gönderilmeyen ilanın türü değişebilir.
      expect(typeSegment(tester).enabled, isTrue);
    });

    testWidgets('[FR-030 AC2] konumu boşluktan oluşan ilan gönderilmez', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      for (final mode in ['Yüz yüze', 'İkisi de']) {
        await tapAndSettle(tester, find.text(mode));
        await tester.enterText(field('Konum'), '   ');
        await tapAndSettle(tester, button('Yayınla'));
        expect(find.text('Konumu yaz.'), findsOneWidget, reason: mode);
      }
      expect(saves(), isEmpty);
    });

    for (final (price, error) in [
      ('0', wholePrice),
      ('-5', wholePrice),
      ('1,5', wholePrice),
      ('1.5', wholePrice),
      ('on', wholePrice),
      ('2147483648', priceLimit),
      ('99999999999999999999999', priceLimit),
    ]) {
      testWidgets('[FR-032 AC1] kredi "$price" gönderilmez', (tester) async {
        await openNew(tester);
        await fill(tester);
        await tester.enterText(field('Kredi'), price);
        await tapAndSettle(tester, button('Yayınla'));
        expect(find.text(error), findsOneWidget);
        expect(saves(), isEmpty);
      });
    }

    for (final price in ['1', '2147483647']) {
      testWidgets('kredi "$price" geçerlidir', (tester) async {
        await openNew(tester);
        await fill(tester);
        await tester.enterText(field('Kredi'), price);
        await tapAndSettle(tester, button('Yayınla'));
        expect(listings.listings.single.price, int.parse(price));
      });
    }

    for (final (capacity, valid) in [
      ('0', false),
      ('100', false),
      ('1,5', false),
      ('99999999999999999999999', false),
      ('1', true),
      ('99', true),
    ]) {
      testWidgets('[FR-031 AC8] kontenjan "$capacity"', (tester) async {
        await openNew(tester);
        await fill(tester);
        await tapAndSettle(tester, find.text('Yardım ediyorum'));
        await tester.enterText(field('Kontenjan'), capacity);
        await tapAndSettle(tester, button('Yayınla'));
        expect(find.text(capacityRange), valid ? findsNothing : findsOneWidget);
        expect(saves(), hasLength(valid ? 1 : 0));
      });
    }

    testWidgets('başlık ve açıklama sınırları', (tester) async {
      await openNew(tester);
      await fill(tester);
      await tester.enterText(field('Başlık'), ' dört ');
      await tester.enterText(field('Açıklama'), 'a' * 19);
      await tapAndSettle(tester, button('Yayınla'));
      expect(find.text('Başlık 5–80 karakter olmalı.'), findsOneWidget);
      expect(find.text('Açıklama 20–2000 karakter olmalı.'), findsOneWidget);
      expect(saves(), isEmpty);

      for (final length in [80, 81]) {
        await tester.enterText(field('Başlık'), 'a' * length);
      }
      for (final length in [2000, 2001]) {
        await tester.enterText(field('Açıklama'), 'a' * length);
      }
      await tapAndSettle(tester, button('Yayınla'));
      final saved = listings.listings.single;
      expect((saved.title.length, saved.description.length), (80, 2000));
    });

    testWidgets('konum en çok 100 karakterdir', (tester) async {
      await openNew(tester);
      await tapAndSettle(tester, find.text('Yüz yüze'));
      for (final length in [100, 101]) {
        await tester.enterText(field('Konum'), 'a' * length);
      }
      expect(textOf(tester, 'Konum').length, 100);
    });

    testWidgets('[FR-030 AC4] yanıtı kaybolan ilan yeniden gönderilince tek '
        'ilan, son içeriğiyle kalır', (tester) async {
      await openNew(tester);
      await fill(tester);
      listings.failures['create'] = AppErrorCode.network;
      await tapAndSettle(tester, button('Yayınla'));

      expect(find.text(network), findsOneWidget);
      expect(textOf(tester, 'Kredi'), '20');
      // Tür artık değişmez; diğer alanlar değişir.
      expect(typeSegment(tester).enabled, isFalse);
      await tester.tap(find.text('Yardım ediyorum'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(typeSegment(tester).value, ListingType.request);

      await tester.enterText(field('Kredi'), '25');
      await tapAndSettle(tester, button('Yayınla'));
      expect(saves().map((call) => call.split(' ').first), [
        'create',
        'create',
        'update',
      ]);
      expect(listings.listings.single.price, 25);
      expect(find.text('İlanın yayında.'), findsOneWidget);
      expect(find.byType(ListingDetailScreen), findsOneWidget);
    });

    testWidgets('yanıtı kaybolan ilan kaldırıldıysa detayı açılır', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      listings.failures['create'] = AppErrorCode.network;
      await tapAndSettle(tester, button('Yayınla'));
      listings.listings = [
        withStatus(listings.listings.single, ListingStatus.removed),
      ];
      await tapAndSettle(tester, button('Yayınla'));
      expect(find.byType(ListingFormScreen), findsNothing);
      expect(
        find.text('Bu ilan moderatör tarafından kaldırıldı.'),
        findsOneWidget,
      );
      expect(
        find.text('Bu arada durum değişti. Ekran yenilendi.'),
        findsOneWidget,
      );
    });

    testWidgets('gönderirken alanlar ve düğme ikinci kez çalışmaz', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      final sending = listings.pending['create'] = Completer<void>();
      await tester.ensureVisible(button('Yayınla'));
      await tester.tap(button('Yayınla'));
      await tester.pump();
      expect(tester.widget<TextField>(field('Başlık')).enabled, isFalse);
      expect(
        tester
            .widget<AppSelect<String>>(find.byType(AppSelect<String>))
            .enabled,
        isFalse,
      );
      await tester.tap(find.byType(TextButton).last, warnIfMissed: false);
      sending.complete();
      await tester.pumpAndSettle();
      expect(saves(), hasLength(1));
    });

    testWidgets('gönderirken geri dönülürse açık ekrana dokunulmaz', (
      tester,
    ) async {
      await openNew(tester);
      await fill(tester);
      final sending = listings.pending['create'] = Completer<void>();
      await tester.ensureVisible(button('Yayınla'));
      await tester.tap(button('Yayınla'));
      await tester.pump();
      await tester.tap(find.byTooltip('Geri'));
      sending.complete();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('kategoriler okunamazsa yeniden denenir', (tester) async {
      listings.failures['fetchCategories'] = AppErrorCode.network;
      await openNew(tester);
      expect(find.text(network), findsOneWidget);
      expect(button('Yayınla'), findsNothing);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(button('Yayınla'), findsOneWidget);
    });
  });

  group('düzenleme', () {
    final offer = calculus(owner: elifOwner, capacity: 3);

    testWidgets('kayıtlı değerlerle açılır, tür değişmez', (tester) async {
      await openEdit(tester, offer);
      expect(find.text('İlanı düzenle'), findsOneWidget);
      expect(textOf(tester, 'Başlık'), offer.title);
      expect(find.text('Dersler › Matematik'), findsOneWidget);
      expect(textOf(tester, 'Açıklama'), offer.description);
      expect(textOf(tester, 'Kredi'), '30');
      expect(textOf(tester, 'Kontenjan'), '3');
      expect(textOf(tester, 'Konum'), 'Merkez kütüphane, 2. kat');
      expect(typeSegment(tester).value, ListingType.offer);
      expect(typeSegment(tester).enabled, isFalse);
      expect(button('Kaydet'), findsOneWidget);
    });

    testWidgets('kaydedince detaya dönülür ve detay yenilenir', (tester) async {
      await openEdit(tester, offer);
      await tester.enterText(field('Kredi'), '35');
      await tapAndSettle(tester, button('Kaydet'));
      expect(saves().single, startsWith('update offer|'));
      expect(find.byType(ListingFormScreen), findsNothing);
      expect(find.text('İlanın güncellendi.'), findsOneWidget);
      expect(find.text('35'), findsOneWidget);
    });

    testWidgets('uzaktan yapılınca konum silinir', (tester) async {
      await openEdit(tester, offer);
      await tapAndSettle(tester, find.text('Uzaktan'));
      await tapAndSettle(tester, button('Kaydet'));
      expect(listings.listings.single.locationText, isNull);
    });

    testWidgets('kontenjan süren işten azsa form değerleriyle açık kalır', (
      tester,
    ) async {
      await openEdit(tester, offer);
      await tester.enterText(field('Kontenjan'), '1');
      await tester.enterText(field('Başlık'), 'Yeni bir başlık');
      listings.failures['update'] = AppErrorCode.capacityFull;
      await tapAndSettle(tester, button('Kaydet'));
      expect(find.text(capacityFull), findsOneWidget);
      expect(
        tester.getRect(find.text(capacityFull)).top,
        greaterThanOrEqualTo(tester.getRect(field('Kontenjan')).bottom),
      );
      expect(textOf(tester, 'Kontenjan'), '1');
      expect(textOf(tester, 'Başlık'), 'Yeni bir başlık');
      expect(find.byType(SnackBar), findsNothing);

      await tester.enterText(field('Kontenjan'), '2');
      await tapAndSettle(tester, button('Kaydet'));
      expect(find.text('İlanın güncellendi.'), findsOneWidget);
    });

    testWidgets('bu arada kaldırılan ilanda form kapanır, detay yenilenir', (
      tester,
    ) async {
      await openEdit(tester, offer);
      listings.listings = [withStatus(offer, ListingStatus.removed)];
      await tapAndSettle(tester, button('Kaydet'));
      expect(find.byType(ListingFormScreen), findsNothing);
      expect(
        find.text('Bu ilan moderatör tarafından kaldırıldı.'),
        findsOneWidget,
      );
      expect(
        find.text('Bu arada durum değişti. Ekran yenilendi.'),
        findsOneWidget,
      );
      expect(button('Düzenle'), findsNothing);
    });

    testWidgets('bağlantı hatasında form açık kalır', (tester) async {
      await openEdit(tester, offer);
      listings.failures['update'] = AppErrorCode.network;
      await tapAndSettle(tester, button('Kaydet'));
      expect(find.text(network), findsOneWidget);
      expect(find.byType(ListingFormScreen), findsOneWidget);
      expect(isEnabled(tester, button('Kaydet')), isTrue);
    });
  });

  testWidgets('%130 yazı boyutunda form ve hataları taşmaz', (tester) async {
    await openNew(tester, scale: 1.3);
    await tapAndSettle(tester, find.text('Yardım ediyorum'));
    await tapAndSettle(tester, find.text('Yüz yüze'));
    await tester.enterText(field('Kredi'), '2147483648');
    await tester.enterText(field('Kontenjan'), '100');
    await tapAndSettle(tester, button('Yayınla'));
    expectNoClippedText(tester);
  });
}
