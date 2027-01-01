import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/models/pending_adjustment.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/app_services.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../support/fake_admin_service.dart';
import '../support/fake_auth_service.dart';
import '../support/fake_block_service.dart';
import '../support/fake_booking_service.dart';
import '../support/fake_chat_service.dart';
import '../support/fake_economy_service.dart';
import '../support/fake_favorite_service.dart';
import '../support/fake_game_service.dart';
import '../support/fake_home_service.dart';
import '../support/fake_listing_service.dart';
import '../support/fake_moderation_service.dart';
import '../support/fake_notification_service.dart';
import '../support/fake_photo_service.dart';
import '../support/fake_profile_service.dart';
import '../support/fake_wallet_service.dart';

const suspended = 'Hesabın askıya alındı. Giriş yapamazsın.';
const lost = 'Oturumun kapandı. Yeniden giriş yap.';

void main() {
  late FakeAuthService auth;
  late FakeWalletService wallet;
  late FakePhotoService photos;
  late FakeChatService chat;
  late FakeNotificationService notifications;
  late FakePendingAdjustmentStore adjustments;
  late AppState state;

  void create({bool hasSession = true}) {
    auth = FakeAuthService(hasSession: hasSession);
    wallet = FakeWalletService();
    photos = FakePhotoService();
    chat = FakeChatService();
    notifications = FakeNotificationService();
    adjustments = FakePendingAdjustmentStore();
    state = AppState(
      AppServices(
        auth: auth,
        wallet: wallet,
        economy: FakeEconomyService(),
        profiles: FakeProfileService(),
        photos: photos,
        listings: FakeListingService(),
        favorites: FakeFavoriteService(),
        bookings: FakeBookingService(),
        chat: chat,
        games: FakeGameService(),
        notifications: notifications,
        home: FakeHomeService(),
        moderation: FakeModerationService(),
        blocks: FakeBlockService(),
        admin: FakeAdminService(),
        pendingAdjustments: adjustments,
      ),
    );
    addTearDown(state.dispose);
  }

  void expectSignedOut({required String? notice}) {
    expect(state.status, SessionStatus.signedOut);
    expect(state.profile, isNull);
    expect(state.roles, isEmpty);
    expect(state.balance, isNull);
    expect(state.unreadMessages, 0);
    expect(state.unreadNotifications, 0);
    expect(state.signupBonus, 0);
    expect(state.selectedTab, 0);
    expect(state.loginNotice, notice);
    expect(auth.hasSession, isFalse);
    expect(photos.calls.last, 'clear');
  }

  Future<void> resume() async {
    for (final next in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      WidgetsBinding.instance.handleAppLifecycleStateChanged(next);
    }
    await pumpEventQueue();
  }

  group('okunmamış mesajlar', () {
    test('açılışta, sekme değişince ve öne gelince okunur', () async {
      create();
      chat.unreadCount = 3;
      await state.openSession();
      expect(state.unreadMessages, 3);

      chat.unreadCount = 5;
      state.selectTab(AppState.chatTab);
      await pumpEventQueue();
      expect(state.unreadMessages, 5);

      chat.unreadCount = 0;
      await resume();
      expect(state.unreadMessages, 0);
    });

    test('okunamazsa eski sayı kalır', () async {
      create();
      chat.unreadCount = 3;
      await state.openSession();
      chat
        ..unreadCount = 4
        ..failures['fetchUnreadCount'] = AppErrorCode.network;
      await state.refreshCounters();
      expect(state.unreadMessages, 3);
    });

    test('geç gelen eski yanıt yeniyi ezmez', () async {
      create();
      await state.openSession();
      final late = chat.pending['fetchUnreadCount'] = Completer();
      chat.unreadCount = 7;
      final old = state.refreshCounters();
      chat
        ..pending.remove('fetchUnreadCount')
        ..unreadCount = 1;
      await state.refreshCounters();
      late.complete();
      await old;
      expect(state.unreadMessages, 1);
    });

    test('oturum kapanınca sıfırlanır, yoldaki yanıt atılır', () async {
      create();
      chat.unreadCount = 3;
      await state.openSession();
      final late = chat.pending['fetchUnreadCount'] = Completer();
      final old = state.refreshCounters();
      auth.failures['checkSession'] = AppErrorCode.accountSuspended;
      await resume();
      expect(state.unreadMessages, 0);
      late.complete();
      await old;
      expect(state.unreadMessages, 0);
    });
  });

  test('bildirim sayısı açılışta okunur, oturum kapanınca sıfırlanır', () async {
    create();
    notifications.stored = [
      messageNotification(),
      notification('n1', 'booking_accepted'),
      notification('n2', 'booking_rejected', read: true),
    ];
    await state.openSession();
    expect(state.unreadNotifications, 2);

    notifications.stored = [messageNotification()];
    await resume();
    expect(state.unreadNotifications, 1);

    // Bir sayı okunamasa da ötekiler yenilenir; yalnız bakiyenin hatası döner.
    wallet.balance = 70;
    notifications.failures['fetchUnreadCount'] = AppErrorCode.network;
    expect(await state.refreshCounters(), isNull);
    expect(state.unreadNotifications, 1);
    expect(state.balance, 70);
    wallet.failures['fetchBalance'] = AppErrorCode.network;
    expect((await state.refreshCounters())?.code, AppErrorCode.network);

    await state.signOut();
    expect(state.unreadNotifications, 0);
  });

  group('openSession', () {
    test('oturum yoksa giriş ekranına geçer, istek göndermez', () async {
      create(hasSession: false);
      expect(state.status, SessionStatus.loading);

      await state.openSession();

      expectSignedOut(notice: null);
      expect(auth.calls, isEmpty);
    });

    test('profili ve rolleri okuyup kabuğu açar', () async {
      create();
      auth.roles = ['student', 'admin'];

      await state.openSession();

      expect(state.status, SessionStatus.signedIn);
      expect(state.profile?.fullName, 'Elif Aydın');
      expect(state.roles, {'student', 'admin'});
      expect(state.isAdmin, isTrue);
      expect(state.isStaff, isTrue);
    });

    test('moderatör yönetici değildir, öğrenci ikisi de değildir', () async {
      create();
      auth.roles = ['student', 'moderator'];
      await state.openSession();
      expect((state.isAdmin, state.isStaff), (false, true));

      auth.roles = ['student'];
      await state.openSession();
      expect((state.isAdmin, state.isStaff), (false, false));
    });

    test('askıdaki hesabın oturumunu kapatır ve nedenini yazar', () async {
      create();
      auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;

      await state.openSession();

      expectSignedOut(notice: suspended);
      expect(auth.calls, ['fetchProfile', 'signOut']);
    });

    test('bağlantı hatası oturumu kapatmaz; yeniden denenebilir', () async {
      create();
      auth.failures['fetchRoles'] = AppErrorCode.network;

      await state.openSession();
      expect(state.status, SessionStatus.failed);
      expect(state.sessionError?.code, AppErrorCode.network);
      expect(auth.hasSession, isTrue);

      final seen = <SessionStatus>[];
      state.addListener(() => seen.add(state.status));
      await state.openSession();
      // Son üçü, okunan bakiyenin ve iki okunmamış sayısının bildirimidir.
      expect(seen, [
        SessionStatus.loading,
        SessionStatus.signedIn,
        SessionStatus.signedIn,
        SessionStatus.signedIn,
        SessionStatus.signedIn,
      ]);
    });

    test(
      'yenilenemeyen kayıtlı oturum giriş ekranını ve nedenini açar',
      () async {
        create();
        final reading = auth.pending['fetchProfile'] = Completer();
        auth.failures['fetchProfile'] = AppErrorCode.unexpected;

        final opening = state.openSession();
        auth.loseSession();
        reading.complete();
        await opening;
        await pumpEventQueue();

        expectSignedOut(notice: lost);
      },
    );
  });

  group('açık oturum', () {
    setUp(() async {
      create();
      await state.openSession();
      state.selectTab(3);
      // Sekme değişiminin başlattığı bakiye isteği bitsin.
      await pumpEventQueue();
      auth.calls.clear();
    });

    test('[FR-004 AC2] signOut her şeyi başlangıç değerine döndürür', () async {
      await state.signOut();

      expectSignedOut(notice: null);
      expect(auth.calls, ['signOut']);
    });

    test(
      'signOut sunucunun yanıtını beklemeden giriş ekranına geçer',
      () async {
        final closing = auth.pending['signOut'] = Completer();

        final signingOut = state.signOut();
        expectSignedOut(notice: null);

        closing.complete();
        await signingOut;
      },
    );

    test('[FR-004 AC3] sunucuda geçersiz olunca nedenini yazar', () async {
      auth.loseSession();
      await pumpEventQueue();

      expectSignedOut(notice: lost);
    });

    test('öne gelince askıyı denetler ve oturumu bir kez kapatır', () async {
      auth.failures['checkSession'] = AppErrorCode.accountSuspended;

      await resume();
      auth.onAccountSuspended!();

      expectSignedOut(notice: suspended);
      expect(auth.calls, ['checkSession', 'signOut']);
    });

    test('öne gelince oluşan bağlantı hatası oturumu kapatmaz', () async {
      auth.failures['checkSession'] = AppErrorCode.network;

      await resume();

      expect(auth.calls, ['checkSession']);
      expect(state.status, SessionStatus.signedIn);
      expect(state.selectedTab, 3);
    });

    test('refreshProfile profili yeniler; okunamazsa eskisi kalır', () async {
      var notified = 0;
      state.addListener(() => notified++);

      await state.refreshProfile();
      expect(notified, 1);

      auth.failures['fetchProfile'] = AppErrorCode.network;
      await expectLater(state.refreshProfile(), throwsA(isA<AppException>()));
      expect(state.profile, elif);
      expect(state.status, SessionStatus.signedIn);
    });

    test('çıkıştan sonra gelen profil yazılmaz', () async {
      final reading = auth.pending['fetchProfile'] = Completer<void>();
      final refreshing = state.refreshProfile();
      await state.signOut();
      reading.complete();
      await refreshing;
      expect(state.profile, isNull);
    });
  });

  test('oturum kapalıyken öne gelince denetim yapılmaz', () async {
    create(hasSession: false);
    await state.openSession();

    await resume();

    expect(auth.calls, isEmpty);
    expect(wallet.calls, isEmpty);
  });

  group('başlangıç bonusu', () {
    setUp(() {
      create();
      auth.profile = newcomer;
    });

    test('verilmemişse yüklenir ve bakiye ondan sonra okunur', () async {
      await state.openSession();

      expect(state.signupBonus, 50);
      expect(wallet.calls, ['claimSignupBonus', 'fetchBalance']);

      await state.signOut();
      expectSignedOut(notice: null);
    });

    test('verilmişse istenmez', () async {
      auth.profile = elif;

      await state.openSession();

      expect(state.signupBonus, 0);
      expect(wallet.calls, ['fetchBalance']);
    });

    test('[FR-006] yüklenemezse oturum açılır, sonraki açılışta yeniden '
        'denenir', () async {
      wallet.failures['claimSignupBonus'] = AppErrorCode.network;

      await state.openSession();
      expect(state.status, SessionStatus.signedIn);
      expect(state.signupBonus, 0);

      wallet.calls.clear();
      await state.openSession();
      expect(state.signupBonus, 50);
      expect(wallet.calls, contains('claimSignupBonus'));
    });

    test('yüklenirken kapanan oturum yeniden açılmaz', () async {
      final claiming = wallet.pending['claimSignupBonus'] = Completer();

      final opening = state.openSession();
      await pumpEventQueue();
      await state.signOut();
      claiming.complete();
      await opening;

      expectSignedOut(notice: null);
    });
  });

  group('bakiye', () {
    setUp(() => create());

    test('oturum açılınca okunur', () async {
      expect(state.balance, isNull);
      await state.openSession();
      expect(state.balance, 240);
    });

    test('sekme değişince ve uygulama öne gelince yenilenir', () async {
      await state.openSession();

      wallet.balance = 238;
      state.selectTab(1);
      await pumpEventQueue();
      expect(state.balance, 238);

      wallet.balance = 188;
      await resume();
      expect(state.balance, 188);

      wallet.calls.clear();
      state.selectTab(1);
      await pumpEventQueue();
      expect(wallet.calls, isEmpty);
    });

    test('yenilenemezse eski değer kalır ve oturum açık kalır', () async {
      await state.openSession();
      wallet
        ..balance = 1
        ..failures['fetchBalance'] = AppErrorCode.network;

      final error = await state.refreshBalance();

      expect(error?.code, AppErrorCode.network);
      expect(state.balance, 240);
      expect(state.status, SessionStatus.signedIn);
    });

    test('hiç okunamadıysa null kalır; kabuk yine açılır', () async {
      wallet.failures['fetchBalance'] = AppErrorCode.network;

      await state.openSession();
      expect(state.balance, isNull);
      expect(state.status, SessionStatus.signedIn);

      expect(await state.refreshBalance(), isNull);
      expect(state.balance, 240);
    });

    test('geç gelen eski yanıt yeni bakiyenin yerine geçmez', () async {
      await state.openSession();
      final slow = wallet.pending['fetchBalance'] = Completer();
      wallet.balance = 100;
      final old = state.refreshBalance();
      wallet.pending.clear();
      wallet.balance = 200;
      await state.refreshBalance();

      slow.complete();
      await old;

      expect(state.balance, 200);
    });

    test('kapanan oturumun yanıtı sonraki oturuma yazılmaz', () async {
      await state.openSession();
      final slow = wallet.pending['fetchBalance'] = Completer();
      final old = state.refreshBalance();
      await state.signOut();
      expect(state.balance, isNull);

      auth.hasSession = true;
      wallet
        ..pending.clear()
        ..failures['fetchBalance'] = AppErrorCode.network;
      await state.openSession();
      wallet.failures.clear();
      slow.complete();
      await old;

      expect(state.balance, isNull);
    });
  });

  group('bekleyen kredi düzeltmeleri', () {
    const first = PendingAdjustment(
      userId: 'can',
      requestId: 'ilk',
      amount: 25,
      note: 'Ödül',
    );
    const second = PendingAdjustment(
      userId: 'can',
      requestId: 'ikinci',
      amount: -5,
      note: 'Düzeltme',
    );
    final throwsUnexpected = throwsA(
      isA<AppException>().having(
        (error) => error.code,
        'code',
        AppErrorCode.unexpected,
      ),
    );

    setUp(() {
      create();
      auth.roles = ['student', 'admin'];
      adjustments.rows['elif'] = [first];
    });

    test('admin oturumu açılınca bir kez okunur', () async {
      await state.openSession();
      expect(adjustments.calls, ['load elif']);

      expect(await state.pendingAdjustment('can'), same(first));
      expect(await state.pendingAdjustment('onur'), isNull);
      expect(adjustments.calls, ['load elif']);
    });

    test('admin olmayanda okunmaz', () async {
      auth.roles = ['student', 'moderator'];
      await state.openSession();
      expect(adjustments.calls, isEmpty);
    });

    test('okunamazsa oturum yine açılır, sonra yeniden okunur', () async {
      adjustments.outages['load'] = AppErrorCode.unexpected;
      await state.openSession();
      expect(state.profile, isNotNull);
      await expectLater(state.pendingAdjustment('can'), throwsUnexpected);

      adjustments.outages.clear();
      expect(await state.pendingAdjustment('can'), same(first));
    });

    test('yazılamayan kayıt bellekte de kalmaz', () async {
      adjustments.rows.clear();
      await state.openSession();
      adjustments.failures['save'] = AppErrorCode.unexpected;
      await expectLater(state.savePendingAdjustment(first), throwsUnexpected);
      expect(await state.pendingAdjustment('can'), isNull);

      await state.savePendingAdjustment(first);
      expect(await state.pendingAdjustment('can'), same(first));
      expect(adjustments.of('elif'), [first]);
    });

    test('geç gelen sonuç daha yeni kaydı silmez', () async {
      await state.openSession();
      await state.savePendingAdjustment(second);

      await state.removePendingAdjustment(first);
      expect(await state.pendingAdjustment('can'), same(second));
      expect(adjustments.of('elif'), [second]);

      await state.removePendingAdjustment(second);
      expect(await state.pendingAdjustment('can'), isNull);
      expect(adjustments.of('elif'), isEmpty);
    });

    test('silinemeyen kayıt kalır', () async {
      await state.openSession();
      adjustments.failures['remove'] = AppErrorCode.unexpected;
      await state.removePendingAdjustment(first);
      expect(await state.pendingAdjustment('can'), same(first));
    });

    test('çıkışta bellekten silinir, telefonda kalır', () async {
      await state.openSession();
      await state.signOut();
      expect(await state.pendingAdjustment('can'), isNull);
      await expectLater(state.savePendingAdjustment(second), throwsUnexpected);
      await state.removePendingAdjustment(first);
      expect(adjustments.of('elif'), [first]);

      auth.hasSession = true;
      await state.openSession();
      expect(await state.pendingAdjustment('can'), same(first));
    });

    test('okunurken kapanan oturumun kayıtları sonrakine geçmez', () async {
      final slow = adjustments.pending['load'] = Completer();
      final opening = state.openSession();
      await pumpEventQueue();
      await state.signOut();
      slow.complete();
      await opening;
      expect(await state.pendingAdjustment('can'), isNull);
    });
  });

  test('openListings İlanlar sekmesini istenen türle açar', () async {
    create();
    await state.openSession();
    expect(state.listingsRequest, isNull);
    var changes = 0;
    state.addListener(() => changes++);

    state.openListings(type: ListingType.request);
    final first = state.listingsRequest;
    expect(state.selectedTab, AppState.listingsTab);
    expect(first!.type, ListingType.request);
    expect(changes, 1);

    // Sekme zaten açıkken de, aynı türle de yeni bir istektir.
    state.openListings(type: ListingType.request);
    expect(state.listingsRequest, isNot(same(first)));
    expect(changes, 2);

    state.openListings();
    expect(state.listingsRequest!.type, isNull);

    await state.signOut();
    expect(state.listingsRequest, isNull);
  });

  test('clearLoginNotice nedeni siler', () async {
    create();
    auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;
    await state.openSession();

    state.clearLoginNotice();

    expect(state.loginNotice, isNull);
  });
}
