import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/auth/login_screen.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/listings/listing_detail_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/primary_button.dart';
import 'package:kampusmentor/widgets/secondary_button.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_economy_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const unexpected = 'Bir şeyler ters gitti. Tekrar dene.';
const stateChanged = 'Bu arada durum değişti. Ekran yenilendi.';
const reviewQuestion = 'Selin Koç ile deneyimin nasıldı?';
const reason = 'Ne oldu?';
const comment = 'Yorum (isteğe bağlı)';

/// Elif'in Selin'den aldığı yardım; teslim edildi.
final delivered = booking(
  status: BookingStatus.delivered,
  note: 'Vizeden önce integral çalışmak istiyorum.',
  acceptedAt: DateTime(2026, 12, 19, 12, 40),
  deliveredAt: DateTime(2026, 12, 20, 16, 20),
);
final completed = booking(
  status: BookingStatus.completed,
  acceptedAt: DateTime(2026, 12, 19, 12, 40),
  deliveredAt: DateTime(2026, 12, 20, 16, 20),
);
final accepted = booking(status: BookingStatus.accepted);
final reviewed = booking(status: BookingStatus.completed, myReview: myReview);

/// Kerem'in Elif'in isteğine başvurusu.
Booking onRequest({
  BookingStatus status = BookingStatus.requested,
  int price = 20,
}) => booking(
  type: ListingType.request,
  owner: elifOwner,
  applicant: keremPerson,
  title: 'Java ödevinde hata ayıklama',
  price: price,
  status: status,
);

/// Selin'in Elif'in teklifine başvurusu.
Booking onOffer({
  BookingStatus status = BookingStatus.requested,
  int capacity = 1,
}) => booking(
  owner: elifOwner,
  applicant: selinOwner,
  status: status,
  capacity: capacity,
);

void main() {
  late FakeAuthService auth;
  late FakeBookingService bookings;
  late FakeListingService listings;
  late FakeWalletService wallet;
  late FakeEconomyService economy;
  late AppState state;

  setUp(() {
    auth = FakeAuthService(hasSession: true);
    bookings = FakeBookingService();
    listings = FakeListingService();
    wallet = FakeWalletService();
    economy = FakeEconomyService();
  });

  Future<void> open(
    WidgetTester tester,
    Booking booking, {
    bool openReview = false,
    double scale = 1,
  }) async {
    bookings.bookings = [booking];
    state = await pumpApp(
      tester,
      auth,
      bookings: bookings,
      listings: listings,
      wallet: wallet,
      economy: economy,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => BookingDetailScreen(
        services: services,
        state: state,
        bookingId: 'a',
        openReview: openReview,
        now: () => DateTime(2026, 12, 20, 16, 30),
      ),
    );
    bookings.calls.clear();
    wallet.calls.clear();
  }

  Finder texts(String text) => find.text(text);

  /// Ekranın altındaki düğmelerin adları.
  List<String> buttons(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(TextButton), matching: find.byType(Text)),
    ))
      text.data!,
  ];

  Future<void> confirm(WidgetTester tester, String action, String label) async {
    await tapAndSettle(tester, button(action));
    await tapAndSettle(tester, button(label).last);
  }

  Finder star(int rating) => find.byTooltip('$rating yıldız');

  group('içerik', () {
    testWidgets('kabul 9: teslim edilen işi alıcı bütün ayrıntısıyla görür', (
      tester,
    ) async {
      await open(tester, delivered);
      for (final text in [
        'Rezervasyon',
        'Onayını bekliyor',
        'Selin Koç işi tamamladığını bildirdi. 22 Ara 16.20 tarihine kadar '
            'yanıt vermezsen iş kendiliğinden tamamlanır.',
        'Calculus 1-2 eğitimi veriyorum',
        'Teklif · 30 kredi emanette',
        'Selin Koç',
        'Başvuru notu',
        'Vizeden önce integral çalışmak istiyorum.',
        'Adımlar',
        ...['Başvuru', 'Kabul', 'İş tamamlandı', 'Sonuç'],
        ...['18 Ara', 'Dün', 'Bugün 16.20'],
      ]) {
        expect(texts(text), findsOneWidget, reason: text);
      }
      expect(richText('\uFFFC 4,8 (12) · Matematik, 4. sınıf'), findsOneWidget);
      expect(tester.widget<CreditCircle>(find.byType(CreditCircle)).text, '30');
      expect(find.byIcon(Icons.check_circle), findsNWidgets(3));
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
      expect(buttons(tester), ['İtiraz et', 'Yardımı aldım']);
      expect(find.textContaining('Tamamlanınca'), findsNothing);
      expect(texts('İtiraz nedeni'), findsNothing);
    });

    testWidgets('otomatik tamamlama süresi ayardan okunur', (tester) async {
      economy.settings['auto_complete_hours'] = 24;
      await open(tester, delivered);
      expect(find.textContaining('21 Ara 16.20 tarihine'), findsOneWidget);
    });

    testWidgets('notu olmayan başvuruda not başlığı yoktur', (tester) async {
      await open(tester, accepted);
      expect(texts('Başvuru notu'), findsNothing);
      expect(texts('Sürüyor'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsNWidgets(3));
    });

    testWidgets('[FR-044 AC7] itiraz nedenini ve gerekçeyi iki taraf görür', (
      tester,
    ) async {
      for (final (owner, applicant) in [
        (selinOwner, elifOwner),
        (elifOwner, selinOwner),
      ]) {
        await open(
          tester,
          booking(
            owner: owner,
            applicant: applicant,
            status: BookingStatus.refunded,
            note: 'Not',
            disputeReason: 'Eksik teslim',
            resolutionNote: 'Yardım yapılmamış.',
          ),
        );
        final order = [
          'Not',
          'İtiraz nedeni',
          'Eksik teslim',
          'Moderatörün gerekçesi',
          'Yardım yapılmamış.',
          'Adımlar',
        ].map((text) => tester.getTopLeft(texts(text)).dy).toList();
        expect(order, [...order]..sort());
        expect(texts('İade edildi'), findsNWidgets(2));
        expect(texts('Sonuç'), findsNothing);
        expect(buttons(tester), isEmpty);
      }
    });

    testWidgets('karar verilmeden gerekçe başlığı yoktur', (tester) async {
      await open(
        tester,
        booking(status: BookingStatus.disputed, disputeReason: 'Eksik teslim'),
      );
      expect(texts('İtiraz inceleniyor'), findsOneWidget);
      expect(texts('Eksik teslim'), findsOneWidget);
      expect(texts('Moderatörün gerekçesi'), findsNothing);
    });

    testWidgets('ilan ve kişi satırları kendi ekranlarını açar', (
      tester,
    ) async {
      await open(tester, delivered);
      await tapAndSettle(tester, texts('Calculus 1-2 eğitimi veriyorum'));
      expect(
        tester
            .widget<ListingDetailScreen>(find.byType(ListingDetailScreen))
            .listingId,
        'listing-a',
      );
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(bookings.calls, ['fetchBooking a']);
      await tapAndSettle(tester, texts('Selin Koç'));
      expect(
        tester.widget<UserProfileScreen>(find.byType(UserProfileScreen)).userId,
        'selin',
      );
    });

    testWidgets('ölçüler ve yazı biçimleri', (tester) async {
      await open(tester, delivered);
      final status = tester.getRect(texts('Onayını bekliyor'));
      final description = tester.getRect(
        find.textContaining('işi tamamladığını bildirdi'),
      );
      expect(status.topLeft, const Offset(16, 56 + 16));
      expect(description.top, status.bottom + 8);

      final circle = tester.getRect(find.byType(CreditCircle));
      final title = tester.getRect(texts('Calculus 1-2 eğitimi veriyorum'));
      final type = tester.getRect(texts('Teklif · 30 kredi emanette'));
      expect(circle.right, 360 - 16);
      expect(circle.center.dy, closeTo((title.top + type.bottom) / 2, 0.6));

      final left = tester.getRect(button('İtiraz et'));
      final right = tester.getRect(button('Yardımı aldım'));
      expect(left.top, right.top);
      expect(left.size, right.size);
      expect(left.height, 48);
      expect((left.left, right.right), (16, 344));
      expect(right.left - left.right, 12);

      for (final (text, size, weight, color) in [
        ('Onayını bekliyor', 22, FontWeight.w700, AppColors.primary),
        ('Adımlar', 16, FontWeight.w700, AppColors.text),
        ('Kabul', 16, FontWeight.w400, AppColors.text),
        ('Sonuç', 16, FontWeight.w400, AppColors.textSecondary),
        ('Dün', 14, FontWeight.w400, AppColors.textSecondary),
      ]) {
        final style = tester.widget<Text>(texts(text)).style!;
        expect(
          (style.fontSize, style.fontWeight, style.color),
          (size, weight, color),
          reason: text,
        );
      }
    });
  });

  group('okuma', () {
    testWidgets('okunamayan rezervasyonda beklenmeyen hata görünür', (
      tester,
    ) async {
      await open(tester, delivered);
      await openScreen(
        tester,
        (services, state) => BookingDetailScreen(
          services: services,
          state: state,
          bookingId: 'baskasinin',
        ),
      );
      expect(texts(unexpected), findsOneWidget);
      expect(button('Tekrar dene'), findsOneWidget);
    });

    testWidgets('ilk hata ekranda, yenileme hatası mesajdadır', (tester) async {
      economy.outages['fetchSettings'] = AppErrorCode.network;
      await open(tester, delivered);
      expect(texts(network), findsOneWidget);
      economy.outages.clear();
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(texts('Onayını bekliyor'), findsOneWidget);

      bookings.failures['fetchBooking'] = AppErrorCode.network;
      await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(texts(network), findsOneWidget);
      expect(texts('Onayını bekliyor'), findsOneWidget);
    });

    testWidgets('eski isteğin geç gelen yanıtı atılır', (tester) async {
      await open(tester, delivered);
      final screen = tester.state<State<BookingDetailScreen>>(
        find.byType(BookingDetailScreen),
      ) as dynamic;
      final slow = bookings.pending['fetchBooking'] = Completer<void>();
      final first = screen.reload() as Future<void>;
      await tester.pump();
      bookings
        ..pending.remove('fetchBooking')
        ..bookings = [completed];
      await (screen.reload() as Future<void>);
      await tester.pumpAndSettle();
      expect(texts('Sonuç'), findsNothing);

      slow.complete();
      await first;
      await tester.pumpAndSettle();
      expect(texts('Sonuç'), findsNothing);
    });

    testWidgets('kontenjan ve süre ayarı yalnız gerektiğinde okunur', (
      tester,
    ) async {
      await open(tester, accepted);
      expect(listings.calls, isEmpty);
      expect(economy.calls, ['fetchSettings'], reason: 'Defter okudu');
    });
  });

  group('kabul', () {
    testWidgets('istek: açıklama, kalan bakiye, onay ve sonuç', (tester) async {
      await open(tester, onRequest());
      expect(texts('Yeni başvuru'), findsOneWidget);
      expect(
        texts(
          'Kerem Tunç yardım etmek istiyor. Kabul edersen bakiyenden 20 kredi '
          'ayrılır ve diğer başvurular reddedilir.',
        ),
        findsOneWidget,
      );
      expect(texts('Kabulden sonra bakiyen 220 kredi'), findsOneWidget);
      expect(
        texts('Henüz değerlendirme yok · Fizik, 2. sınıf'),
        findsOneWidget,
      );
      expect(buttons(tester), ['Reddet', 'Kabul et']);

      bookings.results['accept'] = [onRequest(status: BookingStatus.accepted)];
      await tapAndSettle(tester, button('Kabul et'));
      expect(texts('Başvuru kabul edilsin mi?'), findsOneWidget);
      expect(
        texts('Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir.'),
        findsOneWidget,
      );
      wallet.balance = 220;
      await tapAndSettle(tester, button('Kabul et').last);
      expect(bookings.calls, ['accept a', 'fetchBooking a']);
      expect(texts('Başvuru kabul edildi.'), findsOneWidget);
      expect(texts('Sürüyor'), findsOneWidget);
      expect(texts('İstek · 20 kredi emanette'), findsOneWidget);
      expect(state.balance, 220);
      expect(buttons(tester), ['İtiraz et']);
    });

    testWidgets('teklif: emanet ve kazanç', (tester) async {
      await open(tester, onOffer());
      final request = texts(
        'Selin Koç senden yardım istiyor. 30 kredisi emanette bekliyor.',
      );
      final earning = texts(
        'Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti).',
      );
      expect(
        tester.getTopLeft(earning).dy,
        greaterThan(tester.getBottomLeft(request).dy),
      );
      expect(texts('Teklif · 30 kredi emanette'), findsOneWidget);
      await tapAndSettle(tester, button('Kabul et'));
      expect(texts('30 kredi iş bitene kadar emanette kalır.'), findsOneWidget);
    });

    testWidgets('kabul 12: kontenjan doluysa düğme pasiftir', (tester) async {
      listings.activeCounts = {'listing-a': 1};
      await open(tester, onOffer());
      const full = 'Kontenjanın dolu. Önce süren işlerden biri bitmeli.';
      expect(texts(full), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(isEnabled(tester, button('Kabul et')), isFalse);
      expect(isEnabled(tester, button('Reddet')), isTrue);
      expect(
        tester.getBottomLeft(texts(full)).dy,
        lessThan(tester.getTopLeft(button('Kabul et')).dy),
      );
      final style = tester.widget<RichText>(richText(full).last).text.style!;
      expect((style.fontSize, style.color), (14, AppColors.error));
    });

    testWidgets('kabul 15: bakiye yetmiyorsa düğme pasiftir', (tester) async {
      wallet.balance = 10;
      await open(tester, onRequest());
      expect(
        texts('Bakiyen yetmiyor. 10 kredin var, 20 kredi gerekiyor.'),
        findsOneWidget,
      );
      expect(isEnabled(tester, button('Kabul et')), isFalse);
      expect(find.textContaining('Kabulden sonra bakiyen'), findsNothing);
      expect(texts('İstek'), findsOneWidget);
    });

    testWidgets('kabul 11: başvuran vazgeçtiyse ekran ve bakiye yenilenir', (
      tester,
    ) async {
      await open(tester, onRequest());
      await tapAndSettle(tester, button('Kabul et'));
      bookings
        ..failures['accept'] = AppErrorCode.stateChanged
        ..bookings = [onRequest(status: BookingStatus.cancelled)];
      await tapAndSettle(tester, button('Kabul et').last);
      expect(texts(stateChanged), findsOneWidget);
      expect(texts('İptal edildi'), findsNWidgets(2));
      expect(buttons(tester), isEmpty);
      expect(wallet.calls, ['fetchBalance']);
      expect(texts('Başvuru kabul edildi.'), findsNothing);
    });

    testWidgets('sunucu dolu ya da yetersiz bulursa pasif metin görünür', (
      tester,
    ) async {
      await open(tester, onOffer());
      bookings.failures['accept'] = AppErrorCode.capacityFull;
      listings.activeCounts = {'listing-a': 1};
      await confirm(tester, 'Kabul et', 'Kabul et');
      expect(find.textContaining('Kontenjanın dolu.'), findsOneWidget);
      expect(texts(unexpected), findsNothing);
      expect(isEnabled(tester, button('Kabul et')), isFalse);

      listings.activeCounts = {};
      await open(tester, onRequest());
      bookings.failures['accept'] = AppErrorCode.insufficientBalance;
      wallet.balance = 5;
      await confirm(tester, 'Kabul et', 'Kabul et');
      expect(find.textContaining('5 kredin var, 20 kredi'), findsOneWidget);
      expect(texts(unexpected), findsNothing);
      expect(isEnabled(tester, button('Kabul et')), isFalse);
    });

    testWidgets('engel bu arada kalktıysa hata mesajı görünür', (tester) async {
      await open(tester, onOffer());
      bookings.failures['accept'] = AppErrorCode.capacityFull;
      await confirm(tester, 'Kabul et', 'Kabul et');
      expect(texts(unexpected), findsOneWidget);
      expect(isEnabled(tester, button('Kabul et')), isTrue);
    });
  });

  group('işlemler', () {
    final cases = [
      (
        name: 'reddet',
        before: onOffer(),
        after: onOffer(status: BookingStatus.rejected),
        action: 'Reddet',
        question: 'Başvuru reddedilsin mi?',
        confirmLabel: 'Reddet',
        call: 'reject',
        success: 'Başvuru reddedildi.',
        status: 'Reddedildi',
      ),
      (
        name: 'vazgeç',
        before: booking(),
        after: booking(status: BookingStatus.cancelled),
        action: 'Başvurudan vazgeç',
        question: 'Başvurudan vazgeçilsin mi?',
        confirmLabel: 'Vazgeç',
        call: 'cancel',
        success: 'Başvurundan vazgeçtin.',
        status: 'İptal edildi',
      ),
      (
        name: 'iptal et',
        before: onOffer(status: BookingStatus.accepted),
        after: onOffer(status: BookingStatus.cancelled),
        action: 'İşi iptal et',
        question: 'İş iptal edilsin mi?',
        confirmLabel: 'İşi iptal et',
        call: 'cancel',
        success: 'İş iptal edildi.',
        status: 'İptal edildi',
      ),
      (
        name: 'tamamlandı',
        before: onOffer(status: BookingStatus.accepted),
        after: onOffer(status: BookingStatus.delivered),
        action: 'Tamamlandı',
        question: 'İşi tamamladığını bildiriyor musun?',
        confirmLabel: 'Tamamlandı',
        call: 'markDelivered',
        success: 'Karşı tarafın onayı bekleniyor.',
        status: 'Onay bekleniyor',
      ),
    ];
    for (final row in cases) {
      testWidgets('${row.name}: onay sorar, sonucu ve yeni durumu gösterir', (
        tester,
      ) async {
        await open(tester, row.before);
        await tapAndSettle(tester, button(row.action));
        expect(texts(row.question), findsOneWidget);
        await tapAndSettle(tester, button('Geri dön'));
        expect(bookings.calls, isEmpty);

        bookings.results[row.call] = [row.after];
        wallet.balance = 270;
        await confirm(tester, row.action, row.confirmLabel);
        expect(bookings.calls, ['${row.call} a', 'fetchBooking a']);
        expect(texts(row.success), findsOneWidget);
        expect(texts(row.status), findsWidgets);
        expect(state.balance, 270);
      });

      testWidgets('${row.name}: durum değiştiyse ekran yenilenir', (
        tester,
      ) async {
        await open(tester, row.before);
        bookings
          ..failures[row.call] = AppErrorCode.stateChanged
          ..bookings = [
            booking(owner: elifOwner, status: BookingStatus.disputed),
          ];
        await confirm(tester, row.action, row.confirmLabel);
        expect(texts(stateChanged), findsOneWidget);
        expect(texts('İtiraz inceleniyor'), findsOneWidget);
        expect(texts(row.success), findsNothing);
      });
    }

    testWidgets('kabul 13: [Kabul et] ve [Tamamlandı] [Geri dön] ile '
        'gönderilmez', (tester) async {
      for (final (current, action) in [
        (onRequest(), 'Kabul et'),
        (onOffer(status: BookingStatus.accepted), 'Tamamlandı'),
      ]) {
        await open(tester, current);
        await tapAndSettle(tester, button(action));
        await tapAndSettle(tester, button('Geri dön'));
        expect(bookings.calls, isEmpty);
        expect(button(action), findsOneWidget);
      }
    });

    testWidgets('işlem sürerken düğmeler çalışmaz, yenisi gelene kadar da '
        'açılmaz', (tester) async {
      await open(tester, onRequest());
      final sending = bookings.pending['reject'] = Completer<void>();
      final reading = bookings.pending['fetchBooking'] = Completer<void>();
      bookings.results['reject'] = [onRequest(status: BookingStatus.rejected)];
      await tapAndSettle(tester, button('Reddet'));
      await tester.tap(button('Reddet').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      void expectDisabled() {
        expect(isEnabled(tester, button('Kabul et')), isFalse);
        expect(isEnabled(tester, button('Reddet')), isFalse);
        expect(
          tester
              .widget<SecondaryButton>(
                find.widgetWithText(SecondaryButton, 'Reddet'),
              )
              .loading,
          isTrue,
        );
        expect(
          tester
              .widget<PrimaryButton>(
                find.widgetWithText(PrimaryButton, 'Kabul et'),
              )
              .loading,
          isFalse,
        );
      }

      expectDisabled();
      sending.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(texts('Başvuru reddedildi.'), findsOneWidget);
      expectDisabled();
      reading.complete();
      await tester.pumpAndSettle();
      expect(texts('Reddedildi'), findsNWidgets(2));
      expect(bookings.calls, ['reject a', 'fetchBooking a']);
    });

    testWidgets('bağlantı hatası mesajdadır, işlem yeniden denenir', (
      tester,
    ) async {
      await open(tester, booking());
      bookings.failures['cancel'] = AppErrorCode.network;
      await confirm(tester, 'Başvurudan vazgeç', 'Vazgeç');
      expect(texts(network), findsOneWidget);
      expect(isEnabled(tester, button('Başvurudan vazgeç')), isTrue);
    });

    testWidgets('askıda giriş ekranı açılır, başka hata görünmez', (
      tester,
    ) async {
      await open(tester, booking());
      bookings.onSuspended = auth.onAccountSuspended;
      bookings.failures['cancel'] = AppErrorCode.accountSuspended;
      await confirm(tester, 'Başvurudan vazgeç', 'Vazgeç');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('[Yardımı aldım]', () {
    testWidgets('kabul 14 ve 10: kesintiyi sorar, ardından değerlendirme '
        'penceresi açılır', (tester) async {
      await open(tester, delivered);
      await tapAndSettle(tester, button('Yardımı aldım'));
      expect(texts('Yardımı aldığını onaylıyor musun?'), findsOneWidget);
      expect(
        texts(
          'Yardım edene 27 kredi geçer, 3 kredi kesilir. İşlem geri alınamaz.',
        ),
        findsOneWidget,
      );
      bookings.results['confirmReceived'] = [completed];
      await tapAndSettle(tester, button('Yardımı aldım').last);
      expect(bookings.calls, ['confirmReceived a', 'fetchBooking a']);
      // Sonuç pencerenin içindedir; alttaki mesajı pencere örterdi.
      expect(find.byType(SnackBar), findsNothing);
      final result = tester.getRect(texts('Kredi aktarıldı.'));
      final question = tester.getRect(texts(reviewQuestion));
      expect(result.left, question.left);
      expect(result.bottom, lessThan(question.top));
      final style = tester.widget<Text>(texts('Kredi aktarıldı.')).style!;
      expect((style.fontSize, style.color), (16, AppColors.text));
      expect(isEnabled(tester, button('Gönder')), isFalse);

      await tester.tap(star(4));
      await tester.pump();
      expect(isEnabled(tester, button('Gönder')), isTrue);
      await tapAndSettle(tester, button('Sonra'));
      expect(texts(reviewQuestion), findsNothing);
      expect(buttons(tester), ['Değerlendir']);
      expect(bookings.calls, hasLength(2));

      await tapAndSettle(tester, button('Değerlendir'));
      expect(texts(reviewQuestion), findsOneWidget);
      expect(texts('Kredi aktarıldı.'), findsNothing);
    });

    testWidgets('onaylanamazsa değerlendirme penceresi açılmaz', (
      tester,
    ) async {
      await open(tester, delivered);
      bookings
        ..failures['confirmReceived'] = AppErrorCode.stateChanged
        ..bookings = [completed];
      await confirm(tester, 'Yardımı aldım', 'Yardımı aldım');
      expect(texts(stateChanged), findsOneWidget);
      expect(texts('Kredi aktarıldı.'), findsNothing);
      expect(texts(reviewQuestion), findsNothing);
      expect(button('Değerlendir'), findsOneWidget);
    });
  });

  group('değerlendirme', () {
    testWidgets('yıldızlar ve gönderim', (tester) async {
      await open(tester, completed);
      expect(buttons(tester), ['Değerlendir']);
      expect(find.byType(PrimaryButton), findsOneWidget);
      await tapAndSettle(tester, button('Değerlendir'));
      expect(find.byIcon(Icons.star_border), findsNWidgets(5));
      for (var rating = 1; rating <= 5; rating++) {
        expect(tester.getSize(star(rating)), const Size(48, 48));
      }
      final icon = tester.widget<Icon>(find.byIcon(Icons.star_border).first);
      expect(icon.color, AppColors.primary);
      expect(tester.getSize(find.byWidget(icon)), const Size(38, 38));

      await tester.tap(star(5));
      await tester.pump();
      await tester.tap(star(3));
      await tester.pump();
      expect(find.byIcon(Icons.star_border), findsNWidgets(2));

      bookings.results['addReview'] = [reviewed];
      await tester.enterText(field(comment), '  Çok iyi anlattı. ');
      await tapAndSettle(tester, button('Gönder'));
      expect(bookings.calls, [
        'addReview a|selin|3|Çok iyi anlattı.',
        'fetchBooking a',
      ]);
      expect(texts('Değerlendirmen gönderildi.'), findsOneWidget);
      expect(texts(reviewQuestion), findsNothing);
      expect(buttons(tester), isEmpty);
    });

    testWidgets('yorum boş bırakılabilir ve en çok 500 karakterdir', (
      tester,
    ) async {
      await open(tester, completed);
      await tapAndSettle(tester, button('Değerlendir'));
      expect(texts('0/500'), findsOneWidget);
      for (final length in [500, 501]) {
        await tester.enterText(field(comment), 'a' * length);
      }
      expect(textOf(tester, comment).length, 500);
      await tester.enterText(field(comment), '');
      await tester.tap(star(1));
      await tapAndSettle(tester, button('Gönder'));
      expect(bookings.calls.first, 'addReview a|selin|1|');
    });

    testWidgets('kabul 7 ve 16: ikinci değerlendirmede pencere kapanır', (
      tester,
    ) async {
      await open(tester, completed);
      await tapAndSettle(tester, button('Değerlendir'));
      await tester.tap(star(5));
      bookings
        ..failures['addReview'] = AppErrorCode.alreadyExists
        ..bookings = [reviewed];
      wallet.balance = 200;
      await tapAndSettle(tester, button('Gönder'));
      expect(texts(reviewQuestion), findsNothing);
      expect(texts(stateChanged), findsOneWidget);
      expect(bookings.calls, hasLength(2));
      expect(state.balance, 200);
      expect(buttons(tester), isEmpty);
    });

    testWidgets('bağlantı hatası pencerede kalır, seçim ve yorum korunur', (
      tester,
    ) async {
      await open(tester, completed);
      await tapAndSettle(tester, button('Değerlendir'));
      await tester.tap(star(2));
      await tester.enterText(field(comment), 'Fena değil');
      bookings.failures['addReview'] = AppErrorCode.network;
      await tapAndSettle(tester, button('Gönder'));
      expect(texts(network), findsOneWidget);
      expect(find.byIcon(Icons.star), findsNWidgets(2 + 1));
      expect(textOf(tester, comment), 'Fena değil');
      expect(bookings.calls, hasLength(1));

      await tapAndSettle(tester, button('Gönder'));
      expect(texts('Değerlendirmen gönderildi.'), findsOneWidget);
    });

    testWidgets('kabul 8: yalnız tamamlanmış ve değerlendirilmemiş işte '
        'kendiliğinden açılır', (tester) async {
      for (final (current, opens) in [
        (completed, true),
        (delivered, false),
        (reviewed, false),
        (booking(status: BookingStatus.refunded), false),
      ]) {
        await open(tester, current, openReview: true);
        expect(
          texts(reviewQuestion),
          opens ? findsOneWidget : findsNothing,
          reason: current.status.name,
        );
        expect(texts('Kredi aktarıldı.'), findsNothing);
        if (opens) await tapAndSettle(tester, button('Sonra'));
      }
      expect(button('Değerlendir'), findsNothing);
    });

    testWidgets('ilk okuma başarısızsa yeniden denenince açılır; yenilemede '
        'bir daha açılmaz', (tester) async {
      bookings.failures['fetchBooking'] = AppErrorCode.network;
      await open(tester, completed, openReview: true);
      expect(texts(reviewQuestion), findsNothing);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(texts(reviewQuestion), findsOneWidget);
      await tapAndSettle(tester, button('Sonra'));

      await tester.drag(find.byType(Scrollable).last, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(bookings.calls, hasLength(greaterThan(1)));
      expect(texts(reviewQuestion), findsNothing);
    });

    testWidgets('ekran okuyucu yıldızın adını ve seçimini söyler', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await open(tester, completed, openReview: true);
      await tester.tap(star(4));
      await tester.pumpAndSettle();
      for (var rating = 1; rating <= 5; rating++) {
        expect(
          tester.getSemantics(star(rating)),
          matchesSemantics(
            tooltip: '$rating yıldız',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasSelectedState: true,
            isSelected: rating == 4,
            isInMutuallyExclusiveGroup: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
          reason: '$rating',
        );
      }
      semantics.dispose();
    });
  });

  group('itiraz', () {
    Future<void> openSheet(WidgetTester tester) async {
      await open(tester, accepted);
      expect(find.byType(SecondaryButton), findsOneWidget);
      await tapAndSettle(tester, button('İtiraz et'));
    }

    testWidgets('metin, gönderim ve sonuç', (tester) async {
      await openSheet(tester);
      expect(
        richText(
          'Karar verilene kadar 30 kredi emanette kalır. Kararı veren '
          'moderatör, bu kişiyle sohbetinin tamamını okuyabilir.',
        ),
        findsOneWidget,
      );
      bookings.results['openDispute'] = [
        booking(status: BookingStatus.disputed, disputeReason: 'Gelmedi'),
      ];
      await tester.enterText(field(reason), ' Gelmedi ');
      await tapAndSettle(tester, button('İtirazı gönder'));
      expect(bookings.calls, ['openDispute a|Gelmedi', 'fetchBooking a']);
      expect(texts('İtirazın alındı.'), findsOneWidget);
      expect(texts('İtiraz inceleniyor'), findsOneWidget);
      expect(texts('Gelmedi'), findsOneWidget);
      expect(texts(reason), findsNothing);
      expect(buttons(tester), isEmpty);
    });

    testWidgets('[FR-044 AC5] neden boş ya da 500 karakterden uzun olamaz', (
      tester,
    ) async {
      await openSheet(tester);
      expect(texts('0/500'), findsOneWidget);
      for (final empty in ['', '   ']) {
        await tester.enterText(field(reason), empty);
        await tapAndSettle(tester, button('İtirazı gönder'));
        expect(texts('Ne olduğunu yaz.'), findsOneWidget);
        expect(bookings.calls, isEmpty);
      }
      for (final length in [500, 501]) {
        await tester.enterText(field(reason), 'a' * length);
      }
      expect(textOf(tester, reason).length, 500);
      await tapAndSettle(tester, button('İtirazı gönder'));
      expect(texts('Ne olduğunu yaz.'), findsNothing);
      expect(bookings.calls.first, 'openDispute a|${'a' * 500}');
    });

    testWidgets('kabul 16: durum değiştiyse pencere kapanır', (tester) async {
      await openSheet(tester);
      await tester.enterText(field(reason), 'Gelmedi');
      bookings
        ..failures['openDispute'] = AppErrorCode.stateChanged
        ..bookings = [booking(status: BookingStatus.cancelled)];
      wallet.balance = 270;
      await tapAndSettle(tester, button('İtirazı gönder'));
      expect(texts(reason), findsNothing);
      expect(texts(stateChanged), findsOneWidget);
      expect(texts('İptal edildi'), findsNWidgets(2));
      expect(state.balance, 270);
    });

    testWidgets('bağlantı hatası pencerede kalır, neden korunur', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.enterText(field(reason), 'Gelmedi');
      bookings.failures['openDispute'] = AppErrorCode.network;
      await tapAndSettle(tester, button('İtirazı gönder'));
      expect(texts(network), findsOneWidget);
      expect(textOf(tester, reason), 'Gelmedi');
      expect(bookings.calls, hasLength(1));
      await tapAndSettle(tester, button('İtirazı gönder'));
      expect(texts('İtirazın alındı.'), findsOneWidget);
    });

    for (final closed in [true, false]) {
      testWidgets('gönderirken pencere kapatılırsa ekran açık kalır; yanıt '
          '${closed ? 'kapandıktan sonra' : 'kapanırken'} gelir', (
        tester,
      ) async {
        await openSheet(tester);
        await tester.enterText(field(reason), 'Gelmedi');
        await tester.pumpAndSettle();
        final sending = bookings.pending['openDispute'] = Completer<void>();
        await tester.tap(button('İtirazı gönder'));
        await tester.pump();
        await tester.tapAt(const Offset(180, 20));
        await tester.pump();
        if (closed) {
          await tester.pump(const Duration(seconds: 1));
          // İstek sürerken ikinci bir işlem başlatılamaz.
          expect(isEnabled(tester, button('İtiraz et')), isFalse);
        }
        sending.complete();
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailScreen), findsOneWidget);
        expect(texts('İtirazın alındı.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('%130 yazı boyutu', () {
    const long =
        'Bitirme projesi için mobil uygulama desteği veriyorum, her '
        'gün';

    testWidgets('sığmayan iki düğme sırası korunarak alt alta geçer', (
      tester,
    ) async {
      await open(tester, delivered, scale: 1.3);
      expectNoClippedText(tester);
      final first = tester.getRect(button('İtiraz et'));
      final second = tester.getRect(button('Yardımı aldım'));
      expect(second.top, first.bottom + 8);
      expect((first.left, first.right), (16, 344));
      expect((second.left, second.right), (16, 344));
    });

    testWidgets('sığan iki düğme yan yana kalır', (tester) async {
      await open(tester, onOffer(), scale: 1.3);
      expect(
        tester.getRect(button('Reddet')).top,
        tester.getRect(button('Kabul et')).top,
      );
    });

    testWidgets('en uzun içerik ve pencereler taşmaz', (tester) async {
      await open(
        tester,
        booking(
          title: long,
          price: 2147483647,
          status: BookingStatus.accepted,
          note: 'Uzun not ' * 50,
        ),
        scale: 1.3,
      );
      expectNoClippedText(tester);
      await tapAndSettle(tester, button('İtiraz et'));
      expectNoClippedText(tester);

      await open(tester, completed, openReview: true, scale: 1.3);
      expectNoClippedText(tester);
    });
  });
}
