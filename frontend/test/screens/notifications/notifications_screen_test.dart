import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/app_notification.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/chat/chat_screen.dart';
import 'package:kampusmentor/screens/games/games_screen.dart';
import 'package:kampusmentor/screens/notifications/notifications_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/list_item.dart';
import 'package:kampusmentor/widgets/notification_bell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_chat_service.dart';
import '../../support/fake_notification_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const markAll = 'Hepsini okundu işaretle';

void main() {
  late FakeNotificationService notifications;
  late FakeChatService chat;
  late FakeBookingService bookings;
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    notifications = FakeNotificationService()
      ..stored = [
        messageNotification(),
        notification('n-accepted', 'booking_accepted', read: true),
      ];
    chat = FakeChatService()..stored = messages(2);
    bookings = FakeBookingService()
      ..bookings = [booking(id: 'b1', status: BookingStatus.accepted)];
  });

  Future<void> openShell(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      notifications: notifications,
      chat: chat,
      bookings: bookings,
      scale: scale,
    );
  }

  /// Ekranı sabit saatle açar.
  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await openShell(tester, scale: scale);
    notifications.calls.clear();
    await openScreen(
      tester,
      (services, state) => NotificationsScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  final markAllButton = find.widgetWithIcon(IconButton, Icons.done_all);

  bool canMarkAll(WidgetTester tester) =>
      tester.widget<IconButton>(markAllButton).onPressed != null;

  Color? markAllColor(WidgetTester tester) =>
      IconTheme.of(tester.element(find.byIcon(Icons.done_all))).color;

  bool isRead(WidgetTester tester, String title) {
    final style = tester.widget<Text>(find.text(title)).style!;
    expect(
      style.fontWeight,
      style.color == AppColors.text ? FontWeight.w400 : FontWeight.w700,
    );
    return style.color == AppColors.text;
  }

  testWidgets('SCR-022 örnek veri: tarih, başlık, alt satır', (tester) async {
    await open(tester);
    expect(find.text('Bildirimler'), findsOneWidget);
    expect(find.text('Bugün\n14.30'), findsOneWidget);
    expect(find.text('Bugün\n12.10'), findsOneWidget);
    expect(find.text('Selin Koç'), findsOneWidget);
    expect(find.text('Calculus 1-2 eğitimi veriyorum'), findsOneWidget);
    expect(isRead(tester, 'Yeni mesaj'), isFalse);
    expect(isRead(tester, 'Başvurun kabul edildi'), isTrue);

    // Okunmuş ve okunmamış satırın ölçüleri aynıdır.
    final [first, second] = [
      for (final item in find.byType(ListItem).evaluate())
        tester.getSize(find.byWidget(item.widget)),
    ];
    expect(first.height, second.height);
    expect(
      tester.getTopLeft(find.text('Selin Koç')).dy -
          tester.getBottomLeft(find.text('Yeni mesaj')).dy,
      2,
    );
  });

  testWidgets('boş liste', (tester) async {
    notifications.stored = [];
    await open(tester);
    expect(find.text('Henüz bildirimin yok.'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
    expect(canMarkAll(tester), isFalse);
    // Pasif simge soluktur.
    expect(markAllColor(tester), AppColors.primary.withValues(alpha: 0.4));
  });

  group('[8] türler', () {
    const title = 'Calculus 1-2 eğitimi veriyorum';
    const applicant = 'Elif Aydın, Calculus 1-2 eğitimi veriyorum';
    const booking = {'booking_id': 'b1'};
    for (final (type, payload, heading, subtitle, screen)
        in <(String, Map<String, Object?>, String, String, Type)>[
          (
            'booking_requested',
            booking,
            'Yeni başvuru',
            applicant,
            BookingDetailScreen,
          ),
          (
            'booking_accepted',
            booking,
            'Başvurun kabul edildi',
            title,
            BookingDetailScreen,
          ),
          (
            'booking_rejected',
            booking,
            'Başvurun reddedildi',
            title,
            BookingDetailScreen,
          ),
          (
            'booking_withdrawn',
            booking,
            'Başvuru geri çekildi',
            applicant,
            BookingDetailScreen,
          ),
          (
            'booking_cancelled',
            booking,
            'İş iptal edildi',
            title,
            BookingDetailScreen,
          ),
          (
            'booking_delivered',
            booking,
            'İş tamamlandı, onayını bekliyor',
            title,
            BookingDetailScreen,
          ),
          (
            'booking_completed',
            {...booking, 'amount': 27},
            '27 kredi hesabına geçti',
            title,
            BookingDetailScreen,
          ),
          (
            'booking_auto_completed',
            booking,
            'İş kendiliğinden tamamlandı',
            title,
            BookingDetailScreen,
          ),
          (
            'dispute_opened',
            booking,
            'İtiraz açıldı',
            title,
            BookingDetailScreen,
          ),
          (
            'dispute_resolved',
            booking,
            'İtiraz sonuçlandı',
            title,
            BookingDetailScreen,
          ),
          (
            'new_message',
            {'conversation_id': 'c1'},
            'Yeni mesaj',
            'Selin Koç',
            ChatScreen,
          ),
          (
            'review_received',
            {'review_id': 'r1', 'rating': 5},
            'Yeni değerlendirme: ★ 5',
            'Selin Koç',
            UserProfileScreen,
          ),
          (
            'streak_bonus',
            {'days': 7, 'amount': 50},
            '7 günlük seri tamamlandı',
            '50 kredi hesabına geçti',
            GamesScreen,
          ),
        ]) {
      testWidgets(type, (tester) async {
        final semantics = tester.ensureSemantics();
        notifications.stored = [
          notification('n1', type, payload: payload, subtitle: subtitle),
        ];
        await open(tester);
        final row = find.bySemanticsLabel('Okunmamış: $heading, $subtitle');
        expect(row, findsOneWidget);
        // Yıldız, yazı tipinde olmadığı için simge olarak çizilir.
        expect(
          find.byIcon(Icons.star),
          type == 'review_received' ? findsOneWidget : findsNothing,
        );

        await tester.tap(find.text(subtitle));
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        switch (screen) {
          case const (BookingDetailScreen):
            expect(bookings.calls, contains('fetchBooking b1'));
          case const (ChatScreen):
            expect(chat.calls, contains('fetchHeader c1'));
          case const (UserProfileScreen):
            expect(
              tester
                  .widget<UserProfileScreen>(find.byType(UserProfileScreen))
                  .userId,
              'elif',
            );
        }
        semantics.dispose();
      });
    }
  });

  testWidgets('ilgili kayıt okunamıyorsa alt satır yoktur', (tester) async {
    final semantics = tester.ensureSemantics();
    notifications.stored = [
      notification(
        'n1',
        'review_received',
        payload: {'review_id': 'r1', 'rating': 4},
        subtitle: null,
        read: true,
      ),
    ];
    await open(tester);
    expect(find.bySemanticsLabel('Yeni değerlendirme: ★ 4'), findsOneWidget);
    expect(tester.widget<ListItem>(find.byType(ListItem)).lines, isEmpty);
    semantics.dispose();
  });

  testWidgets('[20] satır okunup okunmadığıyla okunur ve ekran okuyucuyla '
      'açılır', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    final row = find.bySemanticsLabel('Okunmamış: Yeni mesaj, Selin Koç');
    expect(
      tester.getSemantics(row),
      matchesSemantics(
        label: 'Okunmamış: Yeni mesaj, Selin Koç',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      find.bySemanticsLabel(
        'Başvurun kabul edildi, Calculus 1-2 eğitimi veriyorum',
      ),
      findsOneWidget,
    );
    tester.semantics.tap(find.semantics.byLabel(RegExp('^Okunmamış')));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('%130 yazıda metinler kesilmez', (tester) async {
    notifications.stored = [
      notification(
        'n1',
        'booking_requested',
        subtitle: 'Elif Aydın Karahanoğulları, ${'Uzun başlık ' * 8}',
      ),
      messageNotification(),
    ];
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });

  group('okundu işaretleme', () {
    setUp(() {
      notifications.stored = [
        notification('n1', 'booking_accepted'),
        notification('n2', 'booking_rejected', at: DateTime(2026, 12, 19, 9)),
      ];
    });

    testWidgets('[FR-070 AC2] dokunulan bildirim sayıdan düşer', (
      tester,
    ) async {
      await open(tester);
      expect(state.unreadNotifications, 2);
      await tester.tap(find.text('Başvurun kabul edildi'));
      await tester.pumpAndSettle();
      expect(notifications.calls, contains('markRead n1'));
      expect(state.unreadNotifications, 1);

      await back(tester);
      expect(isRead(tester, 'Başvurun kabul edildi'), isTrue);
      expect(isRead(tester, 'Başvurun reddedildi'), isFalse);

      // Okunmuş bildirim yeniden işaretlenmez.
      await tester.tap(find.text('Başvurun kabul edildi'));
      await tester.pumpAndSettle();
      expect(
        notifications.calls.where((call) => call.startsWith('markRead')),
        hasLength(1),
      );
    });

    testWidgets('[18] ekran, okundu isteği beklenmeden açılır', (tester) async {
      await open(tester);
      final slow = notifications.pending['markRead'] = Completer<void>();
      await tester.tap(find.text('Başvurun kabul edildi'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailScreen), findsOneWidget);
      expect(state.unreadNotifications, 2);

      // Yanıt gelmeden dönülse de satır okunmuş görünür.
      await back(tester);
      expect(isRead(tester, 'Başvurun kabul edildi'), isTrue);
      slow.complete();
      await tester.pumpAndSettle();
      expect(isRead(tester, 'Başvurun kabul edildi'), isTrue);
      expect(state.unreadNotifications, 1);
    });

    testWidgets('[18] işaretlenemezse mesaj çıkmaz, bildirim okunmamış kalır', (
      tester,
    ) async {
      await open(tester);
      notifications.failures['markRead'] = AppErrorCode.network;
      await tester.tap(find.text('Başvurun kabul edildi'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailScreen), findsOneWidget);
      expect(find.text(network), findsNothing);
      await back(tester);
      expect(isRead(tester, 'Başvurun kabul edildi'), isFalse);
      expect(state.unreadNotifications, 2);
    });

    testWidgets('[11] hepsi okundu olunca zildeki sayı kalkar', (tester) async {
      await openShell(tester);
      await tester.tap(find.byTooltip('Bildirimler, 2 okunmamış'));
      await tester.pumpAndSettle();
      expect(canMarkAll(tester), isTrue);
      expect(markAllColor(tester), AppColors.primary);

      final slow = notifications.pending['markAllRead'] = Completer<void>();
      await tester.tap(find.byTooltip(markAll));
      await tester.pump();
      expect(canMarkAll(tester), isFalse, reason: 'İkinci dokunuş yok sayılır');
      slow.complete();
      await tester.pumpAndSettle();
      expect(isRead(tester, 'Başvurun kabul edildi'), isTrue);
      expect(isRead(tester, 'Başvurun reddedildi'), isTrue);
      expect(canMarkAll(tester), isFalse);

      await back(tester);
      expect(find.byTooltip('Bildirimler'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NotificationBell),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
    });

    testWidgets('[19] mesaj bildirimini kapsar, sonradan geleni kapsamaz', (
      tester,
    ) async {
      notifications.stored = [
        messageNotification(at: DateTime(2026, 12, 20, 14, 20)),
        ...notifications.stored,
      ];
      chat.unreadCount = 3;
      await open(tester);

      // Liste ekrandayken yeni bir bildirim gelir.
      notifications.stored = [
        notification(
          'n-new',
          'booking_delivered',
          at: DateTime(2026, 12, 20, 14, 21),
        ),
        ...notifications.stored,
      ];
      await tester.tap(find.byTooltip(markAll));
      await tester.pumpAndSettle();

      expect(isRead(tester, 'Yeni mesaj'), isTrue);
      expect(isRead(tester, 'İş tamamlandı, onayını bekliyor'), isFalse);
      expect(state.unreadNotifications, 1);
      expect(state.unreadMessages, 3);
      expect(chat.named('markRead'), isEmpty);
      expect(canMarkAll(tester), isTrue);
    });

    testWidgets('hepsi işaretlenemezse hata görünür, yeniden denenebilir', (
      tester,
    ) async {
      await open(tester);
      notifications.failures['markAllRead'] = AppErrorCode.network;
      await tester.tap(find.byTooltip(markAll));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(isRead(tester, 'Başvurun kabul edildi'), isFalse);
      expect(canMarkAll(tester), isTrue);
    });
  });

  testWidgets('[FR-070 AC1] yeni bildirim sekme değişince zilde görünür', (
    tester,
  ) async {
    await openShell(tester);
    expect(find.byTooltip('Bildirimler, 1 okunmamış'), findsOneWidget);
    notifications.stored = [
      notification('n-new', 'booking_accepted'),
      ...notifications.stored,
    ];
    for (final tab in [1, 2, 3, 4]) {
      state.selectTab(tab);
      await tester.pumpAndSettle();
      final bell = find.byTooltip('Bildirimler, 2 okunmamış');
      expect(bell, findsOneWidget, reason: 'Sekme $tab');
      expect(tester.getCenter(bell), const Offset(328, 28));
    }
  });

  testWidgets('bildirimlerden çıkınca sayı yenilenir', (tester) async {
    await openShell(tester);
    for (final tab in [1, 2, 3, 4]) {
      state.selectTab(tab);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(NotificationBell));
      await tester.pumpAndSettle();
      notifications.stored = [
        notification('n-new-$tab', 'booking_accepted'),
        ...notifications.stored,
      ];
      await back(tester);
      expect(state.unreadNotifications, tab + 1, reason: 'Sekme $tab');
    }
  });

  testWidgets('[13] mesaj bildirimini okunan mesajlar okundu yapar', (
    tester,
  ) async {
    chat.unreadCount = 1;
    await open(tester);
    await tester.tap(find.text('Yeni mesaj'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(notifications.calls, isNot(contains('markRead n-message')));
    // Sunucuda ekrana alınmamış bir mesaj daha var.
    expect(state.unreadNotifications, 1);

    final reading = chat.pending['markRead'] = Completer<void>();
    chat.emit(message('m9', at: DateTime(2026, 12, 20, 14, 31)));
    await tester.pumpAndSettle();
    notifications.readConversation('c1');
    chat.unreadCount = 0;
    reading.complete();
    await tester.pumpAndSettle();
    expect(state.unreadNotifications, 0);
    expect(state.unreadMessages, 0);

    await back(tester);
    expect(isRead(tester, 'Yeni mesaj'), isTrue);
    expect(canMarkAll(tester), isFalse);
  });

  group('sayfalama ve yenileme', () {
    List<AppNotification> many(int count) => [
      for (var n = 0; n < count; n++)
        notification(
          'n$n',
          'booking_accepted',
          subtitle: 'İlan $n',
          at: DateTime(2026, 12, 20, 12).subtract(Duration(minutes: n)),
        ),
    ];

    testWidgets("20'şer yüklenir", (tester) async {
      notifications.stored = many(45);
      await open(tester);
      expect(notifications.calls.where((c) => c.startsWith('fetch ')), [
        'fetch 0',
      ]);
      await tester.scrollUntilVisible(find.text('İlan 44'), 600);
      expect(notifications.calls.where((c) => c.startsWith('fetch ')), [
        'fetch 0',
        'fetch 20',
        'fetch 40',
      ]);
    });

    testWidgets('yükleme hatası ekranda, yenileme hatası mesajdadır', (
      tester,
    ) async {
      notifications.outages['fetch'] = AppErrorCode.network;
      await open(tester);
      expect(find.text(network), findsOneWidget);
      expect(canMarkAll(tester), isFalse);

      notifications.outages.clear();
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Selin Koç'), findsOneWidget);
      expect(canMarkAll(tester), isTrue);

      notifications.failures['fetch'] = AppErrorCode.network;
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.text('Selin Koç'), findsOneWidget);
    });

    testWidgets('aşağı çekince sayılar da yenilenir', (tester) async {
      await open(tester);
      notifications.stored = many(3);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('İlan 2'), findsOneWidget);
      expect(state.unreadNotifications, 3);
    });

    testWidgets('eski yanıttaki bildirimler hepsini işaretlemeyi etkilemez', (
      tester,
    ) async {
      notifications.stored = many(1);
      await open(tester);
      final screen = tester.state<State<NotificationsScreen>>(
        find.byType(NotificationsScreen),
      ) as dynamic;
      notifications.stored = [];
      final slow = notifications.pending['fetch'] = Completer<void>();
      final old = screen.reload() as Future<void>;
      await tester.pump();
      notifications
        ..pending.remove('fetch')
        ..stored = many(2);
      await (screen.reload() as Future<void>);
      slow.complete();
      await old;
      await tester.pumpAndSettle();
      expect(find.text('İlan 1'), findsOneWidget);
      expect(canMarkAll(tester), isTrue);
    });
  });
}
