import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/department.dart';
import 'package:kampusmentor/models/pending_adjustment.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/screens/admin/users_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/widgets/app_segment.dart';

import '../../support/fake_admin_service.dart';
import '../../support/fake_auth_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const unexpected = 'Bir şeyler ters gitti. Tekrar dene.';
const changed = 'Bu arada durum değişti. Ekran yenilendi.';
const limit = 'Kredi tutarı desteklenen sınırı aşıyor.';
const uncertain = 'Önceki düzeltmenin sonucu doğrulanamadı.';
const checking = 'Düzeltme denetleniyor.';
const adjusted = 'Kredi düzeltildi.';
const notWhole = '1 ya da daha büyük bir tam sayı yaz.';
const title = 'Kredi düzelt: Can Demir';

/// Uygulamanın önceki açılışından kalan düzeltme.
const earlier = PendingAdjustment(
  userId: 'can',
  requestId: 'onceki',
  amount: -25,
  note: 'Yanlış ödül',
);

const nil = Profile(
  id: 'nil',
  fullName: 'Nil Er',
  university: university,
  department: Department(id: 'd1', name: 'Fizik'),
  classYear: 2,
  bio: null,
  avatarUrl: null,
  ratingAvg: 0,
  ratingCount: 0,
  currentStreak: 0,
  lastPlayDate: null,
  signupBonusGiven: true,
);

void main() {
  late FakeAdminService admin;
  late FakePendingAdjustmentStore store;
  late FakeWalletService wallet;
  late AppState state;

  setUp(() {
    admin = FakeAdminService();
    store = FakePendingAdjustmentStore();
    wallet = FakeWalletService();
  });

  final userSheet = find.byType(BottomSheet).first;

  /// Uygulamayı adminin oturumuyla açar ve kullanıcının penceresine gelir.
  Future<void> openUser(
    WidgetTester tester, {
    String name = 'Can Demir',
    Profile profile = elif,
    double scale = 1,
  }) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true)
        ..profile = profile
        ..roles = ['student', 'admin'],
      admin: admin,
      wallet: wallet,
      pendingAdjustments: store,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => UsersScreen(services: services, state: state),
    );
    await tapAndSettle(tester, find.text(name));
  }

  Future<void> openSheet(WidgetTester tester) =>
      tapAndSettle(tester, button('Kredi düzelt'));

  Future<void> fill(
    WidgetTester tester, {
    String amount = '25',
    String note = 'Test düzeltmesi',
    bool removes = false,
  }) async {
    if (removes) await tapAndSettle(tester, find.text('Çıkar'));
    await tester.enterText(field('Kredi'), amount);
    await tester.enterText(field('Gerekçe'), note);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) =>
      tapAndSettle(tester, button('Kaydet'));

  Future<void> retry(WidgetTester tester) =>
      tapAndSettle(tester, button('Tekrar dene'));

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, button('Geri dön'));

  void expectLocked(WidgetTester tester) {
    expect(tester.widget<TextField>(field('Kredi')).enabled, isFalse);
    expect(tester.widget<TextField>(field('Gerekçe')).enabled, isFalse);
    expect(
      tester.widget<AppSegment<bool>>(find.byType(AppSegment<bool>)).enabled,
      isFalse,
    );
    expect(button('Kaydet'), findsNothing);
  }

  void expectEditable(WidgetTester tester) {
    expect(tester.widget<TextField>(field('Kredi')).enabled, isTrue);
    expect(tester.widget<TextField>(field('Gerekçe')).enabled, isTrue);
    expect(isEnabled(tester, button('Kaydet')), isTrue);
  }

  /// Düzeltme penceresi kapandı, sonuç kullanıcı penceresinde yazıyor.
  void expectAdjusted(String balance) {
    expect(find.text(title), findsNothing);
    expect(
      find.descendant(of: userSheet, matching: find.text(adjusted)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: userSheet, matching: find.text(balance)),
      findsOneWidget,
    );
  }

  group('form', () {
    testWidgets('eklemede ve çıkarmada yeni bakiyeyi gösterir', (tester) async {
      await openUser(tester);
      await openSheet(tester);

      expect(find.text(title), findsOneWidget);
      expect(find.text('0/200'), findsOneWidget);
      expect(
        find.text('Kullanıcı kredi hareketlerinde görür.'),
        findsOneWidget,
      );
      expect(find.textContaining('Bakiyesi'), findsNothing);
      expect(find.text(checking), findsNothing);
      expectEditable(tester);

      await fill(tester);
      expect(
        find.text('Bakiyesi 85 krediden 110 krediye çıkar.'),
        findsOneWidget,
      );

      await tapAndSettle(tester, find.text('Çıkar'));
      expect(
        find.text('Bakiyesi 85 krediden 60 krediye iner.'),
        findsOneWidget,
      );
      expectNoClippedText(tester);
    });

    testWidgets('büyük yazıda metinler kesilmez', (tester) async {
      await openUser(tester, scale: 1.3);
      await openSheet(tester);
      await fill(tester);
      expectNoClippedText(tester);
    });

    testWidgets('gerekçesiz ve tutarsız düzeltme gönderilmez', (tester) async {
      await openUser(tester);
      await openSheet(tester);
      await fill(tester, amount: '', note: '   ');
      await save(tester);

      expect(find.text(notWhole), findsOneWidget);
      expect(find.text('Gerekçe yaz.'), findsOneWidget);

      for (final amount in ['0', '-5', '2,5']) {
        await fill(tester, amount: amount);
        expect(find.textContaining('Bakiyesi'), findsNothing);
        await save(tester);
        expect(find.text(notWhole), findsOneWidget, reason: amount);
        expect(find.text('Gerekçe yaz.'), findsNothing);
      }
      expect(admin.sentKeys, isEmpty);
      expect(store.calls, ['load elif']);
    });

    testWidgets('bakiyeden fazlası çıkarılamaz', (tester) async {
      await openUser(tester);
      await openSheet(tester);
      await fill(tester, amount: '90', removes: true);
      expect(find.textContaining('Bakiyesi'), findsNothing);
      await save(tester);

      expect(
        find.text('Bakiyesi 85 kredi; daha fazlası çıkarılamaz.'),
        findsOneWidget,
      );
      expect(admin.sentKeys, isEmpty);

      await fill(tester, amount: '85');
      expect(find.text('Bakiyesi 85 krediden 0 krediye iner.'), findsOneWidget);
      await save(tester);
      expectAdjusted('0 kredi');
    });

    testWidgets('bakiye kredi sınırını aşamaz', (tester) async {
      await openUser(tester);
      await openSheet(tester);
      for (final amount in ['2147483563', '99999999999999999999']) {
        await fill(tester, amount: amount);
        await save(tester);
        expect(find.text(limit), findsOneWidget, reason: amount);
      }
      expect(admin.sentKeys, isEmpty);

      await fill(tester, amount: '2147483562');
      await save(tester);
      expectAdjusted('2147483647 kredi');
    });
  });

  group('gönderme', () {
    testWidgets('düzeltme önce telefona yazılır, sonra gönderilir', (
      tester,
    ) async {
      final written = store.pending['save'] = Completer();
      await openUser(tester);
      await openSheet(tester);
      await fill(tester, note: '  Test düzeltmesi ');
      await tester.tap(button('Kaydet'));
      await tester.pump();

      expect(store.calls.last, 'save elif|can');
      expect(admin.sentKeys, isEmpty);
      expect(tester.widget<TextField>(field('Kredi')).enabled, isFalse);

      written.complete();
      await tester.pumpAndSettle();

      expect(
        admin.calls.where((call) => call.startsWith('adjustBalance')).single,
        startsWith('adjustBalance can|25|Test düzeltmesi|'),
      );
      expect(store.calls.last, 'remove elif|can');
      expect(store.of('elif'), isEmpty);
      expect(admin.calls.last, 'searchUsers |all|0');
      expectAdjusted('110 kredi');
    });

    testWidgets('çıkarılan tutar eksi gönderilir', (tester) async {
      await openUser(tester);
      await openSheet(tester);
      await fill(tester, removes: true);
      await save(tester);

      expect(
        admin.calls.any((call) => call.startsWith('adjustBalance can|-25|')),
        isTrue,
      );
      expectAdjusted('60 kredi');
    });

    testWidgets('kaydedilemeyen düzeltme gönderilmez', (tester) async {
      store.failures['save'] = AppErrorCode.unexpected;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);

      expect(find.text(unexpected), findsOneWidget);
      expect(admin.sentKeys, isEmpty);
      expectEditable(tester);

      await save(tester);
      expectAdjusted('110 kredi');
    });

    testWidgets('her pencerenin anahtarı ayrıdır', (tester) async {
      await openUser(tester);
      for (var i = 0; i < 2; i++) {
        await openSheet(tester);
        await fill(tester);
        await save(tester);
      }

      expect(admin.sentKeys.toSet(), hasLength(2));
      expectAdjusted('135 kredi');
    });

    testWidgets('admin kendi kredisini düzeltince bakiyesi yenilenir', (
      tester,
    ) async {
      await openUser(tester, name: 'Elif Aydın');
      wallet.balance = 265;
      await openSheet(tester);
      await fill(tester);
      await save(tester);
      expect(state.balance, 265);
    });

    testWidgets('başkasının düzeltmesi adminin bakiyesini okutmaz', (
      tester,
    ) async {
      await openUser(tester);
      wallet.calls.clear();
      await openSheet(tester);
      await fill(tester);
      await save(tester);
      expect(wallet.calls, isEmpty);
    });

    testWidgets('pencere kapatılsa da sonuç işlenir', (tester) async {
      final answer = admin.pending['adjustBalance'] = Completer();
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await tester.tap(button('Kaydet'));
      await tester.pump();
      await tester.tap(button('Geri dön'));
      await tester.pumpAndSettle();
      expect(store.of('elif'), hasLength(1));

      answer.complete();
      await tester.pumpAndSettle();

      expect(store.of('elif'), isEmpty);
      expectAdjusted('110 kredi');
    });
  });

  testWidgets('kapanırken gelen yanıt kullanıcı penceresini kapatmaz', (
    tester,
  ) async {
    final answer = admin.pending['adjustBalance'] = Completer();
    await openUser(tester);
    await openSheet(tester);
    await fill(tester);
    await tester.tap(button('Kaydet'));
    await tester.pump();
    await tester.tap(button('Geri dön'));
    // Kapanma animasyonu sürerken pencere hâlâ ağaçtadır.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text(title), findsOneWidget);

    answer.complete();
    await tester.pumpAndSettle();
    expectAdjusted('110 kredi');
  });

  group('kesin ret', () {
    testWidgets('değişen kayıtta bakiye yenilenir, anahtar değişir', (
      tester,
    ) async {
      admin.failures['adjustBalance'] = AppErrorCode.stateChanged;
      await openUser(tester);
      await openSheet(tester);
      admin.replace(admin.user('can').copyWith(balance: 100));
      await fill(tester);
      await save(tester);

      expect(find.text(changed), findsOneWidget);
      expect(find.text(adjusted), findsNothing);
      expect(store.of('elif'), isEmpty);
      expectEditable(tester);
      expect(
        find.text('Bakiyesi 100 krediden 125 krediye çıkar.'),
        findsOneWidget,
      );

      await save(tester);
      expect(find.text(changed), findsNothing);
      expect(admin.sentKeys.toSet(), hasLength(2));
      expectAdjusted('125 kredi');
    });

    testWidgets('yetmeyen bakiye Kredi alanının altında yazar', (tester) async {
      admin.failures['adjustBalance'] = AppErrorCode.insufficientBalance;
      await openUser(tester);
      await openSheet(tester);
      admin.replace(admin.user('can').copyWith(balance: 10));
      await fill(tester, removes: true);
      await save(tester);

      expect(
        find.text('Bakiyesi 10 kredi; daha fazlası çıkarılamaz.'),
        findsOneWidget,
      );
      expect(find.text(unexpected), findsNothing);
      expect(store.of('elif'), isEmpty);
      expectEditable(tester);

      await goBack(tester);
      expect(find.text('10 kredi'), findsOneWidget);
    });

    testWidgets('bakiye okunamazsa bunun hatası yazar', (tester) async {
      for (final code in [
        AppErrorCode.insufficientBalance,
        AppErrorCode.stateChanged,
      ]) {
        admin = FakeAdminService();
        store = FakePendingAdjustmentStore();
        admin.failures['adjustBalance'] = code;
        admin.failures['refreshUser'] = AppErrorCode.network;
        await openUser(tester);
        await openSheet(tester);
        await fill(tester);
        await save(tester);

        expect(find.text(network), findsOneWidget, reason: code.name);
        expect(find.textContaining('çıkarılamaz'), findsNothing);
        expectEditable(tester);
      }
    });

    testWidgets('sınır ve yetki reddi pencerede yazar, kayıt silinir', (
      tester,
    ) async {
      for (final (code, text) in [
        (AppErrorCode.creditLimitExceeded, limit),
        (AppErrorCode.forbidden, unexpected),
        (AppErrorCode.invalidInput, unexpected),
      ]) {
        admin = FakeAdminService()..failures['adjustBalance'] = code;
        store = FakePendingAdjustmentStore();
        await openUser(tester);
        await openSheet(tester);
        await fill(tester);
        await save(tester);

        expect(find.text(text), findsOneWidget, reason: code.name);
        expect(store.of('elif'), isEmpty, reason: code.name);
        expect(admin.calls, isNot(contains('refreshUser can')));
        expectEditable(tester);
      }
    });
  });

  group('belirsiz sonuç', () {
    for (final code in [AppErrorCode.network, AppErrorCode.unexpected]) {
      testWidgets('${code.name}: aynı düzeltme aynı anahtarla gönderilir', (
        tester,
      ) async {
        admin
          ..failures['adjustBalance'] = code
          ..losesResponse = true;
        await openUser(tester);
        await openSheet(tester);
        await fill(tester);
        await save(tester);

        expect(find.text(uncertain), findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(find.textContaining('Bakiyesi'), findsNothing);
        expectLocked(tester);
        expect(store.of('elif').single.requestId, admin.sentKeys.single);

        await retry(tester);
        final sent = [
          for (final call in admin.calls)
            if (call.startsWith('adjustBalance')) call,
        ];
        expect(sent, hasLength(2));
        expect(sent.toSet(), hasLength(1));
        expect(store.of('elif'), isEmpty);
        // Kaybolan yanıtın düzeltmesi bir kez uygulanmıştır.
        expectAdjusted('110 kredi');
      });
    }

    testWidgets('yeniden gönderirken [Tekrar dene] ve hata görünmez', (
      tester,
    ) async {
      admin.failures['adjustBalance'] = AppErrorCode.network;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);

      final answer = admin.pending['adjustBalance'] = Completer();
      admin.failures['adjustBalance'] = AppErrorCode.network;
      await tester.tap(button('Tekrar dene'));
      await tester.pump();
      expect(find.text(uncertain), findsNothing);
      expect(isEnabled(tester, button('Tekrar dene')), isFalse);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.text(uncertain), findsOneWidget);
      expect(isEnabled(tester, button('Tekrar dene')), isTrue);
    });

    testWidgets('yeniden denemedeki yetki reddi kaydı silmez', (tester) async {
      admin.failures['adjustBalance'] = AppErrorCode.network;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);

      for (final code in [
        AppErrorCode.forbidden,
        AppErrorCode.accountSuspended,
      ]) {
        admin.failures['adjustBalance'] = code;
        await retry(tester);
        expect(store.of('elif'), hasLength(1), reason: code.name);
        expectLocked(tester);
      }
    });

    testWidgets('yeniden denemede kesin ret yeni düzeltmeye izin verir', (
      tester,
    ) async {
      admin.failures['adjustBalance'] = AppErrorCode.network;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);
      admin.failures['adjustBalance'] = AppErrorCode.stateChanged;
      await retry(tester);

      expect(find.text(changed), findsOneWidget);
      expectEditable(tester);
      await save(tester);
      expect(admin.sentKeys.toSet(), hasLength(2));
    });

    testWidgets('pencere yeniden açılınca sonuç sorulur: uygulanmış', (
      tester,
    ) async {
      admin
        ..failures['adjustBalance'] = AppErrorCode.network
        ..losesResponse = true;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);
      await goBack(tester);
      expect(store.of('elif'), hasLength(1));
      expect(find.text('85 kredi'), findsOneWidget);

      final answer = admin.pending['getAdjustmentStatus'] = Completer();
      await tester.tap(button('Kredi düzelt'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(checking), findsOneWidget);
      expect(isEnabled(tester, button('Tekrar dene')), isFalse);
      expectLocked(tester);

      answer.complete();
      await tester.pumpAndSettle();
      expect(
        admin.calls,
        contains('getAdjustmentStatus ${admin.sentKeys.single}|can'),
      );
      expect(admin.sentKeys, hasLength(1));
      expect(store.of('elif'), isEmpty);
      expectAdjusted('110 kredi');
    });

    testWidgets('uygulanmamışsa yalnız aynı düzeltme gönderilir', (
      tester,
    ) async {
      store.rows['elif'] = [earlier];
      await openUser(tester);
      await openSheet(tester);

      expect(find.text(uncertain), findsOneWidget);
      expect(textOf(tester, 'Kredi'), '25');
      expect(textOf(tester, 'Gerekçe'), 'Yanlış ödül');
      expect(
        tester.widget<AppSegment<bool>>(find.byType(AppSegment<bool>)).value,
        isFalse,
      );
      expectLocked(tester);

      await goBack(tester);
      expect(store.of('elif'), [earlier]);

      await openSheet(tester);
      await retry(tester);
      expect(admin.calls, contains('adjustBalance can|-25|Yanlış ödül|onceki'));
      expectAdjusted('60 kredi');
    });

    testWidgets('sorgu hata verirse sonuç belirsiz kalır', (tester) async {
      for (final code in [
        AppErrorCode.network,
        AppErrorCode.unexpected,
        AppErrorCode.forbidden,
      ]) {
        admin = FakeAdminService()..failures['getAdjustmentStatus'] = code;
        store = FakePendingAdjustmentStore()..rows['elif'] = [earlier];
        await openUser(tester);
        await openSheet(tester);

        expect(find.text(uncertain), findsOneWidget, reason: code.name);
        expect(store.of('elif'), [earlier]);
        expectLocked(tester);
      }
    });

    testWidgets('sorguda değişen kayıt kesin rettir', (tester) async {
      store.rows['elif'] = [earlier];
      admin.failures['getAdjustmentStatus'] = AppErrorCode.stateChanged;
      await openUser(tester);
      await openSheet(tester);

      expect(find.text(changed), findsOneWidget);
      expect(store.of('elif'), isEmpty);
      expectEditable(tester);

      await save(tester);
      expect(admin.sentKeys.single, isNot('onceki'));
    });

    testWidgets('kayıt yalnız kendi kullanıcısının penceresindedir', (
      tester,
    ) async {
      store.rows['elif'] = [earlier];
      await openUser(tester, name: 'Selin Koç');
      await openSheet(tester);

      expectEditable(tester);
      expect(admin.calls, isNot(contains(startsWith('getAdjustmentStatus'))));
    });
  });

  group('uygulama yeniden başlayınca', () {
    testWidgets('önceki düzeltme aynı anahtarla açılır', (tester) async {
      admin.failures['adjustBalance'] = AppErrorCode.network;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);

      await tester.pumpWidget(const SizedBox());
      await openUser(tester);
      await openSheet(tester);

      expect(find.text(uncertain), findsOneWidget);
      expect(textOf(tester, 'Kredi'), '25');
      await retry(tester);
      expect(admin.sentKeys, hasLength(2));
      expect(admin.sentKeys.toSet(), hasLength(1));
      expectAdjusted('110 kredi');
    });

    testWidgets('başka admin bekleyen düzeltmeyi görmez', (tester) async {
      store.rows['elif'] = [earlier];
      await openUser(tester, profile: nil);
      await openSheet(tester);

      expect(store.calls, ['load nil']);
      expectEditable(tester);
      expect(find.text(uncertain), findsNothing);
      await fill(tester);
      await save(tester);
      expect(store.of('elif'), [earlier]);
    });

    testWidgets('kayıtlar okunamadıkça düzeltme yapılamaz', (tester) async {
      store.outages['load'] = AppErrorCode.unexpected;
      store.rows['elif'] = [earlier];
      await openUser(tester);
      await openSheet(tester);

      expect(find.text(unexpected), findsOneWidget);
      expectLocked(tester);

      store.outages.clear();
      await retry(tester);
      expect(find.text(unexpected), findsNothing);
      expect(find.text(uncertain), findsOneWidget);
      expect(admin.sentKeys, isEmpty);
    });

    testWidgets('silinemeyen kaydın sonucu yeniden sorulur', (tester) async {
      store.failures['remove'] = AppErrorCode.unexpected;
      await openUser(tester);
      await openSheet(tester);
      await fill(tester);
      await save(tester);
      expectAdjusted('110 kredi');

      await openSheet(tester);
      expect(admin.sentKeys, hasLength(1));
      expect(
        admin.calls,
        contains('getAdjustmentStatus ${admin.sentKeys.single}|can'),
      );
      expect(store.of('elif'), isEmpty);
      expectAdjusted('110 kredi');
    });
  });
}
