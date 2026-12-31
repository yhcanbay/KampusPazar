import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/conversation_summary.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/screens/chat/chat_screen.dart';
import 'package:kampusmentor/screens/chat/conversations_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/count_badge.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_chat_service.dart';
import '../../support/pump_app.dart';

const network = 'İnternet bağlantını kontrol edip tekrar dene.';

void main() {
  late FakeChatService chat;
  late AppState state;

  setUp(
    () => chat = FakeChatService()
      ..conversations = [
        conversation('c1', unread: 3),
        conversation(
          'c2',
          otherUserId: 'kerem',
          otherName: 'Kerem Tunç',
          kind: MessageKind.system,
          body: 'Kerem Tunç başvurdu.',
          at: DateTime(2026, 12, 19, 13, 5),
        ),
      ],
  );

  Future<void> open(WidgetTester tester, {double scale = 1}) async {
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      chat: chat,
      scale: scale,
    );
    await openScreen(
      tester,
      (services, state) => ConversationsScreen(
        services: services,
        state: state,
        now: () => DateTime(2026, 12, 20, 14, 30),
      ),
    );
  }

  TextStyle styleOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!;

  /// Sohbetlerin rozetleri; zilin rozeti sayılmaz.
  final badges = find.descendant(
    of: find.byType(CustomScrollView),
    matching: find.byType(CountBadge),
  );

  testWidgets('satırlarda tarih, ad, son mesaj ve okunmamış sayısı var', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Bugün\n14.10'), findsOneWidget);
    expect(find.text('Dün'), findsOneWidget);
    expect(find.text('Birlikte bakalım.'), findsOneWidget);
    expect(find.text('Kerem Tunç başvurdu.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Selin Koç')).dy,
      lessThan(tester.getTopLeft(find.text('Kerem Tunç')).dy),
    );

    // Yalnız okunmamışı olan sohbetin adı kalındır ve rozeti vardır.
    expect(styleOf(tester, 'Selin Koç').fontWeight, FontWeight.w700);
    expect(styleOf(tester, 'Selin Koç').color, AppColors.primary);
    expect(styleOf(tester, 'Kerem Tunç').fontWeight, FontWeight.w400);
    expect(styleOf(tester, 'Kerem Tunç').color, AppColors.text);
    expect(tester.widget<CountBadge>(badges).count, 3);
  });

  testWidgets('rozet satırın ortasında, sağdadır', (tester) async {
    await open(tester);
    final badge = tester.getRect(badges);
    final name = tester.getRect(find.text('Selin Koç'));
    final last = tester.getRect(find.text('Birlikte bakalım.'));
    expect(badge.right, 340);
    expect(badge.center.dy, closeTo((name.top + last.bottom) / 2, 0.5));
  });

  testWidgets('ekran okuyucu rozeti okunmamış mesaj sayısıyla okur', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(
      find.bySemanticsLabel(
        RegExp('Selin Koç.*3 okunmamış mesaj', dotAll: true),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  for (final (name, row, text) in [
    (
      'kendi mesajı',
      conversation('c1', mine: true, body: 'Olur.'),
      'Sen: Olur.',
    ),
    (
      'kendi silinen mesajı',
      conversation('c1', mine: true, state: ConversationSummary.deleted),
      'Bu mesaj silindi',
    ),
    (
      'kaldırılan mesaj',
      conversation('c1', state: ConversationSummary.removed),
      'Bu mesaj kaldırıldı',
    ),
    ('satır sonu olan mesaj', conversation('c1', body: 'Bir\nİki'), 'Bir İki'),
  ]) {
    testWidgets('son mesaj: $name', (tester) async {
      chat.conversations = [row];
      await open(tester);
      expect(find.text(text), findsOneWidget);
    });
  }

  testWidgets('uzun son mesaj tek satırda kısalır', (tester) async {
    final long = 'Uzun bir mesaj ' * 20;
    chat.conversations = [conversation('c1', body: long)];
    await open(tester);
    final text = tester.widget<Text>(find.text(long));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets('%130 ölçekte metinler kesilmez', (tester) async {
    await open(tester, scale: 1.3);
    expectNoClippedText(tester);
  });

  testWidgets('[20] sonraki sayfa son sohbetle istenir', (tester) async {
    chat.conversations = [
      for (var n = 1; n <= 21; n++)
        conversation(
          's${'$n'.padLeft(2, '0')}',
          otherName: 'Kişi $n',
          at: DateTime(2026, 12, 20, 9),
        ),
    ];
    await open(tester);
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -2000),
      5000,
    );
    await tester.pumpAndSettle();

    expect(chat.named('fetchConversations'), [
      'fetchConversations',
      'fetchConversations s20',
    ]);
    expect(find.text('Kişi 21'), findsOneWidget);
  });

  testWidgets('sohbet yoksa ilanlara yönlendirir', (tester) async {
    chat.conversations = [];
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      chat: chat,
    );
    state.selectTab(AppState.chatTab);
    await tester.pumpAndSettle();
    expect(
      find.text('Henüz sohbetin yok. İlk başvuruyla birlikte sohbet açılır.'),
      findsOneWidget,
    );

    await tester.tap(find.text('İlanlara göz at'));
    await tester.pumpAndSettle();
    expect(state.selectedTab, AppState.listingsTab);
  });

  testWidgets('yüklenemezse nedeni ve yeniden deneme var', (tester) async {
    chat.failures['fetchConversations'] = AppErrorCode.network;
    await open(tester);
    expect(find.text(network), findsOneWidget);
    await tester.tap(button('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Selin Koç'), findsOneWidget);
  });

  testWidgets('[6] sohbet açılıp dönülünce sayılar kalkar', (tester) async {
    chat
      ..stored = [message('a')]
      ..unreadCount = 3;
    state = await pumpApp(
      tester,
      FakeAuthService(hasSession: true),
      chat: chat,
    );
    state.selectTab(AppState.chatTab);
    await tester.pumpAndSettle();
    // Biri listede, öteki alt menüde.
    expect(find.text('3'), findsNWidgets(2));

    await tester.tap(find.text('Selin Koç'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    chat
      ..conversations = [conversation('c1')]
      ..unreadCount = 0;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(ChatScreen), findsNothing);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('[7] yalnız sistem mesajı olan sohbette rozet yoktur', (
    tester,
  ) async {
    chat.conversations = [chat.conversations.last];
    await open(tester);
    expect(badges, findsNothing);
  });

  testWidgets('[8] sekmede bütün sohbetlerin sayısı görünür', (tester) async {
    final semantics = tester.ensureSemantics();
    chat.unreadCount = 5;
    await pumpApp(tester, FakeAuthService(hasSession: true), chat: chat);
    final bar = find.byType(NavigationBar);
    expect(find.descendant(of: bar, matching: find.text('5')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('5 okunmamış mesaj')), findsOneWidget);
    semantics.dispose();
  });
}
