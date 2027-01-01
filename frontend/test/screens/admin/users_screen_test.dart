import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/managed_user.dart';
import 'package:kampusmentor/screens/admin/users_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/widgets/app_avatar.dart';

import '../../support/fake_admin_service.dart';
import '../../support/fake_auth_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const changed = 'Bu arada durum değişti. Ekran yenilendi.';
const noMatch = 'Bu aramaya uyan kullanıcı yok.';

void main() {
  late FakeAdminService admin;

  setUp(() => admin = FakeAdminService());

  /// Ekranı Elif'in oturumuyla açar.
  Future<void> open(
    WidgetTester tester, {
    String role = 'admin',
    double scale = 1,
  }) async {
    if (role == 'moderator') {
      // Sunucu moderatöre yalnız öğrencileri, e-postasız ve bakiyesiz verir.
      admin.users = [
        for (final user in admin.users)
          if (!user.isAdmin && !user.isModerator)
            ManagedUser(
              id: user.id,
              fullName: user.fullName,
              email: null,
              departmentName: user.departmentName,
              classYear: user.classYear,
              universityName: user.universityName,
              avatarUrl: null,
              suspended: user.suspended,
              roles: user.roles,
              balance: null,
            ),
      ];
    }
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true)..roles = ['student', role],
      admin: admin,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => UsersScreen(services: services, state: state),
    );
  }

  final sheet = find.byType(BottomSheet);
  final searchField = find.descendant(
    of: find.byType(UsersScreen),
    matching: find.byType(TextField),
  );

  Finder inSheet(String text) =>
      find.descendant(of: sheet, matching: find.text(text));

  List<String> texts(WidgetTester tester, Finder parent) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(of: parent, matching: find.byType(Text)),
    ))
      text.data!,
  ];

  Finder row(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(InkWell)).first;

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(searchField, text);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
  }

  Future<void> openUser(WidgetTester tester, String name) =>
      tapAndSettle(tester, row(name));

  List<String> buttons(WidgetTester tester) => texts(
    tester,
    find.descendant(of: sheet.last, matching: find.byType(TextButton)),
  );

  Future<void> confirm(WidgetTester tester, String label) => tapAndSettle(
    tester,
    find.descendant(of: sheet.last, matching: button(label)),
  );

  group('liste', () {
    testWidgets('admin herkesi, durumu ya da rolüyle görür', (tester) async {
      await open(tester);

      expect(find.text('Kullanıcılar'), findsOneWidget);
      expect(find.text('Ad soyad ya da e-posta'), findsOneWidget);
      for (final label in ['Hepsi', 'Moderatörler', 'Askıdakiler']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(texts(tester, row('Can Demir')), [
        'CD',
        'Can Demir',
        'Fizik, 2. sınıf',
      ]);
      expect(texts(tester, row('Elif Aydın')), [
        'EA',
        'Elif Aydın',
        'Bilgisayar Mühendisliği, 3. sınıf',
        'Admin',
      ]);
      expect(texts(tester, row('Onur Tekin')).last, 'Askıda');
      expect(texts(tester, row('Selin Koç')).last, 'Moderatör');
      expect(admin.calls, ['searchUsers |all|0']);
      expectNoClippedText(tester);
    });

    testWidgets('moderatörde rol süzgeci yoktur, yalnız adla aranır', (
      tester,
    ) async {
      await open(tester, role: 'moderator');

      expect(find.text('Ad soyad'), findsOneWidget);
      expect(find.text('Hepsi'), findsOneWidget);
      expect(find.text('Askıdakiler'), findsOneWidget);
      expect(find.text('Moderatörler'), findsNothing);
      expect(find.byType(AppAvatar), findsNWidgets(2));
    });

    testWidgets('askıdaki moderatörün satırında "Askıda" yazar', (
      tester,
    ) async {
      admin.replace(admin.user('selin').copyWith(suspended: true));
      await open(tester);

      expect(texts(tester, row('Selin Koç')).last, 'Askıda');
      expect(find.text('Moderatör'), findsNothing);
    });

    testWidgets('sona yaklaşınca sonraki sayfa yüklenir', (tester) async {
      admin.users = [
        for (var i = 10; i < 35; i++) managedUser('Çağla $i', id: 'c$i'),
      ];
      await open(tester);
      expect(admin.calls, ['searchUsers |all|0']);

      await tester.scrollUntilVisible(
        find.text('Çağla 34'),
        400,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .last,
      );

      expect(admin.calls, ['searchUsers |all|0', 'searchUsers |all|1']);
    });

    testWidgets('büyük yazıda metinler kesilmez', (tester) async {
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);

      await openUser(tester, 'Selin Koç');
      expectNoClippedText(tester);
    });
  });

  group('arama', () {
    testWidgets('ara tuşuyla çalışır ve süzgeçle birlikte uygulanır', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(searchField, '  can ');
      await tester.pumpAndSettle();
      expect(admin.calls, hasLength(1), reason: 'Yazarken istek gitmez');

      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(admin.calls.last, 'searchUsers can|all|0');
      expect(find.byType(AppAvatar), findsOneWidget);

      await tapAndSettle(tester, find.text('Askıdakiler'));
      expect(admin.calls.last, 'searchUsers can|suspended|0');
      expect(find.text(noMatch), findsOneWidget);
      expect(find.byIcon(Icons.person_search_outlined), findsOneWidget);
    });

    testWidgets('boş arama bütün listeyi getirir', (tester) async {
      await open(tester);
      await search(tester, 'can');
      await search(tester, '   ');

      expect(admin.calls.last, 'searchUsers |all|0');
      expect(find.byType(AppAvatar), findsNWidgets(4));
    });

    testWidgets('tek harfle istek gitmez, liste değişmez', (tester) async {
      await open(tester);
      await search(tester, 'can');
      admin.calls.clear();

      await search(tester, ' s ');

      expect(find.text('En az 2 harf yaz.'), findsOneWidget);
      expect(admin.calls, isEmpty);
      expect(find.text('Can Demir'), findsOneWidget);

      await search(tester, 'se');
      expect(find.text('En az 2 harf yaz.'), findsNothing);
      expect(find.text('Selin Koç'), findsOneWidget);
    });

    testWidgets('arama yokken boş süzgeç nedenini yazar', (tester) async {
      admin.users = [managedUser('Can Demir')];
      await open(tester);

      await tapAndSettle(tester, find.text('Moderatörler'));
      expect(find.text('Henüz moderatör yok.'), findsOneWidget);

      await tapAndSettle(tester, find.text('Askıdakiler'));
      expect(find.text('Askıda kullanıcı yok.'), findsOneWidget);

      await search(tester, 'can');
      expect(find.text(noMatch), findsOneWidget);

      await tapAndSettle(tester, find.text('Moderatörler'));
      expect(find.text(noMatch), findsOneWidget);
    });
  });

  group('kullanıcı penceresi', () {
    testWidgets('admin bütün bilgileri ve üç işlemi görür', (tester) async {
      await open(tester);
      await openUser(tester, 'Can Demir');

      expect(texts(tester, sheet), [
        'Can Demir',
        'can@ogr.ornekuni.edu.tr',
        'Fizik, 2. sınıf',
        'Örnek Üniversitesi',
        'Bakiye',
        '85 kredi',
        'Rol',
        'Öğrenci',
        'Hesap',
        'Açık',
        'Kredi düzelt',
        'Moderatör yap',
        'Askıya al',
      ]);
      expectNoClippedText(tester);
    });

    testWidgets('moderatör yalnız hesabın durumunu ve askı düğmesini görür', (
      tester,
    ) async {
      await open(tester, role: 'moderator');
      await openUser(tester, 'Onur Tekin');

      expect(texts(tester, sheet), [
        'Onur Tekin',
        'Kimya, 2. sınıf',
        'Hesap',
        'Askıda',
        'Askıyı kaldır',
      ]);
    });

    testWidgets('admin kendi hesabında yalnız krediyi düzeltir', (
      tester,
    ) async {
      // Kimliği kendisininki olan satırda rolüne bakılmaz.
      admin.replace(admin.user('elif').copyWith(roles: ['student']));
      await open(tester);
      await openUser(tester, 'Elif Aydın');

      expect(buttons(tester), ['Kredi düzelt']);
    });

    testWidgets('admin başka bir adminin yalnız kredisini düzeltir', (
      tester,
    ) async {
      admin.replace(admin.user('can').copyWith(roles: ['admin', 'moderator']));
      await open(tester);
      await openUser(tester, 'Can Demir');

      expect(inSheet('Admin'), findsOneWidget);
      expect(buttons(tester), ['Kredi düzelt']);
    });
  });

  group('işlemler', () {
    /// Onay penceresinin metinlerini döner.
    Future<List<String>> ask(
      WidgetTester tester,
      String name,
      String action,
    ) async {
      await open(tester);
      await openUser(tester, name);
      await tapAndSettle(tester, button(action));
      return texts(tester, sheet.last);
    }

    testWidgets('öğrenci moderatör yapılır; pencere güncel kalır', (
      tester,
    ) async {
      expect(await ask(tester, 'Can Demir', 'Moderatör yap'), [
        'Can Demir moderatör yapılsın mı?',
        'Geri dön',
        'Moderatör yap',
      ]);

      await confirm(tester, 'Moderatör yap');

      expect(admin.calls, [
        'searchUsers |all|0',
        'setModerator can|true',
        'searchUsers |all|0',
      ]);
      expect(inSheet('Moderatör'), findsOneWidget);
      expect(inSheet('Moderatör yapıldı.'), findsOneWidget);
      expect(buttons(tester), [
        'Kredi düzelt',
        'Moderatörlüğü geri al',
        'Askıya al',
      ]);
      expect(find.byType(SnackBar), findsNothing);
      expect(texts(tester, row('Can Demir')).last, 'Moderatör');
    });

    testWidgets('mesaj düğmelerin hemen üstündedir', (tester) async {
      await ask(tester, 'Can Demir', 'Moderatör yap');
      await confirm(tester, 'Moderatör yap');

      final message = tester.getRect(inSheet('Moderatör yapıldı.'));
      expect(message.top, greaterThan(tester.getRect(inSheet('Hesap')).bottom));
      expect(
        message.bottom,
        lessThan(tester.getRect(button('Kredi düzelt')).top),
      );
      expect(
        find.descendant(of: sheet, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    });

    testWidgets('moderatörlük geri alınır', (tester) async {
      expect(await ask(tester, 'Selin Koç', 'Moderatörlüğü geri al'), [
        'Moderatörlük geri alınsın mı?',
        'Geri dön',
        'Geri al',
      ]);

      await confirm(tester, 'Geri al');

      expect(admin.calls, contains('setModerator selin|false'));
      expect(inSheet('Moderatörlük geri alındı.'), findsOneWidget);
      expect(inSheet('Öğrenci'), findsOneWidget);
      expect(buttons(tester)[1], 'Moderatör yap');
    });

    testWidgets('hesap askıya alınır', (tester) async {
      expect(await ask(tester, 'Can Demir', 'Askıya al'), [
        'Kullanıcı askıya alınsın mı?',
        "Can Demir'in erişimi kesilir. Bekleyen ve süren işleri iptal edilir, "
            'emanetteki krediler alıcılara döner.',
        'Geri dön',
        'Askıya al',
      ]);

      await confirm(tester, 'Askıya al');

      expect(admin.calls, contains('setSuspension can|true'));
      expect(inSheet('Hesap askıya alındı.'), findsOneWidget);
      expect(inSheet('Askıda'), findsOneWidget);
      expect(buttons(tester).last, 'Askıyı kaldır');
    });

    testWidgets('askı kaldırılınca satır "Askıdakiler"den çıkar', (
      tester,
    ) async {
      await open(tester);
      await tapAndSettle(tester, find.text('Askıdakiler'));
      await openUser(tester, 'Onur Tekin');
      await tapAndSettle(tester, button('Askıyı kaldır'));
      expect(texts(tester, sheet.last), [
        'Askı kaldırılsın mı?',
        'Geri dön',
        'Askıyı kaldır',
      ]);

      await confirm(tester, 'Askıyı kaldır');

      expect(admin.calls, contains('setSuspension onur|false'));
      expect(inSheet('Askı kaldırıldı.'), findsOneWidget);
      expect(inSheet('Açık'), findsOneWidget);
      expect(buttons(tester).last, 'Askıya al');
      expect(find.text('Askıda kullanıcı yok.'), findsOneWidget);
    });

    testWidgets('onaylanmayan işlem yapılmaz', (tester) async {
      await ask(tester, 'Can Demir', 'Askıya al');
      await confirm(tester, 'Geri dön');

      expect(admin.calls, ['searchUsers |all|0']);
      expect(inSheet('Açık'), findsOneWidget);
      expect(buttons(tester), hasLength(3));
    });

    testWidgets('işlem sürerken öteki düğmeler pasiftir', (tester) async {
      final answer = admin.pending['setSuspension'] = Completer();
      await ask(tester, 'Can Demir', 'Askıya al');
      await tester.tap(
        find.descendant(of: sheet.last, matching: button('Askıya al')),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(sheet, findsOneWidget);
      for (final label in ['Kredi düzelt', 'Moderatör yap', 'Askıya al']) {
        expect(isEnabled(tester, button(label)), isFalse, reason: label);
      }
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      answer.complete();
      await tester.pumpAndSettle();
      expect(isEnabled(tester, button('Kredi düzelt')), isTrue);
    });

    testWidgets('hata pencerede yazar, yeni işlemde kalkar', (tester) async {
      admin.failures['setModerator'] = AppErrorCode.network;
      await ask(tester, 'Can Demir', 'Moderatör yap');
      await confirm(tester, 'Moderatör yap');

      expect(inSheet(network), findsOneWidget);
      expect(inSheet('Öğrenci'), findsOneWidget);
      expect(admin.calls, isNot(contains('refreshUser can')));
      expect(find.byType(SnackBar), findsNothing);

      await tapAndSettle(tester, button('Moderatör yap'));
      expect(find.text(network), findsNothing);
      await confirm(tester, 'Moderatör yap');
      expect(inSheet('Moderatör yapıldı.'), findsOneWidget);

      await tapAndSettle(tester, button('Askıya al'));
      expect(find.text('Moderatör yapıldı.'), findsNothing);
    });

    testWidgets('bu arada değişen hesap yeniden okunur', (tester) async {
      await ask(tester, 'Can Demir', 'Moderatör yap');
      admin.failures['setModerator'] = AppErrorCode.stateChanged;
      admin.replace(
        admin.user('can').copyWith(roles: ['moderator', 'student']),
      );
      await confirm(tester, 'Moderatör yap');

      expect(admin.calls, contains('refreshUser can'));
      expect(admin.calls.last, 'searchUsers |all|0');
      expect(inSheet(changed), findsOneWidget);
      expect(inSheet('Moderatör'), findsOneWidget);
      expect(buttons(tester)[1], 'Moderatörlüğü geri al');
    });

    testWidgets('değişen hesap okunamazsa bunun hatası yazar', (tester) async {
      await ask(tester, 'Can Demir', 'Moderatör yap');
      admin.failures['setModerator'] = AppErrorCode.stateChanged;
      admin.failures['refreshUser'] = AppErrorCode.network;
      await confirm(tester, 'Moderatör yap');

      expect(inSheet(network), findsOneWidget);
      expect(find.text(changed), findsNothing);
    });

    testWidgets('bu arada moderatör olan hesap moderatörce yönetilmez', (
      tester,
    ) async {
      await open(tester, role: 'moderator');
      await openUser(tester, 'Can Demir');
      await tapAndSettle(tester, button('Askıya al'));
      admin.failures['setSuspension'] = AppErrorCode.stateChanged;
      admin.replace(
        admin.user('can').copyWith(roles: ['moderator', 'student']),
      );
      await confirm(tester, 'Askıya al');

      expect(
        find.descendant(of: sheet, matching: find.byType(TextButton)),
        findsNothing,
      );
    });

    testWidgets('pencere kapatılsa da süren işlem listeye yansır', (
      tester,
    ) async {
      final answer = admin.pending['setSuspension'] = Completer();
      await ask(tester, 'Can Demir', 'Askıya al');
      await tester.tap(
        find.descendant(of: sheet.last, matching: button('Askıya al')),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tapAt(const Offset(180, 20));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sheet, findsNothing);

      answer.complete();
      await tester.pumpAndSettle();
      expect(texts(tester, row('Can Demir')).last, 'Askıda');
    });
  });
}
