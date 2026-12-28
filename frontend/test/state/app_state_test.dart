import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/app_services.dart';
import 'package:kampusmentor/state/app_state.dart';

import '../support/fake_auth_service.dart';

const suspended = 'Hesabın askıya alındı. Giriş yapamazsın.';
const lost = 'Oturumun kapandı. Yeniden giriş yap.';

void main() {
  late FakeAuthService auth;
  late AppState state;

  void create({bool hasSession = true}) {
    auth = FakeAuthService(hasSession: hasSession);
    state = AppState(AppServices(auth: auth));
    addTearDown(state.dispose);
  }

  void expectSignedOut({required String? notice}) {
    expect(state.status, SessionStatus.signedOut);
    expect(state.profile, isNull);
    expect(state.roles, isEmpty);
    expect(state.selectedTab, 0);
    expect(state.loginNotice, notice);
    expect(auth.hasSession, isFalse);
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
      expect(seen, [SessionStatus.loading, SessionStatus.signedIn]);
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
  });

  test('oturum kapalıyken öne gelince denetim yapılmaz', () async {
    create(hasSession: false);
    await state.openSession();

    await resume();

    expect(auth.calls, isEmpty);
  });

  test('clearLoginNotice nedeni siler', () async {
    create();
    auth.failures['fetchProfile'] = AppErrorCode.accountSuspended;
    await state.openSession();

    state.clearLoginNotice();

    expect(state.loginNotice, isNull);
  });
}
