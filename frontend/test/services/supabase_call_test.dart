import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/supabase_call.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Matcher throwsCode(AppErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

Future<void> guardError(Object error) => guard<void>(() async => throw error);

void main() {
  test('başarılı çağrının sonucu aynen döner', () async {
    expect(await guard(() async => 42), 42);
  });

  group('zaman aşımı', () {
    testWidgets('10 saniyede sonuçlanmayan çağrı network olur ve yinelenmez', (
      tester,
    ) async {
      var calls = 0;
      Object? error;
      unawaited(
        guard<void>(() {
          calls++;
          return Completer<void>().future;
        }).catchError((Object e) {
          error = e;
        }),
      );

      await tester.pump(const Duration(milliseconds: 9999));
      expect(error, isNull);

      await tester.pump(const Duration(milliseconds: 1));
      expect(
        error,
        isA<AppException>().having((e) => e.code, 'code', AppErrorCode.network),
      );

      await tester.pump(const Duration(minutes: 1));
      expect(calls, 1);
    });

    testWidgets('sınırı verilen çağrı o süre dolunca biter', (tester) async {
      Object? error;
      unawaited(
        guard<void>(
          () => Completer<void>().future,
          timeout: const Duration(seconds: 30),
        ).catchError((Object e) {
          error = e;
        }),
      );

      await tester.pump(const Duration(milliseconds: 29999));
      expect(error, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(
        error,
        isA<AppException>().having((e) => e.code, 'code', AppErrorCode.network),
      );
    });
  });

  group('bağlantı hatası', () {
    for (final error in <Object>[
      TimeoutException('deneme'),
      const SocketException('deneme'),
      AuthRetryableFetchException(),
    ]) {
      test('${error.runtimeType} network olur', () {
        expect(guardError(error), throwsCode(AppErrorCode.network));
      });
    }
  });

  group('Postgres hatası', () {
    const messages = {
      'insufficient_balance': AppErrorCode.insufficientBalance,
      'price_changed': AppErrorCode.priceChanged,
      'capacity_full': AppErrorCode.capacityFull,
      'state_changed': AppErrorCode.stateChanged,
      'puzzle_expired': AppErrorCode.puzzleExpired,
      'account_suspended': AppErrorCode.accountSuspended,
      'forbidden': AppErrorCode.forbidden,
      'invalid_input': AppErrorCode.invalidInput,
      'credit_limit_exceeded': AppErrorCode.creditLimitExceeded,
    };
    for (final MapEntry(key: message, value: code) in messages.entries) {
      test('$message mesajı ${code.name} olur', () {
        expect(
          guardError(PostgrestException(message: message, code: 'P0001')),
          throwsCode(code),
        );
      });
    }

    const sqlStates = {
      '42501': AppErrorCode.forbidden,
      '23514': AppErrorCode.invalidInput,
      '23502': AppErrorCode.invalidInput,
      '22P02': AppErrorCode.invalidInput,
      '23505': AppErrorCode.alreadyExists,
      '22003': AppErrorCode.creditLimitExceeded,
    };
    for (final MapEntry(key: sqlState, value: code) in sqlStates.entries) {
      test('$sqlState kodu ${code.name} olur', () {
        expect(
          guardError(PostgrestException(message: 'ham metin', code: sqlState)),
          throwsCode(code),
        );
      });
    }

    test('sabit mesaj SQLSTATE kodundan önce gelir', () {
      expect(
        guardError(
          const PostgrestException(message: 'state_changed', code: '42501'),
        ),
        throwsCode(AppErrorCode.stateChanged),
      );
    });

    test('sabit kodu içeren ama ona eşit olmayan mesaj tanınmaz', () {
      expect(
        guardError(
          const PostgrestException(message: 'x state_changed', code: 'P0001'),
        ),
        throwsCode(AppErrorCode.unexpected),
      );
    });
  });

  test('tanınmayan hata unexpected olur', () {
    expect(guardError(StateError('x')), throwsCode(AppErrorCode.unexpected));
  });

  group('Auth hatası', () {
    const error = AuthApiException('ham metin', code: 'otp_expired');

    test('eşleyicinin verdiği kod kullanılır', () {
      expect(
        guard<void>(
          () async => throw error,
          onAuthError: (e) =>
              e.code == 'otp_expired' ? AppErrorCode.invalidInput : null,
        ),
        throwsCode(AppErrorCode.invalidInput),
      );
    });

    test('eşleyici null dönerse ya da yoksa unexpected olur', () {
      expect(
        guard<void>(() async => throw error, onAuthError: (_) => null),
        throwsCode(AppErrorCode.unexpected),
      );
      expect(guardError(error), throwsCode(AppErrorCode.unexpected));
    });

    test('sunucunun yanıtladığı hata bağlantı hatası sayılmaz', () {
      final answered = AuthRetryableFetchException(statusCode: '500');
      expect(guardError(answered), throwsCode(AppErrorCode.unexpected));
    });

    test('bağlantı hatası eşleyiciye sorulmaz', () async {
      var asked = false;
      await expectLater(
        guard<void>(
          () async => throw AuthRetryableFetchException(),
          onAuthError: (_) {
            asked = true;
            return AppErrorCode.invalidInput;
          },
        ),
        throwsCode(AppErrorCode.network),
      );
      expect(asked, isFalse);
    });
  });

  group('Storage hatası', () {
    for (final status in ['401', '403', '404']) {
      test('$status oturum denetimini bir kez bekler', () async {
        var checks = 0;
        await expectLater(
          guard<void>(
            () async => throw StorageException('x', statusCode: status),
            onStorageAccessDenied: () async {
              await Future<void>.delayed(Duration.zero);
              checks++;
            },
          ),
          throwsCode(AppErrorCode.unexpected),
        );
        expect(checks, 1);
      });
    }

    test('denetimin bulduğu askı aynı hatayla yayılır', () async {
      const suspended = AppException(AppErrorCode.accountSuspended);
      var notified = 0;
      await expectLater(
        guard<void>(
          () async => throw const StorageException('x', statusCode: '403'),
          onStorageAccessDenied: () async => throw suspended,
          onAccountSuspended: () => notified++,
        ),
        throwsA(same(suspended)),
      );
      expect(notified, 0);
    });

    test('denetim sonuç vermezse ilk ret unexpected kalır', () async {
      for (final failure in <Object>[
        const AppException(AppErrorCode.network),
        StateError('x'),
      ]) {
        await expectLater(
          guard<void>(
            () async => throw const StorageException('x', statusCode: '401'),
            onStorageAccessDenied: () async => throw failure,
          ),
          throwsCode(AppErrorCode.unexpected),
        );
      }
    });

    test('409, 413, 415 ve diğerleri denetim başlatmaz', () async {
      Future<void> check(String? status, AppErrorCode code) async {
        var checks = 0;
        await expectLater(
          guard<void>(
            () async => throw StorageException('x', statusCode: status),
            onStorageAccessDenied: () async => checks++,
          ),
          throwsCode(code),
        );
        expect(checks, 0);
      }

      await check('409', AppErrorCode.alreadyExists);
      await check('413', AppErrorCode.invalidInput);
      await check('415', AppErrorCode.invalidInput);
      await check('500', AppErrorCode.unexpected);
      await check(null, AppErrorCode.unexpected);
    });
  });

  group('askı', () {
    const suspended = PostgrestException(message: 'account_suspended');

    test('onAccountSuspended bir kez çağrılır', () async {
      var notified = 0;
      await expectLater(
        guard<void>(
          () async => throw suspended,
          onAccountSuspended: () => notified++,
        ),
        throwsCode(AppErrorCode.accountSuspended),
      );
      expect(notified, 1);
    });

    test('iç içe çağrılarda yalnız hatayı üreten çağrı bildirir', () async {
      var inner = 0;
      var outer = 0;
      await expectLater(
        guard<void>(
          () => guard<void>(
            () async => throw suspended,
            onAccountSuspended: () => inner++,
          ),
          onAccountSuspended: () => outer++,
        ),
        throwsCode(AppErrorCode.accountSuspended),
      );
      expect((inner, outer), (1, 0));
    });

    test('başka hatada çağrılmaz', () async {
      var notified = 0;
      await expectLater(
        guard<void>(
          () async => throw const PostgrestException(message: 'forbidden'),
          onAccountSuspended: () => notified++,
        ),
        throwsCode(AppErrorCode.forbidden),
      );
      expect(notified, 0);
    });
  });
}
