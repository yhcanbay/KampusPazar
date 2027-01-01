import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/profile.dart';
import 'package:kampusmentor/screens/moderation/blocked_users_screen.dart';
import 'package:kampusmentor/screens/profile/user_profile_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/list_item.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_block_service.dart';
import '../../support/fake_profile_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const removed = 'Engel kaldırıldı.';
const emptyText = 'Engellediğin kimse yok.';

void main() {
  late FakeBlockService blocks;

  setUp(() {
    // Çizimdeki iki kişi.
    blocks = FakeBlockService()
      ..blocked = [
        blockedUser(),
        blockedUser(
          id: 'derya',
          name: 'Derya Uçar',
          department: 'Kimya',
          at: DateTime(2026, 12, 18, 9),
        ),
      ];
  });

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      blocks: blocks,
      profiles: FakeProfileService()
        ..profiles = {
          for (final id in ['onur', 'derya']) id: _profile(id),
        },
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => BlockedUsersScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  final rows = find.byType(ListItem);
  Finder rowOf(String name) =>
      find.ancestor(of: find.text(name), matching: rows);
  Finder removeButton(String name) =>
      find.descendant(of: rowOf(name), matching: button('Kaldır'));

  List<String?> texts(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(
      find.descendant(
        of: find.byType(BlockedUsersScreen),
        matching: find.byType(Text),
      ),
    ))
      text.data,
  ];

  testWidgets('en son engellenen üstte: tarih, ad, bölüm ve [Kaldır]', (
    tester,
  ) async {
    await open(tester);
    expect(texts(tester), [
      'Engellenenler',
      ...['Bugün\n12.10', 'Onur Tekin', 'Makine Mühendisliği', 'Kaldır'],
      ...['18 Ara', 'Derya Uçar', 'Kimya', 'Kaldır'],
    ]);
    expect(
      tester.widget<Text>(find.text('Bugün\n12.10')).style!.color,
      AppColors.note,
    );
  });

  testWidgets('ölçüler: not solda, kişi ortada, düğme sağda', (tester) async {
    blocks.blocked = [blockedUser(name: 'Uzun Adlı Öğrenci ' * 4)];
    await open(tester);

    final name = tester.getRect(find.textContaining('Uzun Adlı'));
    final remove = tester.getRect(button('Kaldır'));
    expect(tester.getRect(find.text('Bugün\n12.10')).left, 12);
    expect(name.left, 72 + 16);
    expect(remove.right, 360 - 20);
    expect(remove.height, 48);
    expect(remove.left - name.right, closeTo(8, 1));
    expectNoClippedText(tester);
  });

  group('[Kaldır]', () {
    testWidgets('[8] onay sormaz; satır listeden çıkar ve mesaj görünür', (
      tester,
    ) async {
      await open(tester);
      blocks
        ..calls.clear()
        ..pending['unblock'] = Completer();
      await tester.tap(removeButton('Onur Tekin'));
      await tester.pump();

      // Sürerken yalnız o satırın düğmesi pasiftir.
      expect(blocks.calls, ['unblock onur']);
      expect(isEnabled(tester, removeButton('Onur Tekin')), isFalse);
      expect(isEnabled(tester, removeButton('Derya Uçar')), isTrue);
      expect(find.text(removed), findsNothing);

      blocks.pending['unblock']!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Onur Tekin'), findsNothing);
      expect(find.text('Derya Uçar'), findsOneWidget);
      expect(find.text(removed), findsOneWidget);
      // Liste baştan okunmaz.
      expect(blocks.calls, ['unblock onur']);
    });

    testWidgets('iki satır aynı anda kaldırılabilir; sonra boş durum görünür', (
      tester,
    ) async {
      await open(tester);
      final answer = blocks.pending['unblock'] = Completer();
      await tester.tap(removeButton('Onur Tekin'));
      await tester.tap(removeButton('Derya Uçar'));
      await tester.pump();
      expect(isEnabled(tester, removeButton('Onur Tekin')), isFalse);
      expect(isEnabled(tester, removeButton('Derya Uçar')), isFalse);

      answer.complete();
      await tester.pumpAndSettle();
      expect(rows, findsNothing);
      expect(find.text(emptyText), findsOneWidget);
    });

    testWidgets('hata olursa satır kalır, düğme yeniden çalışır', (
      tester,
    ) async {
      blocks.failures['unblock'] = AppErrorCode.network;
      await open(tester);
      await tester.tap(removeButton('Onur Tekin'));
      await tester.pumpAndSettle();
      expect(find.text(network), findsOneWidget);
      expect(find.text(removed), findsNothing);

      await tester.tap(removeButton('Onur Tekin'));
      await tester.pumpAndSettle();
      expect(find.text('Onur Tekin'), findsNothing);
      expect(find.text(removed), findsOneWidget);
    });

    testWidgets('sürerken ekran kapanırsa hata oluşmaz', (tester) async {
      await open(tester);
      blocks.pending['unblock'] = Completer();
      await tester.tap(removeButton('Onur Tekin'));
      await tester.pump();
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      blocks.pending['unblock']!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('satır profili açar; engel orada kalkınca dönüşte satır yoktur', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.text('Onur Tekin'));
    await tester.pumpAndSettle();
    final profile = tester.widget<UserProfileScreen>(
      find.byType(UserProfileScreen),
    );
    expect(profile.userId, 'onur');

    await tester.tap(find.byTooltip('Diğer seçenekler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Engeli kaldır'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('Onur Tekin'), findsNothing);
    expect(find.text('Derya Uçar'), findsOneWidget);
  });

  testWidgets('20\'şer yüklenir; kaldırılan satırdan sonra kimse atlanmaz', (
    tester,
  ) async {
    blocks.blocked = [
      for (var i = 0; i < 45; i++)
        blockedUser(id: '$i', name: 'Kişi $i', department: 'Kimya'),
    ];
    await open(tester);
    expect(blocks.calls, ['fetchBlocked 0']);
    await tester.tap(removeButton('Kişi 0'));
    await tester.pumpAndSettle();

    final seen = <String>{};
    for (var i = 0; i < 20; i++) {
      seen.addAll([
        for (final row in tester.widgetList<ListItem>(rows)) row.title,
      ]);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(seen, {for (var i = 1; i < 45; i++) 'Kişi $i'});
    expect(blocks.calls.where((call) => call.startsWith('fetch')), [
      for (final offset in [0, 19, 39]) 'fetchBlocked $offset',
    ]);
  });

  testWidgets('engellenen yoksa boş durum görünür', (tester) async {
    blocks.blocked = [];
    await open(tester);
    expect(texts(tester), ['Engellenenler', emptyText]);
    final icon = tester.widget<Icon>(find.byIcon(Icons.block));
    expect((icon.size, icon.color), (48, AppColors.textSecondary));
  });

  testWidgets('yükleme hatası yeniden denenir', (tester) async {
    blocks.failures['fetchBlocked'] = AppErrorCode.network;
    await open(tester);
    expect(find.text(network), findsOneWidget);
    await tester.tap(button('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(rows, findsNWidgets(2));
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    blocks.blocked = [
      blockedUser(
        name: 'Uzun Adlı Öğrenci ' * 4,
        department: 'Elektronik ve Haberleşme Mühendisliği',
      ),
    ];
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}

Profile _profile(String id) => Profile(
  id: id,
  fullName: id,
  university: selin.university,
  department: selin.department,
  classYear: 2,
  bio: null,
  avatarUrl: null,
  ratingAvg: 0,
  ratingCount: 0,
  currentStreak: 0,
  lastPlayDate: null,
  signupBonusGiven: true,
);
