import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/app.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/screens/bookings/booking_detail_screen.dart';
import 'package:kampusmentor/screens/chat/chat_screen.dart';
import 'package:kampusmentor/screens/chat/conversations_screen.dart';
import 'package:kampusmentor/screens/chat/system_message_card.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_block_service.dart';
import '../../support/fake_booking_service.dart';
import '../../support/fake_chat_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const stateChanged = 'Bu arada durum değişti. Ekran yenilendi.';
const notSent = 'Gönderilemedi. Tekrar dene';
const deleteQuestion = 'Mesaj silinsin mi?';
const blockedText = 'Bu sohbete mesaj yazılamıyor.';

void main() {
  late FakeAuthService auth;
  late FakeChatService chat;
  late FakeModerationService moderation;
  late FakeBlockService blocks;
  late AppState state;

  setUp(() {
    auth = FakeAuthService(hasSession: true);
    chat = FakeChatService()..stored = [message('a')];
    moderation = FakeModerationService();
    blocks = FakeBlockService();
  });

  /// Sohbeti açar. [settle] `false` ise yüklenmesi beklenmez.
  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    bool settle = true,
  }) async {
    state = await pumpApp(
      tester,
      auth,
      chat: chat,
      moderation: moderation,
      blocks: blocks,
      bookings: FakeBookingService()
        ..bookings = [booking(status: BookingStatus.accepted)],
      scale: scale,
    );
    chat.calls.clear();
    auth.calls.clear();
    blocks.calls.clear();
    final app = tester.widget<KampusMentorApp>(find.byType(KampusMentorApp));
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => ChatScreen(
                services: app.services,
                state: state,
                conversationId: 'c1',
                now: () => DateTime(2026, 12, 20, 14, 30),
              ),
            ),
          ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  final input = find.byType(TextField);
  final sendButton = find.byTooltip('Gönder');
  final list = find.byType(CustomScrollView);

  /// Balonun kendisi; satırın tamamı değil.
  Finder box(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(Material)).first;

  Color colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color!;

  /// Listede çizilen metinler, yukarıdan aşağıya.
  List<String> shownTexts(WidgetTester tester) {
    final texts =
        find
            .descendant(of: list, matching: find.byType(Text))
            .evaluate()
            .toList()
          ..sort((a, b) {
            final first = tester.getTopLeft(find.byWidget(a.widget)).dy;
            return first.compareTo(
              tester.getTopLeft(find.byWidget(b.widget)).dy,
            );
          });
    return [
      for (final element in texts)
        (element.widget as Text).data ??
            (element.widget as Text).textSpan!.toPlainText(),
    ];
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(input, text);
    await tester.pump();
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
  }

  Future<void> emit(WidgetTester tester, Message message) async {
    chat.emit(message);
    await tester.pumpAndSettle();
  }

  void setLifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  void background(WidgetTester tester) => setLifecycle(tester, [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);

  void foreground(WidgetTester tester) => setLifecycle(tester, [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  group('görünüm', () {
    /// Çizimdeki sohbet: başvuru kartı, iki mesaj, silinmiş ve kaldırılmış.
    void prepare() => chat.stored = [
      message(
        'a',
        from: null,
        body: 'Elif Aydın başvurdu.',
        at: DateTime(2026, 12, 18, 10, 12),
      ),
      message(
        'b',
        body: 'Birlikte bakalım.',
        at: DateTime(2026, 12, 19, 14, 5),
      ),
      message('c', from: 'elif', body: 'Olur.', at: DateTime(2026, 12, 20, 9)),
      message(
        'd',
        from: 'elif',
        at: DateTime(2026, 12, 20, 9, 1),
        deletedAt: DateTime(2026, 12, 20, 9, 2),
      ),
      message(
        'e',
        at: DateTime(2026, 12, 20, 9, 3),
        deletedAt: DateTime(2026, 12, 20, 9, 4),
        removedAt: DateTime(2026, 12, 20, 9, 5),
      ),
    ];

    testWidgets('mesajlar gün ayırıcılarıyla eskiden yeniye dizilir', (
      tester,
    ) async {
      prepare();
      await open(tester);

      expect(find.text('Selin Koç'), findsOneWidget);
      expect(shownTexts(tester), [
        '18 Ara',
        'Calculus 1-2 eğitimi veriyorum',
        '10.12',
        'Elif Aydın başvurdu.',
        'Dün',
        'Birlikte bakalım.',
        '14.05',
        'Bugün',
        'Olur.',
        '09.00',
        'Bu mesaj silindi',
        '09.01',
        'Bu mesaj kaldırıldı',
        '09.03',
      ]);
    });

    testWidgets('ekranı doldurmayan liste üstten başlar', (tester) async {
      prepare();
      await open(tester);

      final top = tester.getRect(list).top;
      expect(tester.getTopLeft(find.text('18 Ara')).dy, top + 14 + 2);
      expect(tester.getRect(find.byType(SystemMessageCard)).left, 20);
      expect(tester.getRect(find.byType(SystemMessageCard)).right, 340);

      await emit(tester, message('f', at: DateTime(2026, 12, 20, 9, 6)));
      expect(tester.getTopLeft(find.text('18 Ara')).dy, top + 14 + 2);
    });

    testWidgets('kendi mesajı sağda dolu, karşı tarafınki solda çerçeveli', (
      tester,
    ) async {
      prepare();
      await open(tester);

      expect(tester.getRect(box('Olur.')).right, 340);
      expect(tester.widget<Material>(box('Olur.')).color, AppColors.primary);
      expect(colorOf(tester, 'Olur.'), AppColors.onPrimary);
      expect(colorOf(tester, '09.00'), AppColors.onPrimary);

      expect(tester.getRect(box('Birlikte bakalım.')).left, 20);
      expect(
        tester.widget<Material>(box('Birlikte bakalım.')).color,
        AppColors.surface,
      );
      expect(colorOf(tester, 'Birlikte bakalım.'), AppColors.text);
      expect(colorOf(tester, '14.05'), AppColors.textSecondary);
    });

    testWidgets('silinen ve kaldırılan mesaj yazanın tarafında soluktur', (
      tester,
    ) async {
      prepare();
      await open(tester);

      expect(tester.getRect(box('Bu mesaj silindi')).right, 340);
      expect(tester.getRect(box('Bu mesaj kaldırıldı')).left, 20);
      for (final text in ['Bu mesaj silindi', 'Bu mesaj kaldırıldı']) {
        expect(tester.widget<Material>(box(text)).color, AppColors.surface);
        expect(colorOf(tester, text), AppColors.textSecondary);
      }
      expect(colorOf(tester, '09.01'), AppColors.textSecondary);
    });

    testWidgets('uzun mesajın balonu 264 birimdir, metin sarılır', (
      tester,
    ) async {
      final long = 'Uzun bir mesaj ' * 12;
      chat.stored = [message('a', body: long)];
      await open(tester);

      expect(tester.getSize(box(long)).width, 264);
      expectNoClippedText(tester);
    });

    testWidgets('kısa mesajda metin solda, saat sağ alttadır', (tester) async {
      chat.stored = [message('a', body: 'E')];
      await open(tester);

      final rect = tester.getRect(box('E'));
      expect(tester.getTopLeft(find.text('E')).dx, rect.left + 12);
      expect(tester.getBottomRight(find.text('14.10')).dx, rect.right - 12);
      expect(tester.getBottomRight(find.text('14.10')).dy, rect.bottom - 8);
    });

    testWidgets('mesajların arası 10, yazma çubuğunun boşlukları 20, 8, 12', (
      tester,
    ) async {
      chat.stored = messages(2);
      await open(tester);

      expect(
        tester.getRect(box('Mesaj m002')).top -
            tester.getRect(box('Mesaj m001')).bottom,
        10,
      );
      final field = tester.getRect(input);
      final button = tester.getRect(sendButton);
      expect(field.left, 20);
      expect(field.height, 48);
      expect(button.left - field.right, 8);
      expect(button.right, 360 - 12);
      expect(field.bottom, 800 - 10);
    });

    testWidgets('[27] %130 ölçekte metinler kesilmez', (tester) async {
      prepare();
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);

      chat.failures['send'] = AppErrorCode.network;
      await write(tester, 'Gitmeyen uzun bir mesaj metni ' * 5);
      expect(richText(notSent), findsOneWidget);
      expectNoClippedText(tester);
    });

    testWidgets('[27] ekran okuyucu mesajı yazanın adıyla okur', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      prepare();
      await open(tester);

      expect(
        find.bySemanticsLabel('Selin Koç\nBirlikte bakalım.\n14.05'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Sen\nOlur.\n09.00'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Calculus 1-2 eğitimi veriyorum\nElif Aydın başvurdu.\n10.12',
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Gönder'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('ada dokununca karşı tarafın profili açılır', (tester) async {
      await open(tester);

      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<UserProfileScreen>(find.byType(UserProfileScreen)).userId,
        'selin',
      );
    });
  });

  group('yükleme', () {
    testWidgets('sürerken gösterge, hatada nedeni ve yeniden deneme var', (
      tester,
    ) async {
      chat.failures['fetchMessages'] = AppErrorCode.network;
      chat.pending['fetchMessages'] = Completer();
      await open(tester, settle: false);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(input, findsNothing);

      chat.pending.remove('fetchMessages')!.complete();
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(chat.named('markRead'), isEmpty);

      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Mesaj a'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead a']);
    });

    testWidgets('canlı yayın, mesajlardan önce beklenir', (tester) async {
      chat.isLive = false;
      await open(tester, settle: false);
      expect(chat.named('fetchMessages'), isEmpty);

      chat.goLive();
      await tester.pumpAndSettle();

      expect(find.text('Mesaj a'), findsOneWidget);
      expect(chat.named('fetchMessages'), hasLength(1));
      // İlk hazır oluşta ayrıca eşitleme yapılmaz.
      expect(auth.calls, isEmpty);
    });

    testWidgets('yükleme sürerken gelen canlı olay kaybolmaz ve yinelenmez', (
      tester,
    ) async {
      chat.stored = messages(2);
      chat.pending['fetchMessages'] = Completer();
      await open(tester, settle: false);

      // Biri sayfada da var, öteki yalnız canlı gelir.
      chat
        ..emit(messages(2).last)
        ..emit(message('m003', at: DateTime(2026, 12, 20, 9, 3)));
      chat.pending.remove('fetchMessages')!.complete();
      await tester.pumpAndSettle();

      expect(shownTexts(tester).where((text) => text.startsWith('Mesaj')), [
        'Mesaj m001',
        'Mesaj m002',
        'Mesaj m003',
      ]);
      expect(chat.named('markRead').last, 'markRead m003');
    });

    testWidgets(
      '[22] canlı yayın 5 saniyede hazır olmazsa mesajlar gösterilir, '
      'gelince aradakiler eklenir',
      (tester) async {
        chat.isLive = false;
        await open(tester, settle: false);
        await tester.pump(const Duration(milliseconds: 3900));
        expect(find.text('Mesaj a'), findsNothing);

        await tester.pump(const Duration(milliseconds: 200));
        // Gösterge dönerken pumpAndSettle süreyi kendisi ilerletirdi.
        await tester.pump();
        expect(find.text('Mesaj a'), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(chat.named('markRead'), ['markRead a']);

        chat.save(message('b', at: DateTime(2026, 12, 20, 14, 20)));
        chat.goLive();
        await tester.pumpAndSettle();
        expect(find.text('Mesaj b'), findsOneWidget);
        expect(chat.named('markRead').last, 'markRead b');
      },
    );

    testWidgets('ekran kapanınca canlı yayın bırakılır', (tester) async {
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(chat.calls, contains('unwatch c1'));
    });

    testWidgets('canlı yayın beklenirken kapanan ekran istek göndermez', (
      tester,
    ) async {
      chat.isLive = false;
      await open(tester, settle: false);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(chat.named('fetchMessages'), isEmpty);
    });
  });

  group('[FR-053 AC2] eski mesajlar', () {
    testWidgets('70 mesaj 30, 30 ve 10 olarak gelir', (tester) async {
      chat.stored = messages(70);
      await open(tester);
      expect(chat.named('fetchMessages'), ['fetchMessages']);
      expect(find.text('Mesaj m070'), findsOneWidget);

      for (var i = 0; i < 12; i++) {
        await tester.fling(list, const Offset(0, 600), 3000);
        await tester.pumpAndSettle();
      }

      expect(chat.named('fetchMessages'), [
        'fetchMessages',
        'fetchMessages m041',
        'fetchMessages m011',
      ]);
      expect(find.text('Mesaj m001'), findsOneWidget);
      expect(find.text('Bugün'), findsOneWidget);
    });

    testWidgets('[20] eşit saatli 31 mesaj kayıpsız gelir', (tester) async {
      chat.stored = messages(31, at: DateTime(2026, 12, 20, 9));
      await open(tester);
      await tester.fling(list, const Offset(0, 2000), 5000);
      await tester.pumpAndSettle();
      await tester.fling(list, const Offset(0, 2000), 5000);
      await tester.pumpAndSettle();

      expect(chat.named('fetchMessages'), [
        'fetchMessages',
        'fetchMessages m002',
      ]);
      expect(find.text('Mesaj m001'), findsOneWidget);
      expect(find.text('Mesaj m002'), findsOneWidget);
    });

    testWidgets('yüklenemezse yerinde yeniden denenir', (tester) async {
      chat.stored = messages(40);
      await open(tester);
      chat.failures['fetchMessages'] = AppErrorCode.network;
      await tester.fling(list, const Offset(0, 3000), 8000);
      await tester.pumpAndSettle();

      expect(button('Tekrar dene'), findsOneWidget);
      expect(find.text('Mesaj m011'), findsOneWidget);
      expect(chat.named('fetchMessages'), hasLength(2));

      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(button('Tekrar dene'), findsNothing);
      expect(find.text('Mesaj m010'), findsOneWidget);
    });

    testWidgets('yüklenmemiş mesajın canlı değişikliği sonra uygulanır', (
      tester,
    ) async {
      chat.stored = messages(40);
      await open(tester);
      final old = messages(40).first;
      // Yayın silindiğini bildirir; sayfanın yanıtı daha eski hâli taşır.
      chat
        ..emit(old.deleted(DateTime(2026, 12, 20, 14)))
        ..save(old);
      await tester.pumpAndSettle();
      expect(find.text('Bu mesaj silindi'), findsNothing);

      for (var i = 0; i < 4; i++) {
        await tester.fling(list, const Offset(0, 2000), 5000);
        await tester.pumpAndSettle();
      }
      expect(find.text('Bu mesaj silindi'), findsOneWidget);
      expect(find.text('Mesaj m001'), findsNothing);
    });
  });

  group('canlı mesajlar', () {
    testWidgets('yeni mesaj yenilemeden görünür ve okundu olur', (
      tester,
    ) async {
      await open(tester);
      chat.unreadCount = 0;

      await emit(
        tester,
        message('b', body: 'Yeni', at: DateTime(2026, 12, 20, 14, 20)),
      );

      expect(find.text('Yeni'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);
      expect(chat.named('fetchMessages'), hasLength(1));
      expect(chat.named('refreshMessages'), isEmpty);
    });

    testWidgets('sistem mesajının ilan başlığı ayrıca okunur', (tester) async {
      await open(tester);
      Message accepted({String? listingTitle}) => message(
        'b',
        from: null,
        body: 'Başvuru kabul edildi.',
        at: DateTime(2026, 12, 20, 14, 20),
        listingTitle: listingTitle,
      );
      chat
        ..save(accepted(listingTitle: 'Calculus 1-2 eğitimi veriyorum'))
        ..push(accepted());
      await tester.pumpAndSettle();

      expect(find.text('Calculus 1-2 eğitimi veriyorum'), findsOneWidget);
      expect(chat.named('refreshMessages'), ['refreshMessages 1']);
    });

    testWidgets('karşı tarafın sildiği mesaj yerinde değişir', (tester) async {
      chat.stored = messages(2);
      await open(tester);

      final first = messages(2).first;
      await emit(tester, first.deleted(DateTime(2026, 12, 20, 14)));
      expect(shownTexts(tester), [
        'Bugün',
        'Bu mesaj silindi',
        '09.01',
        'Mesaj m002',
        '09.02',
      ]);

      // Geç gelen eski hâl silineni geri getirmez.
      await emit(tester, first);
      expect(find.text('Mesaj m001'), findsNothing);
    });

    testWidgets('silinen mesaj sonradan kaldırılınca metni değişir', (
      tester,
    ) async {
      final deleted = message('a', deletedAt: DateTime(2026, 12, 20, 14, 11));
      chat.stored = [deleted];
      await open(tester);

      await emit(
        tester,
        message(
          'a',
          deletedAt: DateTime(2026, 12, 20, 14, 11),
          removedAt: DateTime(2026, 12, 20, 14, 12),
        ),
      );
      expect(find.text('Bu mesaj kaldırıldı'), findsOneWidget);

      await emit(tester, deleted);
      expect(find.text('Bu mesaj kaldırıldı'), findsOneWidget);
    });

    testWidgets('[26] sondayken liste yeni mesaja kayar', (tester) async {
      chat.stored = messages(30);
      await open(tester);
      await emit(tester, message('m031', at: DateTime(2026, 12, 20, 9, 31)));

      expect(
        tester.getRect(box('Mesaj m031')).bottom,
        tester.getRect(list).bottom - 14,
      );
    });

    testWidgets(
      '[26] yukarıda okurken gelen mesaj listenin yerini değiştirmez',
      (tester) async {
        chat.stored = messages(30);
        await open(tester);
        await tester.drag(list, const Offset(0, 500));
        await tester.pumpAndSettle();
        final before = tester.getRect(find.text('Mesaj m020'));

        for (var n = 31; n <= 33; n++) {
          await emit(tester, message('m0$n', at: DateTime(2026, 12, 20, 9, n)));
        }

        expect(tester.getRect(find.text('Mesaj m020')), before);
        // Sohbet açık olduğu için gelen mesaj yine okundu sayılır.
        expect(chat.named('markRead').last, 'markRead m033');

        // Parmakla kademeli iner; sonra fırlatarak uca varır.
        for (var i = 0; i < 4; i++) {
          await tester.drag(list, const Offset(0, -100));
          await tester.pumpAndSettle();
        }
        await tester.fling(list, const Offset(0, -200), 3000);
        await tester.pumpAndSettle();
        final bottom = tester.getRect(list).bottom;
        expect(tester.getRect(box('Mesaj m033')).bottom, bottom - 14);
        for (final (older, newer) in [('m030', 'm031'), ('m031', 'm032')]) {
          expect(
            tester.getRect(box('Mesaj $newer')).top -
                tester.getRect(box('Mesaj $older')).bottom,
            closeTo(10, 0.01),
          );
        }

        // Sona inince yeni mesaj yeniden görünür kalır.
        await emit(tester, message('m034', at: DateTime(2026, 12, 20, 9, 34)));
        expect(tester.getRect(box('Mesaj m034')).bottom, bottom - 14);
        expect(
          tester.getRect(box('Mesaj m031')).top -
              tester.getRect(box('Mesaj m030')).bottom,
          10,
        );
      },
    );

    testWidgets('eski mesajlar yüklenirken okunan yer oynamaz', (tester) async {
      chat.stored = messages(60);
      await open(tester);
      chat.pending['fetchMessages'] = Completer();
      await tester.drag(list, const Offset(0, 1500));
      // Listenin ucundaki esneme bitsin.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(chat.named('fetchMessages'), hasLength(2));
      final before = tester.getRect(find.text('Mesaj m040'));

      chat.pending.remove('fetchMessages')!.complete();
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Mesaj m040')), before);
    });

    testWidgets('başka ekrandan dönünce klavye açılmaz', (tester) async {
      await open(tester);
      await tester.showKeyboard(input);
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('klavye açılınca listenin sonu görünür kalır', (tester) async {
      chat.stored = messages(30);
      await open(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.getRect(list).bottom, lessThan(500));
      expect(
        tester.getRect(box('Mesaj m030')).bottom,
        tester.getRect(list).bottom - 14,
      );
    });
  });

  group('yeniden bağlanma', () {
    testWidgets('[18] kopukken gelen 65 mesaj 30, 30 ve 5 olarak alınır', (
      tester,
    ) async {
      chat.stored = messages(5);
      await open(tester);

      // Hepsinin saati aynı; sırayı kimlikleri verir.
      messages(65, first: 6, at: DateTime(2026, 12, 20, 10)).forEach(chat.save);
      chat.goLive();
      await tester.pumpAndSettle();

      expect(auth.calls, ['checkSession']);
      expect(chat.named('fetchAfter'), [
        'fetchAfter m005 m070 30',
        'fetchAfter m035 m070 30',
        'fetchAfter m065 m070 5',
      ]);
      expect(chat.named('markRead'), ['markRead m005', 'markRead m070']);

      final seen = <String>{};
      for (var i = 0; i < 25; i++) {
        final shown = shownTexts(tester)
            .where((text) => text.startsWith('Mesaj'));
        expect(shown.toSet(), hasLength(shown.length));
        seen.addAll(shown);
        await tester.drag(list, const Offset(0, 300));
        await tester.pumpAndSettle();
      }
      expect(seen, hasLength(70));
    });

    testWidgets('kopukken silinen mesaj eşitlemede değişir', (tester) async {
      chat.stored = messages(2);
      await open(tester);
      chat.save(messages(2).first.deleted(DateTime(2026, 12, 20, 14)));

      chat.goLive();
      await tester.pumpAndSettle();

      expect(find.text('Bu mesaj silindi'), findsOneWidget);
      expect(chat.named('fetchAfter'), isEmpty);
      expect(chat.named('refreshMessages'), ['refreshMessages 2']);
    });

    testWidgets('yarım kalan eşitleme okundu saymaz ve kaldığı yerden sürer', (
      tester,
    ) async {
      chat.stored = messages(5);
      await open(tester);
      messages(40, first: 6).forEach(chat.save);

      // İlk 30 mesaj gelir, kalanı gelmez.
      chat
        ..breaksAfter = 'm035'
        ..goLive();
      await tester.pumpAndSettle();
      expect(find.text('Mesaj m035'), findsOneWidget);
      expect(find.text('Mesaj m036'), findsNothing);
      expect(chat.named('markRead'), ['markRead m005']);
      expect(find.byType(SnackBar), findsNothing);

      // Sonraki canlı olay eşitlemeyi yeniden başlatır.
      await emit(tester, message('m046', at: DateTime(2026, 12, 20, 9, 46)));
      expect(find.text('Mesaj m046'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead m005', 'markRead m046']);
      expect(chat.named('fetchAfter'), [
        'fetchAfter m005 m045 30',
        'fetchAfter m035 m045 10',
        'fetchAfter m035 m046 11',
      ]);
    });

    testWidgets('eşitlenirken gelen canlı mesaj sırasını bekler', (
      tester,
    ) async {
      chat.stored = messages(5);
      await open(tester);
      messages(3, first: 6).forEach(chat.save);
      chat.pending['fetchAfter'] = Completer();
      chat.goLive();
      await tester.pump();
      chat.emit(message('m009', at: DateTime(2026, 12, 20, 9, 9)));
      await tester.pump();
      expect(find.text('Mesaj m009'), findsNothing);

      chat.pending.remove('fetchAfter')!.complete();
      await tester.pumpAndSettle();
      expect(
        shownTexts(tester).where((text) => text.startsWith('Mesaj')).last,
        'Mesaj m009',
      );
      expect(find.text('Mesaj m006'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead m005', 'markRead m009']);
    });

    testWidgets('uygulama öne gelince sohbet eşitlenir', (tester) async {
      await open(tester);
      background(tester);
      chat.save(message('b', at: DateTime(2026, 12, 20, 14, 20)));
      foreground(tester);
      await tester.pumpAndSettle();

      expect(find.text('Mesaj b'), findsOneWidget);
      expect(auth.calls, contains('checkSession'));
    });

    testWidgets('askıya alınan hesabın oturumu kapanır', (tester) async {
      await open(tester);
      auth.failures['checkSession'] = AppErrorCode.accountSuspended;
      chat.goLive();
      await tester.pumpAndSettle();

      expect(state.status, SessionStatus.signedOut);
      expect(find.byType(ChatScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('okundu', () {
    testWidgets('açılınca son mesaja kadar okunur, sekmedeki sayı yenilenir', (
      tester,
    ) async {
      chat
        ..stored = messages(3)
        ..unreadCount = 3;
      await open(tester);
      expect(chat.named('markRead'), ['markRead m003']);
      expect(chat.calls.last, 'fetchUnreadCount');
    });

    testWidgets('[FR-054 AC4] ekrana alınmamış mesaj okundu işaretlenmez', (
      tester,
    ) async {
      chat.stored = messages(2);
      await open(tester);

      // Üçüncü sunucuda var, ama ekrana gelmedi.
      chat.save(message('m003', at: DateTime(2026, 12, 20, 9, 3)));
      await tester.pumpAndSettle();
      expect(chat.named('markRead'), ['markRead m002']);

      await emit(tester, message('m003', at: DateTime(2026, 12, 20, 9, 3)));
      expect(chat.named('markRead'), ['markRead m002', 'markRead m003']);
    });

    testWidgets('[23] üstünde başka ekran varken okunmaz, dönünce okunur', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();

      await emit(tester, message('b', at: DateTime(2026, 12, 20, 14, 20)));
      expect(chat.named('markRead'), ['markRead a']);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Mesaj b'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);
    });

    testWidgets('[23] uygulama arka plandayken okunmaz, öne gelince okunur', (
      tester,
    ) async {
      await open(tester);
      background(tester);
      chat.emit(message('b', at: DateTime(2026, 12, 20, 14, 20)));
      await tester.idle();
      expect(chat.named('markRead'), ['markRead a']);

      foreground(tester);
      await tester.pumpAndSettle();
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);
    });

    testWidgets('[23] işaretlenirken arka plana geçilince sonraki okunmaz', (
      tester,
    ) async {
      await open(tester);
      chat.pending['markRead'] = Completer();
      await emit(tester, message('b', at: DateTime(2026, 12, 20, 14, 20)));
      await emit(tester, message('c', at: DateTime(2026, 12, 20, 14, 21)));

      background(tester);
      chat.pending.remove('markRead')!.complete();
      await tester.idle();
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);

      foreground(tester);
      await tester.pumpAndSettle();
      expect(chat.named('markRead').last, 'markRead c');
    });

    testWidgets('işaretlenemezse sonraki mesajda yeniden denenir', (
      tester,
    ) async {
      chat.failures['markRead'] = AppErrorCode.network;
      await open(tester);
      expect(chat.named('markRead'), ['markRead a']);
      expect(find.byType(SnackBar), findsNothing);

      await emit(tester, message('b', at: DateTime(2026, 12, 20, 14, 20)));
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);
    });

    testWidgets('işaretlenirken gelen mesaj da okunur', (tester) async {
      await open(tester);
      chat.pending['markRead'] = Completer();
      chat.emit(message('b', at: DateTime(2026, 12, 20, 14, 20)));
      await tester.pumpAndSettle();
      chat.emit(message('c', at: DateTime(2026, 12, 20, 14, 21)));
      await tester.pumpAndSettle();
      expect(chat.named('markRead'), ['markRead a', 'markRead b']);

      chat.pending.remove('markRead')!.complete();
      await tester.pumpAndSettle();
      expect(chat.named('markRead').last, 'markRead c');
    });
  });

  group('gönderme', () {
    testWidgets('mesaj hemen görünür, gidince saati yazar', (tester) async {
      await open(tester);
      chat.pending['send'] = Completer();
      await tester.enterText(input, '  Merhaba  ');
      await tester.pump();
      await tester.tap(sendButton);
      await tester.pump();

      expect(find.text('Merhaba'), findsOneWidget);
      expect(find.text('Gönderiliyor'), findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(tester.getRect(box('Merhaba')).right, 340);

      chat.pending.remove('send')!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Gönderiliyor'), findsNothing);
      expect(find.text('14.30'), findsOneWidget);
      expect(chat.named('send').single, endsWith('|Merhaba'));
    });

    testWidgets('kendi mesajının canlı olayı ikinci kez eklenmez', (
      tester,
    ) async {
      await open(tester);
      chat.pending['send'] = Completer();
      await write(tester, 'Merhaba');
      final id = chat.named('send').single.split(' ')[1].split('|').first;

      // Canlı olay yanıttan önce gelir.
      await emit(
        tester,
        message(id, from: 'elif', body: 'Merhaba', at: chat.sentAt),
      );
      expect(find.text('Merhaba'), findsOneWidget);
      expect(find.text('14.30'), findsOneWidget);

      chat.pending.remove('send')!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Merhaba'), findsOneWidget);
      expect(chat.named('markRead').last, 'markRead $id');
    });

    testWidgets('kopukken gönderilen mesaj okuma sınırını ilerletmez', (
      tester,
    ) async {
      await open(tester);
      chat.save(message('b', at: DateTime(2026, 12, 20, 14, 20)));
      await write(tester, 'Merhaba');
      expect(find.text('Merhaba'), findsOneWidget);
      expect(chat.named('markRead'), ['markRead a']);

      // Bağlanınca aradaki mesaj kendi mesajından önceye girer.
      chat.goLive();
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Mesaj b')).top,
        lessThan(tester.getRect(find.text('Merhaba')).top),
      );
      expect(find.text('Merhaba'), findsOneWidget);
    });

    testWidgets('art arda gönderilenler sunucuya sırayla gider', (
      tester,
    ) async {
      await open(tester);
      chat.pending['send'] = Completer();
      await write(tester, 'Bir');
      await write(tester, 'İki');
      expect(chat.named('send'), hasLength(1));
      expect(find.text('Gönderiliyor'), findsNWidgets(2));

      chat.pending.remove('send')!.complete();
      await tester.pumpAndSettle();
      expect(chat.named('send').map((call) => call.split('|').last), [
        'Bir',
        'İki',
      ]);
    });

    testWidgets('[16] gönderilemeyen mesaj aynı kimlikle yeniden gönderilir', (
      tester,
    ) async {
      await open(tester);
      chat
        ..failures['send'] = AppErrorCode.network
        // Yanıt kaybolur, ama mesaj sunucuda kayıtlıdır.
        ..savesBeforeFailing = true;
      await write(tester, 'Merhaba');

      expect(richText(notSent), findsOneWidget);
      expect(find.text('Gönderiliyor'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester.getRect(find.byIcon(Icons.error_outline)).top,
        greaterThan(tester.getRect(box('Merhaba')).bottom),
      );
      expect(
        tester.widget<Icon>(find.byIcon(Icons.error_outline)).color,
        AppColors.error,
      );

      await tester.tap(richText(notSent));
      await tester.pumpAndSettle();

      expect(richText(notSent), findsNothing);
      expect(find.text('Merhaba'), findsOneWidget);
      final [first, second] = chat.named('send');
      expect(second, first);
      expect(chat.stored, hasLength(2));
    });

    testWidgets('gönderilemeyen mesajın balonuna dokunmak da yeniden dener', (
      tester,
    ) async {
      await open(tester);
      chat.failures['send'] = AppErrorCode.network;
      await write(tester, 'Merhaba');

      await tester.longPress(find.text('Merhaba'));
      await tester.pumpAndSettle();
      expect(find.text(deleteQuestion), findsNothing);

      await tester.tap(find.text('Merhaba'));
      await tester.pumpAndSettle();
      expect(chat.named('send'), hasLength(2));
      expect(richText(notSent), findsNothing);
    });

    testWidgets('sohbetten çıkınca gönderilemeyen mesaj kaybolur', (
      tester,
    ) async {
      await open(tester);
      chat.failures['send'] = AppErrorCode.network;
      await write(tester, 'Merhaba');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await openScreen(
        tester,
        (services, state) =>
            ChatScreen(services: services, state: state, conversationId: 'c1'),
      );
      expect(find.text('Mesaj a'), findsOneWidget);
      expect(find.text('Merhaba'), findsNothing);
    });

    testWidgets('[9] boş mesaj gönderilemez, 2001. karakter yazılamaz', (
      tester,
    ) async {
      await open(tester);
      bool enabled() =>
          tester
              .widget<IconButton>(
                find.ancestor(
                  of: find.byIcon(Icons.send),
                  matching: find.byType(IconButton),
                ),
              )
              .onPressed !=
          null;
      expect(enabled(), isFalse);

      await tester.enterText(input, '   ');
      await tester.pump();
      expect(enabled(), isFalse);

      final full = '😀' * 2000;
      await tester.enterText(input, full);
      await tester.pump();
      expect(enabled(), isTrue);
      await tester.enterText(input, '${full}a');
      await tester.pump();
      expect(tester.widget<TextField>(input).controller!.text, full);
      expect(find.textContaining('/2000'), findsNothing);
    });

    testWidgets('yazma alanı 5 satıra kadar büyür', (tester) async {
      await open(tester);
      final one = tester.getSize(input).height;
      await tester.enterText(input, List.filled(5, 'satır').join('\n'));
      await tester.pumpAndSettle();
      final five = tester.getSize(input).height;
      await tester.enterText(input, List.filled(9, 'satır').join('\n'));
      await tester.pumpAndSettle();

      expect(five, greaterThan(one + 60));
      expect(tester.getSize(input).height, five);
    });

    testWidgets('yukarıda okurken gönderince listenin sonuna gidilir', (
      tester,
    ) async {
      chat.stored = messages(30);
      await open(tester);
      await tester.drag(list, const Offset(0, 500));
      await tester.pumpAndSettle();
      await write(tester, 'Merhaba');
      expect(
        tester.getRect(box('Merhaba')).bottom,
        tester.getRect(list).bottom - 14,
      );
    });
  });

  group('silme', () {
    setUp(() {
      chat.stored = [
        message('a', body: 'Onunki'),
        message(
          'b',
          from: 'elif',
          body: 'Benimki',
          at: DateTime(2026, 12, 20, 14, 20),
        ),
      ];
    });

    Future<void> ask(WidgetTester tester) async {
      await tester.longPress(find.text('Benimki'));
      await tester.pumpAndSettle();
    }

    testWidgets('[25] onaydan sonra yerinde silindiği yazar', (tester) async {
      await open(tester);
      await ask(tester);
      expect(find.text(deleteQuestion), findsOneWidget);
      expect(find.text('Mesaj iki tarafta da silinir.'), findsOneWidget);

      await tester.tap(button('Geri dön'));
      await tester.pumpAndSettle();
      expect(chat.named('delete'), isEmpty);
      expect(find.text('Benimki'), findsOneWidget);

      await ask(tester);
      await tester.tap(button('Sil'));
      await tester.pumpAndSettle();
      expect(chat.named('delete'), ['delete b']);
      expect(find.text('Benimki'), findsNothing);
      expect(find.text('Bu mesaj silindi'), findsOneWidget);
      expect(find.text('14.20'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.longPress(find.text('Bu mesaj silindi'));
      await tester.pumpAndSettle();
      expect(find.text(deleteQuestion), findsNothing);
    });

    testWidgets('[FR-055 AC2] karşı tarafın mesajı silinemez', (tester) async {
      await open(tester);
      await tester.longPress(find.text('Onunki'));
      await tester.pumpAndSettle();
      expect(find.text(deleteQuestion), findsNothing);
    });

    testWidgets('silinemezse mesaj kalır ve hata görünür', (tester) async {
      await open(tester);
      chat.failures['delete'] = AppErrorCode.network;
      await ask(tester);
      await tester.tap(button('Sil'));
      await tester.pumpAndSettle();
      expect(find.text('Benimki'), findsOneWidget);
      expect(find.text(network), findsOneWidget);
    });

    testWidgets('bu arada kaldırıldıysa sohbet eşitlenir', (tester) async {
      await open(tester);
      chat
        ..failures['delete'] = AppErrorCode.stateChanged
        ..save(
          message(
            'b',
            from: 'elif',
            at: DateTime(2026, 12, 20, 14, 20),
            removedAt: DateTime(2026, 12, 20, 14, 25),
          ),
        );
      await ask(tester);
      await tester.tap(button('Sil'));
      await tester.pumpAndSettle();
      expect(find.text(stateChanged), findsOneWidget);
      expect(find.text('Bu mesaj kaldırıldı'), findsOneWidget);
    });
  });

  group('şikâyet', () {
    Future<void> send(WidgetTester tester) async {
      await tapAndSettle(tester, find.text('Spam ya da reklam'));
      await tapAndSettle(tester, button('Gönder'));
    }

    testWidgets('karşı tarafın mesajına uzun basınca pencere açılır', (
      tester,
    ) async {
      await open(tester);
      await tester.longPress(find.text('Mesaj a'));
      await tester.pumpAndSettle();
      expect(find.text('Neden?'), findsOneWidget);
      await send(tester);
      expect(moderation.calls, ['createReport message|a|spam|']);
    });

    testWidgets('üç nokta menüsünden karşı taraf şikâyet edilir', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byTooltip('Diğer seçenekler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Şikâyet et'));
      await tester.pumpAndSettle();
      await send(tester);
      expect(moderation.calls, ['createReport user|selin|spam|']);
    });

    testWidgets('silinen, kaldırılan ve sistem mesajında uzun basma yok', (
      tester,
    ) async {
      final at = DateTime(2026, 12, 20, 14, 20);
      chat.stored = [
        message('a', deletedAt: at),
        message('b', removedAt: at),
        message('c', from: null, body: 'Başvuru kabul edildi.'),
      ];
      await open(tester);
      for (final text in [
        'Bu mesaj silindi',
        'Bu mesaj kaldırıldı',
        'Başvuru kabul edildi.',
      ]) {
        await tester.longPress(find.text(text));
        await tester.pumpAndSettle();
        expect(find.text('Neden?'), findsNothing, reason: text);
      }
    });
  });

  group('engelleme', () {
    testWidgets('engel varsa yazma alanının yerinde nedeni yazar', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      expect(find.text(blockedText), findsOneWidget);
      expect(input, findsNothing);
      expect(find.text('Mesaj a'), findsOneWidget);
    });

    testWidgets('açıkken engellenince gönderim reddedilir, alan kapanır', (
      tester,
    ) async {
      await open(tester);
      chat
        ..blocked = true
        ..failures['send'] = AppErrorCode.forbidden;
      await write(tester, 'Merhaba');
      expect(find.text(blockedText), findsOneWidget);
      expect(input, findsNothing);
      expect(richText(notSent), findsOneWidget);
    });

    testWidgets('başka ekrandan dönünce engel yeniden okunur', (tester) async {
      await open(tester);
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();
      chat.blocked = true;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(blockedText), findsOneWidget);
    });

    final menu = find.byTooltip('Diğer seçenekler');
    final unblock = button('Engeli kaldır');

    /// Engeli oturumdaki kullanıcı, Elif koymuş.
    void blockByMe() {
      chat.blocked = true;
      blocks.blocked = [blockedUser(id: 'selin')];
    }

    Future<void> choose(WidgetTester tester, String option) async {
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    testWidgets('[7] [Engeli kaldır] düğmesini yalnız engelleyen görür', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      expect(find.text(blockedText), findsOneWidget);
      expect(unblock, findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      blockByMe();
      await open(tester);
      expect(find.text(blockedText), findsOneWidget);
      expect(unblock, findsOneWidget);
    });

    testWidgets('metin ile düğme yan yana ve dikey ortalıdır', (tester) async {
      blockByMe();
      await open(tester);
      final text = tester.getRect(find.text(blockedText));
      final action = tester.getRect(unblock);
      expect(text.left, 20);
      expect(action.right, 340);
      expect(action.left - text.right, closeTo(8, 0.01));
      expect(action.center.dy, closeTo(text.center.dy, 0.5));
      expect((action.top, action.bottom), (800 - 10 - 48, 800 - 10));
    });

    testWidgets('%130 ölçekte engel çubuğu taşmaz', (tester) async {
      blockByMe();
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
      expect(tester.getRect(unblock).right, 340);
    });

    testWidgets('menüden engelleyince onaydan sonra yazma alanı kapanır', (
      tester,
    ) async {
      await open(tester);
      await choose(tester, 'Engelle');
      expect(find.text('Bu kişi engellensin mi?'), findsOneWidget);
      await tester.tap(button('Geri dön'));
      await tester.pumpAndSettle();
      expect(blocks.named('block'), isEmpty);
      expect(input, findsOneWidget);

      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(blocks.named('block'), ['block selin']);
      expect(find.text('Kişi engellendi.'), findsOneWidget);
      expect(find.text(blockedText), findsOneWidget);
      expect(unblock, findsOneWidget);
      expect(input, findsNothing);
      expect(find.text('Mesaj a'), findsOneWidget);
    });

    testWidgets('engellenemezse yazma alanı açık kalır', (tester) async {
      blocks.failures['block'] = AppErrorCode.network;
      await open(tester);
      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(input, findsOneWidget);
    });

    testWidgets('karşı taraf engellediyse menüden o da engellenebilir', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(unblock, findsOneWidget);
    });

    for (final (name, tap) in [
      ('çubuktaki düğmeyle', (WidgetTester tester) => tester.tap(unblock)),
      ('menüden', (WidgetTester tester) => choose(tester, 'Engeli kaldır')),
    ]) {
      testWidgets('engel $name onaysız kalkar, yazma alanı açılır', (
        tester,
      ) async {
        blockByMe();
        await open(tester);
        chat.blocked = false;
        await tap(tester);
        await tester.pumpAndSettle();
        expect(blocks.named('unblock'), ['unblock selin']);
        expect(find.text('Engel kaldırıldı.'), findsOneWidget);
        expect(find.text(blockedText), findsNothing);
        expect(input, findsOneWidget);

        await tester.tap(menu);
        await tester.pumpAndSettle();
        expect(find.text('Engelle'), findsOneWidget);
      });
    }

    testWidgets('kaldırma sürerken düğme pasiftir; hatada yeniden denenir', (
      tester,
    ) async {
      blockByMe();
      await open(tester);
      blocks
        ..pending['unblock'] = Completer()
        ..failures['unblock'] = AppErrorCode.network;
      await tester.tap(unblock);
      await tester.pump();
      expect(isEnabled(tester, unblock), isFalse);

      blocks.pending.remove('unblock')!.complete();
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.text(blockedText), findsOneWidget);
      expect(isEnabled(tester, unblock), isTrue);
    });

    testWidgets('kaldırma sürerken menüden ikinci istek gitmez', (
      tester,
    ) async {
      blockByMe();
      await open(tester);
      blocks.pending['unblock'] = Completer();
      await tester.tap(unblock);
      await tester.pump();
      await choose(tester, 'Engeli kaldır');
      expect(blocks.named('unblock'), hasLength(1));

      blocks.pending.remove('unblock')!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('iki taraf da engellediyse kendi engeli kalkar, sohbet '
        'kapalı kalır', (tester) async {
      blockByMe();
      await open(tester);
      await tester.tap(unblock);
      await tester.pumpAndSettle();
      expect(find.text('Engel kaldırıldı.'), findsOneWidget);
      expect(find.text(blockedText), findsOneWidget);
      expect(unblock, findsNothing);
      expect(input, findsNothing);
    });

    testWidgets('kalkan engelden sonra durum okunamazsa yazma alanı açılır', (
      tester,
    ) async {
      blockByMe();
      await open(tester);
      chat.failures['isBlocked'] = AppErrorCode.network;
      await tester.tap(unblock);
      await tester.pumpAndSettle();
      expect(input, findsOneWidget);
    });

    testWidgets('[9] kapalı sohbete mesaj gelince engel yeniden denetlenir', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      chat.calls.clear();

      // Kart engel sürerken de gelir; sohbet kapalı kalır.
      await emit(
        tester,
        message('b', from: null, at: DateTime(2026, 12, 20, 14, 20)),
      );
      expect(chat.named('isBlocked'), hasLength(1));
      expect(find.text(blockedText), findsOneWidget);

      chat.blocked = false;
      await emit(tester, message('c', at: DateTime(2026, 12, 20, 14, 21)));
      expect(chat.named('isBlocked'), hasLength(2));
      expect(find.text(blockedText), findsNothing);
      expect(input, findsOneWidget);

      // Açık sohbette mesaj gelince denetlenmez.
      await emit(tester, message('d', at: DateTime(2026, 12, 20, 14, 22)));
      expect(chat.named('isBlocked'), hasLength(2));
    });

    testWidgets('kapalı sohbette mesaj silinince engel denetlenmez', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      chat.calls.clear();
      await emit(tester, message('a', deletedAt: DateTime(2026, 12, 20, 15)));
      expect(find.text('Bu mesaj silindi'), findsOneWidget);
      expect(chat.named('isBlocked'), isEmpty);
    });

    testWidgets('[9] uygulama öne gelince engel yeniden denetlenir', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      background(tester);
      chat.blocked = false;
      foreground(tester);
      await tester.pumpAndSettle();
      expect(input, findsOneWidget);

      background(tester);
      chat.blocked = true;
      foreground(tester);
      await tester.pumpAndSettle();
      expect(find.text(blockedText), findsOneWidget);
    });

    testWidgets('denetlenemezse çubuk değişmez, hata da görünmez', (
      tester,
    ) async {
      chat.blocked = true;
      await open(tester);
      chat
        ..blocked = false
        ..failures['isBlocked'] = AppErrorCode.network;
      await emit(tester, message('b', at: DateTime(2026, 12, 20, 14, 20)));
      expect(find.text(blockedText), findsOneWidget);
      expect(find.text(network), findsNothing);
    });

    testWidgets('engellemeden önce istenen denetimin yanıtı atılır', (
      tester,
    ) async {
      await open(tester);
      chat.pending['isBlocked'] = Completer();
      background(tester);
      foreground(tester);
      await tester.pumpAndSettle();
      await choose(tester, 'Engelle');
      await tester.tap(button('Engelle'));
      await tester.pumpAndSettle();
      expect(find.text(blockedText), findsOneWidget);

      chat.pending.remove('isBlocked')!.complete();
      await tester.pumpAndSettle();
      expect(find.text(blockedText), findsOneWidget);
    });

    testWidgets('engel okunana kadar menüde engelleme seçeneği yoktur', (
      tester,
    ) async {
      blocks.pending['isBlockedByMe'] = Completer();
      blockByMe();
      await open(tester, settle: false);
      await tester.tap(menu);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Şikâyet et'), findsOneWidget);
      expect(find.text('Engelle'), findsNothing);
      expect(find.text('Engeli kaldır'), findsNothing);

      blocks.pending.remove('isBlockedByMe')!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('engel okunamazsa sohbet yerine hata görünür', (tester) async {
      blocks.failures['isBlockedByMe'] = AppErrorCode.network;
      await open(tester);
      expect(find.text(network), findsOneWidget);
      await tester.tap(button('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.text('Mesaj a'), findsOneWidget);
    });
  });

  group('rezervasyon detayı', () {
    setUp(() {
      chat
        ..stored = [message('a', from: null, body: 'Başvuru kabul edildi.')]
        ..conversations = [conversation('c1')];
    });

    testWidgets('[17] karta dokununca ilgili rezervasyon açılır', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.byType(SystemMessageCard));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<BookingDetailScreen>(find.byType(BookingDetailScreen))
            .bookingId,
        'a',
      );
    });

    testWidgets('[24] detaydaki sohbet simgesi açık sohbete döner', (
      tester,
    ) async {
      state = await pumpApp(
        tester,
        auth,
        chat: chat,
        bookings: FakeBookingService()
          ..bookings = [booking(status: BookingStatus.accepted)],
      );
      state.selectTab(AppState.chatTab);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();
      chat.unreadCount = 4;

      await tester.tap(find.byType(SystemMessageCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sohbet'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen, skipOffstage: false), findsOneWidget);
      expect(
        find.byType(BookingDetailScreen, skipOffstage: false),
        findsNothing,
      );
      expect(chat.named('watch'), hasLength(1));

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(ConversationsScreen), findsOneWidget);
      expect(find.byType(ChatScreen, skipOffstage: false), findsNothing);
      expect(state.unreadMessages, 4);

      // Kapanan sohbet yeniden açılabilir.
      await tester.tap(find.text('Selin Koç'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsOneWidget);
    });

    testWidgets('sohbet açık değilse simge onu açar', (tester) async {
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await openScreen(
        tester,
        (services, state) => BookingDetailScreen(
          services: services,
          state: state,
          bookingId: 'a',
        ),
      );
      await tester.tap(find.byTooltip('Sohbet'));
      await tester.pumpAndSettle();
      expect(chat.named('findConversation'), ['findConversation selin']);
      expect(find.byType(ChatScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailScreen), findsOneWidget);
    });

    testWidgets('sohbet bulunamazsa hata görünür', (tester) async {
      chat.failures['findConversation'] = AppErrorCode.network;
      await open(tester);
      await tester.tap(find.byType(SystemMessageCard));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Sohbet'));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.byType(BookingDetailScreen), findsOneWidget);
    });
  });
}
