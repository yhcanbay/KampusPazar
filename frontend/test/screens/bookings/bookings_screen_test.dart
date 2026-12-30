import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/bookings/bookings_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_listing_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const reviewQuestion = 'Selin Koç ile deneyimin nasıldı?';

void main() {
  late FakeBookingService bookings;
  late AppState state;

  /// Elif'in tarafı olduğu dört iş; ikisinde sıra ondadır.
  final delivered = booking(
    status: BookingStatus.delivered,
    acceptedAt: DateTime(2026, 12, 19, 12, 40),
    deliveredAt: DateTime(2026, 12, 20, 14, 20),
    statusChangedAt: DateTime(2026, 12, 20, 14, 20),
  );
  final requested = booking(
    id: 'b',
    type: ListingType.request,
    owner: elifOwner,
    applicant: keremPerson,
    title: 'Java ödevinde hata ayıklama',
    price: 20,
    statusChangedAt: DateTime(2026, 12, 19, 13, 5),
  );
  final accepted = booking(
    id: 'c',
    title: 'Fizik laboratuvarı',
    status: BookingStatus.accepted,
    price: 15,
    statusChangedAt: DateTime(2026, 12, 18, 9),
  );
  final disputed = booking(
    id: 'd',
    title: 'Excel ile tablo',
    status: BookingStatus.disputed,
    price: 5,
    statusChangedAt: DateTime(2026, 12, 17, 9),
  );
  final completed = booking(
    status: BookingStatus.completed,
    statusChangedAt: DateTime(2026, 12, 20, 14, 20),
  );

  setUp(() => bookings = FakeBookingService());

  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    bool past = false,
  }) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      bookings: bookings,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => BookingsScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
    if (!past) return;
    await tester.tap(find.text('Geçmiş'));
    await tester.pumpAndSettle();
  }

  /// Listedeki bütün metinler, yukarıdan aşağıya.
  List<String> rowTexts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(Text),
      ),
    ))
      text.data ?? text.textSpan!.toPlainText(),
  ];

  /// [text] içinde [part] bölümünün çizildiği biçim.
  TextStyle styleOf(WidgetTester tester, String text, String part) {
    late TextStyle style;
    void visit(InlineSpan span, TextStyle parent) {
      if (span is! TextSpan) return;
      final merged = parent.merge(span.style);
      if (span.text == part) style = merged;
      for (final child in span.children ?? const <InlineSpan>[]) {
        visit(child, merged);
      }
    }

    visit(
      tester
          .widget<RichText>(
            find.descendant(
              of: richText(text).first,
              matching: find.byType(RichText),
              matchRoot: true,
            ),
          )
          .text,
      const TextStyle(),
    );
    return style;
  }

  group('Süren', () {
    testWidgets('işler sırasına göre iki bölümdedir', (tester) async {
      bookings.bookings = [accepted, delivered, disputed, requested];
      await open(tester);

      expect(find.text('Rezervasyonlarım'), findsOneWidget);
      expect(rowTexts(tester), [
        'Sıra sende',
        'Bugün\n14.20',
        'Calculus 1-2 eğitimi veriyorum',
        'Selin Koç · Yardım alıyorsun',
        'Onayını bekliyor',
        '30',
        'Dün',
        'Java ödevinde hata ayıklama',
        'Kerem Tunç · Yardım alıyorsun',
        'Yeni başvuru',
        '20',
        'Karşı taraf bekleniyor',
        '18 Ara',
        'Fizik laboratuvarı',
        'Selin Koç · Yardım alıyorsun',
        'Sürüyor',
        '15',
        '17 Ara',
        'Excel ile tablo',
        'Selin Koç · Yardım alıyorsun',
        'İtiraz inceleniyor',
        '5',
      ]);
      // Çizgi yalnız bölümün içindeki satırların arasındadır.
      expect(
        tester
            .widgetList<ListItem>(find.byType(ListItem))
            .map((item) => item.divider),
        [false, true, false, true],
      );
    });

    testWidgets('durum adı sıra kullanıcıdaysa kalındır', (tester) async {
      bookings.bookings = [delivered, accepted];
      await open(tester);
      final mine = styleOf(tester, 'Onayını bekliyor', 'Onayını bekliyor');
      expect(mine.fontWeight, FontWeight.w700);
      expect(mine.color, AppColors.text);
      expect(mine.fontSize, 15);
      final theirs = styleOf(tester, 'Sürüyor', 'Sürüyor');
      expect(theirs.fontWeight, FontWeight.w400);
      expect(theirs.color, AppColors.textSecondary);
    });

    testWidgets('boş bölümün başlığı yoktur', (tester) async {
      bookings.bookings = [delivered];
      await open(tester);
      expect(find.text('Sıra sende'), findsOneWidget);
      expect(find.text('Karşı taraf bekleniyor'), findsNothing);

      bookings.bookings = [accepted];
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Sıra sende'), findsNothing);
      expect(find.text('Karşı taraf bekleniyor'), findsOneWidget);
    });

    testWidgets('45 iş birden yüklenir', (tester) async {
      bookings.bookings = [
        for (var i = 0; i < 45; i++)
          booking(id: '$i', title: 'İş $i', status: BookingStatus.accepted),
      ];
      await open(tester);
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, -9000),
        9000,
      );
      await tester.pumpAndSettle();
      expect(find.text('İş 44'), findsOneWidget);
      expect(bookings.calls, ['fetchOngoing']);
    });

    testWidgets('boşsa ilanlara gidilir', (tester) async {
      bookings.bookings = [completed];
      await open(tester);
      expect(find.text('Süren bir işin yok.'), findsOneWidget);
      expect(find.byIcon(Icons.handshake_outlined), findsOneWidget);
      await tester.tap(button('İlanlara göz at'));
      expect(state.selectedTab, AppState.listingsTab);
      await tester.pumpAndSettle();
    });

    testWidgets('satır detayı açar', (tester) async {
      bookings.bookings = [delivered];
      await open(tester);
      await tester.tap(find.text('Calculus 1-2 eğitimi veriyorum'));
      await tester.pumpAndSettle();
      final detail = tester.widget<BookingDetailScreen>(
        find.byType(BookingDetailScreen),
      );
      expect((detail.bookingId, detail.openReview), ('a', false));
    });

    testWidgets('detaydan dönünce yenilenir', (tester) async {
      bookings.bookings = [delivered];
      await open(tester);
      await tester.tap(find.text('Calculus 1-2 eğitimi veriyorum'));
      await tester.pumpAndSettle();
      bookings.bookings = [disputed];
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('İtiraz inceleniyor'), findsOneWidget);
      expect(find.text('Onayını bekliyor'), findsNothing);
    });

    testWidgets('ilk yükleme hatası ekrandadır, yeniden denenir', (
      tester,
    ) async {
      bookings
        ..bookings = [delivered]
        ..failures['fetchOngoing'] = AppErrorCode.network;
      await open(tester);
      expect(find.text(network), findsOneWidget);
      expect(find.text('Geçmiş'), findsOneWidget);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Onayını bekliyor'), findsOneWidget);
    });
  });

  group('Geçmiş', () {
    testWidgets('durum adları ve değerlendirilmemiş iş', (tester) async {
      bookings.bookings = [
        completed,
        booking(
          id: 'b',
          title: 'Fizik laboratuvarı',
          status: BookingStatus.completed,
          myReview: myReview,
        ),
        booking(id: 'c', title: 'Excel', status: BookingStatus.rejected),
        delivered,
      ];
      await open(tester, past: true);
      expect(rowTexts(tester).where((text) => text.contains('edildi')), [
        'Reddedildi',
      ]);
      expect(richText('Tamamlandı · Değerlendir'), findsOneWidget);
      expect(richText('Tamamlandı'), findsOneWidget);
      expect(find.text('Sıra sende'), findsNothing);

      final link = styleOf(tester, 'Tamamlandı · Değerlendir', 'Değerlendir');
      expect(link.fontWeight, FontWeight.w700);
      final name = styleOf(tester, 'Tamamlandı · Değerlendir', 'Tamamlandı');
      expect(name.fontWeight, FontWeight.w400);
      expect(name.color, AppColors.textSecondary);
    });

    testWidgets('kabul 17: "Değerlendir" yazan satır pencereyi de açar', (
      tester,
    ) async {
      bookings.bookings = [
        completed,
        booking(
          id: 'b',
          title: 'Fizik laboratuvarı',
          status: BookingStatus.completed,
          myReview: myReview,
        ),
      ];
      await open(tester, past: true);
      await tester.tap(find.text('Calculus 1-2 eğitimi veriyorum'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailScreen), findsOneWidget);
      expect(find.text(reviewQuestion), findsOneWidget);

      await tester.tap(button('Sonra'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fizik laboratuvarı'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailScreen), findsOneWidget);
      expect(find.text(reviewQuestion), findsNothing);
    });

    testWidgets('45 iş 20, 20 ve 5 satır olarak yüklenir', (tester) async {
      bookings.bookings = [
        for (var i = 0; i < 45; i++)
          booking(id: '$i', title: 'İş $i', status: BookingStatus.cancelled),
      ];
      await open(tester, past: true);
      for (var i = 0; i < 3; i++) {
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, -5000),
          9000,
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('İş 44'), findsOneWidget);
      expect(bookings.calls, [
        'fetchOngoing',
        'fetchPast 0',
        'fetchPast 20',
        'fetchPast 40',
      ]);
    });

    testWidgets('boş durumda düğme yoktur', (tester) async {
      bookings.bookings = [delivered];
      await open(tester, past: true);
      expect(find.text('Henüz biten bir işin yok.'), findsOneWidget);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('Süren görünümüne dönünce süren işler yeniden okunur', (
      tester,
    ) async {
      bookings.bookings = [delivered, completed];
      await open(tester, past: true);
      bookings.calls.clear();
      await tester.tap(find.text('Süren'));
      await tester.pumpAndSettle();
      expect(bookings.calls, ['fetchOngoing']);
      expect(find.text('Onayını bekliyor'), findsOneWidget);
    });
  });

  testWidgets('üçüncü sekmedir ve seçilince yenilenir', (tester) async {
    bookings.bookings = [delivered];
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      bookings: bookings,
    );
    expect(bookings.calls, isEmpty);
    state.selectTab(AppState.bookingsTab);
    await tester.pumpAndSettle();
    expect(find.byType(BookingsScreen), findsOneWidget);
    expect(find.text('Onayını bekliyor'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );

    state.selectTab(0);
    await tester.pumpAndSettle();
    state.selectTab(AppState.bookingsTab);
    await tester.pumpAndSettle();
    expect(bookings.calls, ['fetchOngoing', 'fetchOngoing']);
  });

  testWidgets('ölçüler ve hizalama', (tester) async {
    bookings.bookings = [delivered, accepted];
    await open(tester);

    final first = tester.getRect(find.text('Süren'));
    final second = tester.getRect(find.text('Geçmiş'));
    expect(first.center.dx, closeTo(20 + 320 / 4, 1));
    expect(second.center.dx, closeTo(20 + 320 * 3 / 4, 1));

    const contentLeft = 72 + 16;
    final heading = tester.getRect(find.text('Sıra sende'));
    final title = tester.getRect(find.text('Calculus 1-2 eğitimi veriyorum'));
    expect(heading.left, contentLeft);
    expect(title.left, contentLeft);
    expect(title.top, heading.bottom + 12);

    final item = tester.getRect(find.byType(ListItem).first);
    final next = tester.getRect(find.text('Karşı taraf bekleniyor'));
    expect(next.top, item.bottom + 16);
    expect(tester.getRect(find.byType(CreditCircle).first).right, 360 - 20);
    final style = tester.widget<Text>(find.text('Sıra sende')).style!;
    expect(
      (style.fontSize, style.fontWeight, style.color),
      (16, FontWeight.w700, AppColors.text),
    );
  });

  for (final past in [false, true]) {
    testWidgets('%130 yazı boyutunda ${past ? 'Geçmiş' : 'Süren'} kesilmez', (
      tester,
    ) async {
      const title =
          'Bitirme projesi için mobil uygulama desteği veriyorum, sınırsız';
      bookings.bookings = [
        for (final (index, status) in BookingStatus.values.indexed)
          booking(
            id: '$index',
            title: title,
            status: status,
            price: 2147483647,
          ),
      ];
      await open(tester, scale: 1.3, past: past);
      expectNoClippedText(tester);
    });
  }
}
