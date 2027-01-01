import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_form_screen.dart';
import 'package:kampusmentor/screens/listings/listings_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/reload_on_return.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/user_avatar.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_favorite_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const unexpected = 'Bir şeyler ters gitti. Tekrar dene.';
const stateChanged = 'Bu arada durum değişti. Ekran yenilendi.';
const notListed = 'Bu ilan artık yayında değil.';
const removedText = 'Bu ilan moderatör tarafından kaldırıldı.';
const menu = 'Diğer seçenekler';
const help = 'Yardım etmek istiyorum';
const addFavorite = 'Favorilere ekle';
const removeFavorite = 'Favorilerden çıkar';

void main() {
  late FakeListingService listings;
  late FakeBookingService bookings;
  late FakeWalletService wallet;
  late FakeModerationService moderation;
  late FakeFavoriteService favorites;
  late AppState state;

  setUp(() {
    listings = FakeListingService()..listings = [java(), calculus()];
    bookings = FakeBookingService();
    wallet = FakeWalletService();
    moderation = FakeModerationService();
    favorites = FakeFavoriteService(listings);
  });

  Future<void> open(WidgetTester tester, String id, {double scale = 1}) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      listings: listings,
      bookings: bookings,
      wallet: wallet,
      moderation: moderation,
      favorites: favorites,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => ListingDetailScreen(
        services: services,
        state: state,
        listingId: id,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
    listings.calls.clear();
    wallet.calls.clear();
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip(menu));
    await tester.pumpAndSettle();
  }

  PopupMenuItem<ListingStatus> item(WidgetTester tester, String label) =>
      tester.widget(find.widgetWithText(PopupMenuItem<ListingStatus>, label));

  /// Metnin, temadan gelenler de katılınca çizildiği renk.
  Color? richTextColor(WidgetTester tester, String text) => tester
      .widget<RichText>(
        find.descendant(of: find.text(text), matching: find.byType(RichText)),
      )
      .text
      .style!
      .color;

  group('içerik', () {
    testWidgets('teklif ilanının bütün bilgileri görünür', (tester) async {
      listings
        ..listings = [calculus(capacity: 3)]
        ..activeCounts = {'a': 1};
      await open(tester, 'a');

      for (final text in [
        'Teklif · Bugün 12.10',
        'Calculus 1-2 eğitimi veriyorum',
        ...['Kategori', 'Dersler › Matematik'],
        ...['Yapılış şekli', 'Yüz yüze'],
        ...['Konum', 'Merkez kütüphane, 2. kat'],
        ...['Kontenjan', '3 kişi, 1 yer dolu'],
        ...['Açıklama', calculus().description],
        'Selin Koç',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(richText('\uFFFC 4,8 (12) · Matematik, 4. sınıf'), findsOneWidget);
      expect(tester.widget<CreditCircle>(find.byType(CreditCircle)).text, '30');
      expect(button('Başvur'), findsOneWidget);
    });

    testWidgets('istekte kontenjan, uzaktan ilanda konum satırı yoktur', (
      tester,
    ) async {
      listings.listings = [java(owner: selinOwner)];
      await open(tester, 'b');
      expect(find.text('İstek · Bugün 13.05'), findsOneWidget);
      expect(find.text('Kontenjan'), findsNothing);
      expect(find.text('Konum'), findsNothing);
      expect(button(help), findsOneWidget);
    });

    testWidgets('değerlendirmesi olmayan sahip', (tester) async {
      listings.listings = [
        calculus(
          owner: const ListingOwner(
            id: 'mert',
            fullName: 'Mert Kaya',
            avatarUrl: null,
            ratingAvg: 0,
            ratingCount: 0,
            departmentName: 'Fizik',
            classYear: 6,
          ),
        ),
      ];
      await open(tester, 'a');
      expect(
        find.text('Henüz değerlendirme yok · Fizik, Yüksek lisans / diğer'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.star), findsNothing);
    });

    testWidgets('sahibin satırı profilini açar', (tester) async {
      await open(tester, 'a');
      await tapAndSettle(tester, find.text('Selin Koç'));
      expect(
        tester.widget<UserProfileScreen>(find.byType(UserProfileScreen)).userId,
        'selin',
      );
    });

    testWidgets('açık rezervasyonu olan başvuran rezervasyonunu açar', (
      tester,
    ) async {
      listings.openBookings = {'a'};
      await open(tester, 'a');
      expect(button('Başvur'), findsNothing);

      // Süren rezervasyonun ilanı kapansa da açılır (FR-033 AC3).
      listings.listings = [calculus(status: ListingStatus.closed)];
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Teklif · Bugün 12.10 · Kapalı'), findsOneWidget);
      expect(button('Başvur'), findsNothing);

      bookings.bookings = [booking(id: 'booking')];
      await tester.tap(button('Başvurunu gör'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BookingDetailScreen>(find.byType(BookingDetailScreen))
            .bookingId,
        'booking',
      );
      expect(button('Başvurudan vazgeç'), findsOneWidget);

      // Vazgeçilen başvurudan dönünce düğme kalmaz.
      listings.openBookings = {};
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(button('Başvurunu gör'), findsNothing);
    });

    testWidgets('yayında olmayan ilana başvurulamaz', (tester) async {
      // Biten rezervasyonun tarafı ilanı görmeyi sürdürür.
      listings.listings = [calculus(status: ListingStatus.paused)];
      await open(tester, 'a');
      expect(find.text('Teklif · Bugün 12.10 · Duraklatıldı'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('ölçüler ve yazı biçimleri', (tester) async {
      await open(tester, 'a');
      final top = tester.getRect(find.text('Teklif · Bugün 12.10'));
      final title = tester.getRect(find.text('Calculus 1-2 eğitimi veriyorum'));
      final circle = tester.getRect(find.byType(CreditCircle));
      expect(top.topLeft, const Offset(16, 56 + 16));
      expect(title.top, top.bottom + 8);
      expect(circle.top, title.top);
      expect(circle.right, 360 - 16);
      expect(circle.left - title.right, greaterThanOrEqualTo(12));

      final avatar = tester.getRect(find.byType(UserAvatar));
      expect(avatar.size, const Size(44, 44));
      expect(tester.getRect(find.text('Selin Koç')).left, avatar.right + 12);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);

      for (final (text, size, weight, color) in [
        ('Teklif · Bugün 12.10', 15, FontWeight.w400, AppColors.textSecondary),
        (
          'Calculus 1-2 eğitimi veriyorum',
          22,
          FontWeight.w700,
          AppColors.primary,
        ),
        ('Kategori', 15, FontWeight.w400, AppColors.textSecondary),
        ('Dersler › Matematik', 16, FontWeight.w400, AppColors.text),
        ('Açıklama', 16, FontWeight.w700, AppColors.text),
        ('Selin Koç', 17, FontWeight.w700, AppColors.primary),
      ]) {
        final style = tester.widget<Text>(find.text(text)).style!;
        expect(
          (style.fontSize, style.fontWeight, style.color),
          (size, weight, color),
          reason: text,
        );
      }
    });
  });

  group('okuma', () {
    testWidgets('okunamayan ilan yerine dönüş düğmesi görünür', (tester) async {
      await open(tester, 'silinmis');
      expect(find.text(notListed), findsOneWidget);
      expect(
        tester.getTopLeft(find.byIcon(Icons.search_off)),
        const Offset(16, 56 + 16 + 16),
      );

      await tester.tap(button('İlanlara dön'));
      await tester.pumpAndSettle();
      expect(find.byType(ListingDetailScreen), findsNothing);
      expect(find.byType(ListingsScreen), findsOneWidget);
      expect(state.selectedTab, AppState.listingsTab);
    });

    testWidgets('ilk yükleme hatası ekranda, yenileme hatası mesajda', (
      tester,
    ) async {
      listings.failures['fetchActiveCount'] = AppErrorCode.network;
      await open(tester, 'a');
      expect(find.text(network), findsOneWidget);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Selin Koç'), findsOneWidget);
      expect(find.text(network), findsNothing);

      listings.failures['fetchListing'] = AppErrorCode.network;
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.text('Selin Koç'), findsOneWidget);
    });

    testWidgets('eski isteğin geç gelen yanıtı atılır', (tester) async {
      listings.listings = [calculus(owner: elifOwner)];
      await open(tester, 'a');
      final slow = listings.pending['fetchActiveCount'] = Completer<void>();
      final screen = tester.state<State<ListingDetailScreen>>(
        find.byType(ListingDetailScreen),
      );
      final first = (screen as dynamic).reload() as Future<void>;
      await tester.pump();

      listings.pending.remove('fetchActiveCount');
      listings.listings = [
        calculus(owner: elifOwner, status: ListingStatus.paused),
      ];
      await ((screen as dynamic).reload() as Future<void>);
      await tester.pumpAndSettle();
      expect(find.textContaining('Duraklatıldı'), findsOneWidget);

      slow.complete();
      await first;
      await tester.pumpAndSettle();
      expect(find.textContaining('Duraklatıldı'), findsOneWidget);
    });
  });

  group('şikâyet', () {
    testWidgets('başkasının ilanı üç nokta menüsünden şikâyet edilir', (
      tester,
    ) async {
      await open(tester, 'a');
      await openMenu(tester);
      expect(find.byType(PopupMenuItem<VoidCallback>), findsOneWidget);
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Spam ya da reklam'));
      await tapAndSettle(tester, button('Gönder'));
      expect(moderation.calls, ['createReport listing|a|spam|']);
    });

    testWidgets('kendi ilanında seçenek yoktur', (tester) async {
      await open(tester, 'b');
      await openMenu(tester);
      expect(find.text('Kapat'), findsOneWidget);
      expect(find.text('Şikâyet et'), findsNothing);
    });

    testWidgets('kaldırılan ilanda menü yoktur', (tester) async {
      listings.listings = [calculus(status: ListingStatus.removed)];
      await open(tester, 'a');
      expect(find.text(calculus().title), findsOneWidget);
      expect(find.byTooltip(menu), findsNothing);
    });
  });

  group('[FR-071] favori', () {
    final heart = find.byWidgetPredicate(
      (widget) =>
          widget is IconButton &&
          (widget.tooltip == addFavorite || widget.tooltip == removeFavorite),
    );

    /// Kalbin simgesi, rengi ve ekran okuyucu adı birlikte değişir.
    void expectHeart(WidgetTester tester, {required bool filled}) {
      expect(
        tester.widget<IconButton>(heart).tooltip,
        filled ? removeFavorite : addFavorite,
      );
      final icon = find.descendant(of: heart, matching: find.byType(Icon));
      expect(
        tester.widget<Icon>(icon).icon,
        filled ? Icons.favorite : Icons.favorite_border,
      );
      expect(IconTheme.of(tester.element(icon)).color, AppColors.primary);
    }

    testWidgets('kalp üç noktanın solundadır; dokununca dolar ve boşalır', (
      tester,
    ) async {
      await open(tester, 'a');
      expectHeart(tester, filled: false);
      final rect = tester.getRect(heart);
      final dots = tester.getRect(find.byTooltip(menu));
      expect(rect.size, const Size(48, 48));
      expect(rect.right, lessThanOrEqualTo(dots.left));
      expect(rect.center.dy, dots.center.dy);

      await tester.tap(heart);
      await tester.pumpAndSettle();
      expectHeart(tester, filled: true);
      expect(favorites.ids, {'a'});
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(heart);
      await tester.pumpAndSettle();
      expectHeart(tester, filled: false);
      expect(favorites.ids, isEmpty);
      expect(favorites.named('add'), ['add a']);
      expect(favorites.named('remove'), ['remove a']);
    });

    testWidgets('favorideki ilan dolu kalple açılır', (tester) async {
      favorites.ids.add('a');
      await open(tester, 'a');
      expectHeart(tester, filled: true);
    });

    for (final filled in [false, true]) {
      testWidgets('simge yanıtı beklemez; bağlantı yoksa '
          '${filled ? 'yeniden dolar' : 'yeniden boşalır'}', (tester) async {
        if (filled) favorites.ids.add('a');
        final call = filled ? 'remove' : 'add';
        favorites
          ..pending[call] = Completer()
          ..failures[call] = AppErrorCode.network;
        await open(tester, 'a');
        await tester.tap(heart);
        await tester.pump();
        expectHeart(tester, filled: !filled);
        await tester.tap(heart);
        await tester.pump();
        expectHeart(tester, filled: !filled);

        favorites.pending.remove(call)!.complete();
        await tester.pumpAndSettle();
        expectHeart(tester, filled: filled);
        expect(find.text(network), findsOneWidget);
        expect(
          favorites.named('add').length + favorites.named('remove').length,
          1,
        );

        await tester.tap(heart);
        await tester.pumpAndSettle();
        expectHeart(tester, filled: !filled);
      });
    }

    testWidgets('istek sürerken yenilenen ekran simgeyi geri çevirmez', (
      tester,
    ) async {
      await open(tester, 'a');
      favorites.pending['add'] = Completer();
      await tester.tap(heart);
      await tester.pump();
      final screen = tester.state(find.byType(ListingDetailScreen));
      await (screen as ReloadOnReturn).reload();
      await tester.pump();
      expectHeart(tester, filled: true);
      favorites.pending.remove('add')!.complete();
      await tester.pumpAndSettle();
      expectHeart(tester, filled: true);
    });

    testWidgets('dokunmadan önce gönderilmiş okuma simgeyi geri çevirmez', (
      tester,
    ) async {
      await open(tester, 'a');
      final reading = favorites.pending['isFavorite'] = Completer();
      final screen = tester.state(find.byType(ListingDetailScreen));
      final reloading = (screen as ReloadOnReturn).reload();
      await tester.pump();
      await tester.tap(heart);
      await tester.pumpAndSettle();
      reading.complete();
      await reloading;
      await tester.pumpAndSettle();
      expectHeart(tester, filled: true);
    });

    testWidgets('başka yerde değişen favori yenileyince görünür', (
      tester,
    ) async {
      await open(tester, 'a');
      favorites.ids.add('a');
      final screen = tester.state(find.byType(ListingDetailScreen));
      await (screen as ReloadOnReturn).reload();
      await tester.pumpAndSettle();
      expectHeart(tester, filled: true);
    });

    testWidgets('istek sürerken ekran kapanırsa hata oluşmaz', (tester) async {
      await open(tester, 'a');
      favorites
        ..pending['add'] = Completer()
        ..failures['add'] = AppErrorCode.network;
      await tester.tap(heart);
      await tester.pump();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      favorites.pending.remove('add')!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    for (final (status, owner, visible) in [
      (ListingStatus.active, selinOwner, true),
      (ListingStatus.paused, selinOwner, true),
      (ListingStatus.closed, selinOwner, true),
      (ListingStatus.removed, selinOwner, false),
      (ListingStatus.active, elifOwner, false),
      (ListingStatus.removed, elifOwner, false),
    ]) {
      testWidgets('${status.label}, sahibi ${owner.fullName}: kalp '
          '${visible ? 'görünür' : 'görünmez'}', (tester) async {
        listings.listings = [calculus(status: status, owner: owner)];
        await open(tester, 'a');
        expect(heart, visible ? findsOneWidget : findsNothing);
      });
    }
  });

  group('ilan sahibi', () {
    testWidgets('[Düzenle] formu bu ilanla açar', (tester) async {
      await open(tester, 'b');
      expect(button(help), findsNothing);
      await tester.tap(button('Düzenle'));
      await tester.pumpAndSettle();
      final form = tester.widget<ListingFormScreen>(
        find.byType(ListingFormScreen),
      );
      expect(form.listing!.id, 'b');
    });

    testWidgets('Duraklat, Yayınla; menü duruma göre değişir', (tester) async {
      await open(tester, 'b');
      await openMenu(tester);
      expect(find.byType(PopupMenuItem<ListingStatus>), findsNWidgets(2));
      expect(find.text('Kapat'), findsOneWidget);
      await tester.tap(find.text('Duraklat'));
      await tester.pumpAndSettle();
      expect(listings.calls, contains('setStatus b|paused'));
      expect(find.text('İstek · Bugün 13.05 · Duraklatıldı'), findsOneWidget);
      expect(button('Düzenle'), findsOneWidget);

      await openMenu(tester);
      expect(find.byType(PopupMenuItem<ListingStatus>), findsNWidgets(2));
      expect(find.text('Kapat'), findsOneWidget);
      await tester.tap(find.text('Yayınla'));
      await tester.pumpAndSettle();
      expect(listings.calls, contains('setStatus b|active'));
      expect(find.text('İstek · Bugün 13.05'), findsOneWidget);
    });

    testWidgets('Kapat onay ister; vazgeçilirse istek gitmez', (tester) async {
      await open(tester, 'b');
      await openMenu(tester);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('İlan kapatılsın mı?'), findsOneWidget);
      expect(find.text('Bekleyen başvurular reddedilir.'), findsOneWidget);
      await tester.tap(button('Geri dön'));
      await tester.pumpAndSettle();
      expect(listings.calls, isEmpty);

      await openMenu(tester);
      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();
      await tester.tap(button('Kapat'));
      await tester.pumpAndSettle();
      expect(listings.calls, contains('setStatus b|closed'));
      expect(find.text('İstek · Bugün 13.05 · Kapalı'), findsOneWidget);
    });

    testWidgets('[FR-031 AC6] süren işi olan kapalı istek açılamaz', (
      tester,
    ) async {
      listings
        ..listings = [java(status: ListingStatus.closed)]
        ..activeCounts = {'b': 1};
      await open(tester, 'b');
      await openMenu(tester);
      expect(item(tester, 'Yeniden aç').enabled, isFalse);
      expect(richTextColor(tester, 'Yeniden aç'), AppColors.textSecondary);
      expect(find.byType(PopupMenuItem<ListingStatus>), findsOneWidget);
      await tester.tap(find.text('Yeniden aç'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(listings.calls, isEmpty);
      await tester.tapAt(const Offset(10, 700));
      await tester.pumpAndSettle();

      listings.activeCounts = {};
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      await openMenu(tester);
      expect(item(tester, 'Yeniden aç').enabled, isTrue);
      expect(richTextColor(tester, 'Yeniden aç'), AppColors.text);
      await tester.tap(find.text('Yeniden aç'));
      await tester.pumpAndSettle();
      expect(listings.calls, contains('setStatus b|active'));
    });

    testWidgets('kapalı teklif, dolu yeri varken de açılabilir', (
      tester,
    ) async {
      listings
        ..listings = [calculus(owner: elifOwner, status: ListingStatus.closed)]
        ..activeCounts = {'a': 1};
      await open(tester, 'a');
      await openMenu(tester);
      expect(item(tester, 'Yeniden aç').enabled, isTrue);
    });

    testWidgets('kaldırılan ilanda açıklama vardır, işlem yoktur', (
      tester,
    ) async {
      listings.listings = [java(status: ListingStatus.removed)];
      await open(tester, 'b');
      expect(find.text(removedText), findsOneWidget);
      expect(button('Düzenle'), findsNothing);
      expect(find.byTooltip(menu), findsNothing);
    });

    testWidgets('durum bu arada değiştiyse mesaj görünür, ekran yenilenir', (
      tester,
    ) async {
      await open(tester, 'b');
      listings
        ..listings = [java(status: ListingStatus.removed)]
        ..failures['setStatus'] = AppErrorCode.stateChanged;
      await openMenu(tester);
      await tester.tap(find.text('Duraklat'));
      await tester.pumpAndSettle();
      expect(find.text(stateChanged), findsOneWidget);
      expect(find.text(removedText), findsOneWidget);
    });
  });

  group('başvuru penceresi', () {
    Future<void> openSheet(WidgetTester tester, [String label = 'Başvur']) =>
        tapAndSettle(tester, button(label));

    testWidgets('teklif: ayrılan kredi, kalan bakiye ve gönderim', (
      tester,
    ) async {
      await open(tester, 'a');
      await openSheet(tester);
      expect(
        find.text('Başvur: Calculus 1-2 eğitimi veriyorum'),
        findsOneWidget,
      );
      expect(
        richText(
          'Bakiyenden 30 kredi ayrılır ve iş bitene kadar emanette bekler. '
          'Başvurun kabul edilmezse geri döner.',
        ),
        findsOneWidget,
      );
      expect(find.text('Başvurudan sonra bakiyen: 210 kredi'), findsOneWidget);
      await tester.enterText(field('Not (isteğe bağlı)'), '  Vize öncesi ');
      wallet.balance = 210;
      listings.openBookings = {'a'};
      await tapAndSettle(tester, button('Başvur, 30 kredi'));

      expect(bookings.calls, ['apply a|30|Vize öncesi']);
      expect(find.text('Başvurun gönderildi.'), findsOneWidget);
      expect(find.text('Not (isteğe bağlı)'), findsNothing);
      expect(button('Başvur'), findsNothing);
      expect(state.balance, 210);
    });

    testWidgets('istek: 40 kredinin %10 kesintiyle 36 kredisi alınır', (
      tester,
    ) async {
      listings.listings = [java(owner: selinOwner, price: 40)];
      wallet.balance = 0;
      await open(tester, 'b');
      await openSheet(tester, help);
      expect(find.text('Başvur: Java ödevinde hata ayıklama'), findsOneWidget);
      expect(
        find.text(
          'Kabul edilirsen ve iş tamamlanırsa 36 kredi alırsın '
          '(40 kredi, %10 kesinti).',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('bakiyen'), findsNothing);
      await tapAndSettle(tester, button('Başvur'));
      expect(bookings.calls, ['apply b|40|']);
    });

    testWidgets('kesinti aşağı yuvarlanır', (tester) async {
      listings.listings = [java(owner: selinOwner, price: 19)];
      await open(tester, 'b');
      await openSheet(tester, help);
      expect(find.textContaining('tamamlanırsa 18 kredi'), findsOneWidget);
    });

    testWidgets('[FR-040 AC2] bakiye yetmiyorsa düğme pasiftir', (
      tester,
    ) async {
      wallet.balance = 20;
      await open(tester, 'a');
      await openSheet(tester);
      expect(
        find.text('Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor.'),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(isEnabled(tester, button('Başvur, 30 kredi')), isFalse);
      expect(find.textContaining('Başvurudan sonra'), findsNothing);
    });

    testWidgets('bakiye krediye eşitse başvurulur, okunamadıysa satır yoktur', (
      tester,
    ) async {
      wallet.balance = 30;
      await open(tester, 'a');
      await openSheet(tester);
      expect(find.text('Başvurudan sonra bakiyen: 0 kredi'), findsOneWidget);
      expect(isEnabled(tester, button('Başvur, 30 kredi')), isTrue);
    });

    testWidgets('bakiye hiç okunamadıysa bakiye satırı yoktur', (tester) async {
      wallet.outages['fetchBalance'] = AppErrorCode.network;
      await open(tester, 'a');
      expect(state.balance, isNull);
      await openSheet(tester);
      expect(find.textContaining('bakiyen'), findsNothing);
      expect(isEnabled(tester, button('Başvur, 30 kredi')), isTrue);
    });

    testWidgets('sunucu bakiyeyi yetersiz bulursa güncel bakiye görünür', (
      tester,
    ) async {
      await open(tester, 'a');
      await openSheet(tester);
      wallet.balance = 20;
      bookings.failures['apply'] = AppErrorCode.insufficientBalance;
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(
        find.text('Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor.'),
        findsOneWidget,
      );
      expect(find.text(unexpected), findsNothing);
      expect(isEnabled(tester, button('Başvur, 30 kredi')), isFalse);
    });

    testWidgets('yetersiz bulunan bakiye bu arada arttıysa yeniden denenir', (
      tester,
    ) async {
      await open(tester, 'a');
      await openSheet(tester);
      bookings.failures['apply'] = AppErrorCode.insufficientBalance;
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(find.text(unexpected), findsOneWidget);
      expect(isEnabled(tester, button('Başvur, 30 kredi')), isTrue);
    });

    testWidgets('[FR-045 AC3] kredi değiştiyse pencere kapanır, tutar '
        'yenilenir', (tester) async {
      await open(tester, 'a');
      await openSheet(tester);
      listings.listings = [calculus(price: 50)];
      bookings.failures['apply'] = AppErrorCode.priceChanged;
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(
        find.text('İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur.'),
        findsOneWidget,
      );
      expect(find.text('Not (isteğe bağlı)'), findsNothing);
      expect(tester.widget<CreditCircle>(find.byType(CreditCircle)).text, '50');
      expect(state.balance, 240);
      expect(find.text('Başvurun gönderildi.'), findsNothing);
    });

    testWidgets('durum değiştiyse pencere kapanır, ilan ve bakiye okunur', (
      tester,
    ) async {
      await open(tester, 'a');
      await openSheet(tester);
      listings
        ..calls.clear()
        ..listings = [];
      wallet
        ..calls.clear()
        ..balance = 200;
      bookings.failures['apply'] = AppErrorCode.stateChanged;
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(find.text(stateChanged), findsOneWidget);
      expect(find.text('Not (isteğe bağlı)'), findsNothing);
      expect(find.text(notListed), findsOneWidget);
      expect(listings.calls, ['fetchListing a']);
      expect(wallet.calls, ['fetchBalance']);
      expect(state.balance, 200);
    });

    testWidgets('bağlantı hatası pencerede kalır, not korunur', (tester) async {
      await open(tester, 'a');
      await openSheet(tester);
      await tester.enterText(field('Not (isteğe bağlı)'), 'Merhaba');
      bookings.failures['apply'] = AppErrorCode.network;
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(find.text(network), findsOneWidget);
      expect(textOf(tester, 'Not (isteğe bağlı)'), 'Merhaba');
      await tapAndSettle(tester, button('Başvur, 30 kredi'));
      expect(bookings.calls, hasLength(2));
      expect(find.text('Başvurun gönderildi.'), findsOneWidget);
    });

    for (final closed in [true, false]) {
      testWidgets('gönderirken pencere kapatılırsa ekran açık kalır; yanıt '
          '${closed ? 'kapandıktan sonra' : 'kapanırken'} gelir', (
        tester,
      ) async {
        await open(tester, 'a');
        await openSheet(tester);
        final sending = bookings.pending['apply'] = Completer<void>();
        await tester.tap(button('Başvur, 30 kredi'));
        await tester.pump();
        await tester.tapAt(const Offset(180, 20));
        await tester.pump();
        if (closed) await tester.pumpAndSettle();

        sending.complete();
        await tester.pumpAndSettle();
        expect(find.byType(ListingDetailScreen), findsOneWidget);
        expect(find.text('Başvurun gönderildi.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('not en çok 500 karakterdir', (tester) async {
      await open(tester, 'a');
      await openSheet(tester);
      expect(find.text('0/500'), findsOneWidget);
      for (final length in [500, 501]) {
        await tester.enterText(field('Not (isteğe bağlı)'), 'a' * length);
      }
      await tester.pumpAndSettle();
      expect(textOf(tester, 'Not (isteğe bağlı)').length, 500);
    });
  });

  testWidgets('%130 yazı boyutunda ekran ve pencere taşmaz', (tester) async {
    listings.listings = [
      calculus(
        title:
            'Bitirme projesi için mobil uygulama desteği veriyorum, sınırsız',
        price: 2147483647,
        capacity: 99,
      ),
    ];
    await open(tester, 'a', scale: 1.3);
    expectNoClippedText(tester);
    await tapAndSettle(tester, button('Başvur'));
    expectNoClippedText(tester);
  });
}
