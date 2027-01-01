import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/screens/chat/dispute_chat_screen.dart';
import 'package:kampusmentor/screens/chat/system_message_card.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_moderation_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';
const readOnly = 'Bu sohbeti yalnız okuyabilirsin.';

void main() {
  late FakeModerationService moderation;

  setUp(() => moderation = FakeModerationService());

  /// Yardım alan Elif, yardım eden Selin; inceleyen ikisi de değildir.
  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    await pumpApp(
      tester,
      FakeAuthService(hasSession: true)..roles = ['student', 'moderator'],
      moderation: moderation,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, _) => DisputeChatScreen(
        services: services,
        booking: dispute(),
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  Finder box(String text) =>
      find.ancestor(of: find.text(text), matching: find.byType(Material)).first;

  List<Message> page(int count) => [
    for (var n = count; n > 0; n--)
      disputeMessage(
        'm${'$n'.padLeft(3, '0')}',
        at: DateTime(2026, 12, 20, 9, n),
      ),
  ];

  testWidgets('yardım alan solda, yardım eden sağda; adları üstte yazar', (
    tester,
  ) async {
    moderation.disputeMessages = [
      disputeMessage('b', from: 'selin', body: 'Geldim.'),
      disputeMessage('a', from: 'elif', body: 'Kütüphanedeyim.'),
    ];
    await open(tester);
    expect(find.text('Sohbet incelemesi'), findsOneWidget);
    expect(find.byTooltip('Diğer seçenekler'), findsNothing);
    expect(find.text('Bugün'), findsOneWidget);

    expect(tester.getRect(box('Kütüphanedeyim.')).left, 20);
    expect(
      tester.widget<Material>(box('Kütüphanedeyim.')).color,
      AppColors.surface,
    );
    expect(tester.getRect(box('Geldim.')).right, 340);
    expect(tester.widget<Material>(box('Geldim.')).color, AppColors.primary);

    for (final (name, text, isRight) in [
      ('Elif Aydın', 'Kütüphanedeyim.', false),
      ('Selin Koç', 'Geldim.', true),
    ]) {
      final author = tester.getRect(find.text(name));
      final bubble = tester.getRect(box(text));
      expect(author.bottom, lessThan(bubble.top), reason: name);
      expect(
        isRight ? author.right : author.left,
        isRight ? bubble.right : bubble.left,
        reason: name,
      );
    }
  });

  testWidgets('silinen ve kaldırılan metin görünür', (tester) async {
    final at = DateTime(2026, 12, 20, 14, 20);
    moderation.disputeMessages = [
      disputeMessage('c', body: 'Üçüncü', deletedAt: at, removedAt: at),
      disputeMessage('b', body: 'İkinci', removedAt: at),
      disputeMessage('a', body: 'Birinci', deletedAt: at),
    ];
    await open(tester);
    expect(find.text('Silindi: Birinci'), findsOneWidget);
    expect(find.text('Kaldırıldı: İkinci'), findsOneWidget);
    expect(find.text('Kaldırıldı: Üçüncü'), findsOneWidget);
    // Balon, öteki mesajlarınki gibidir.
    expect(
      tester.widget<Material>(box('Silindi: Birinci')).color,
      AppColors.primary,
    );
    expect(
      tester.widget<Text>(find.text('Silindi: Birinci')).style!.color,
      AppColors.onPrimary,
    );
  });

  testWidgets('sistem kartına dokunulmaz, uzun basma yoktur', (tester) async {
    moderation.disputeMessages = [
      disputeMessage('b', body: 'Geldim.'),
      disputeMessage('a', from: null, body: 'İtiraz açıldı.'),
    ];
    await open(tester);
    final card = find.byType(SystemMessageCard);
    expect(
      find.descendant(of: card, matching: find.byIcon(Icons.chevron_right)),
      findsNothing,
    );
    expect(find.text('Calculus 1-2 eğitimi veriyorum'), findsOneWidget);
    await tester.tap(card);
    await tester.longPress(find.text('Geldim.'));
    await tester.pumpAndSettle();
    expect(find.byType(DisputeChatScreen), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('yazma alanının yerinde yalnız okunduğu yazar', (tester) async {
    moderation.disputeMessages = [disputeMessage('a')];
    await open(tester);
    expect(find.text(readOnly), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byTooltip('Gönder'), findsNothing);
  });

  testWidgets('70 mesaj 30, 30 ve 10 olarak gelir', (tester) async {
    moderation.disputeMessages = page(70);
    await open(tester);
    expect(find.text('Mesaj m070'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.fling(
        find.byType(CustomScrollView),
        const Offset(0, 3000),
        8000,
      );
      await tester.pumpAndSettle();
    }
    expect(moderation.calls, [
      'fetchDisputeMessages',
      'fetchDisputeMessages m041',
      'fetchDisputeMessages m011',
    ]);
    expect(find.text('Mesaj m001'), findsOneWidget);
  });

  testWidgets('önceki sayfa yüklenemezse yerinde yeniden denenir', (
    tester,
  ) async {
    moderation.disputeMessages = page(31);
    await open(tester);
    moderation.outages['fetchDisputeMessages'] = AppErrorCode.network;
    final list = find.byType(CustomScrollView);
    await tester.fling(list, const Offset(0, 3000), 8000);
    await tester.pumpAndSettle();
    expect(button('Tekrar dene'), findsOneWidget);

    moderation.outages.clear();
    await tester.tap(button('Tekrar dene'));
    await tester.pumpAndSettle();
    await tester.fling(list, const Offset(0, 3000), 8000);
    await tester.pumpAndSettle();
    expect(find.text('Mesaj m001'), findsOneWidget);
    expect(button('Tekrar dene'), findsNothing);
  });

  testWidgets('ilk sayfa okunamazsa hata görünür ve yeniden denenir', (
    tester,
  ) async {
    moderation
      ..disputeMessages = [disputeMessage('a')]
      ..failures['fetchDisputeMessages'] = AppErrorCode.network;
    await open(tester);
    expect(find.text(network), findsOneWidget);
    expect(find.text(readOnly), findsNothing);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Mesaj a'), findsOneWidget);
  });

  testWidgets('ekran okuyucu yazanın adını bir kez söyler', (tester) async {
    final semantics = tester.ensureSemantics();
    moderation.disputeMessages = [disputeMessage('a', body: 'Geldim.')];
    await open(tester);
    expect(find.bySemanticsLabel(RegExp('Selin Koç')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Selin Koç\nGeldim\.')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('%130 yazı boyutunda metin kesilmez', (tester) async {
    moderation.disputeMessages = [
      disputeMessage('b', body: 'Uzun mesaj ' * 40, deletedAt: DateTime(2026)),
      disputeMessage('a', from: null),
    ];
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });
}
