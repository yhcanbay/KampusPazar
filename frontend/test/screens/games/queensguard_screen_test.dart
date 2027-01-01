import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/daily_puzzle.dart';
import 'package:kampusmentor/models/queensguard_board.dart';
import 'package:kampusmentor/screens/games/games_screen.dart';
import 'package:kampusmentor/screens/games/queensguard_board_view.dart';
import 'package:kampusmentor/screens/games/queensguard_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/crown_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_game_service.dart';
import '../../support/pump_app.dart';

const networkMessage = 'İnternet bağlantını kontrol edip tekrar dene.';
const clearQuestion = 'Bütün taçlar ve çarpılar silinsin mi?';
const storeKey = 'puzzle_elif_p-queens';
const solved = [3, 0, 6, 4, 7, 5, 2, 8, 1, 9];

/// Satırı ve sütunu 1'den başlayan kare.
Finder cell(int row, int column) => find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      (widget.properties.label ?? '').startsWith(
        '$row. satır, $column. sütun, ',
      ),
);

String labelOf(WidgetTester tester, int row, int column) =>
    tester.widget<Semantics>(cell(row, column)).properties.label!;

CrownIcon crownIn(WidgetTester tester, int row, int column) => tester.widget(
  find.descendant(of: cell(row, column), matching: find.byType(CrownIcon)),
);

void main() {
  late FakeAuthService auth;
  late FakeGameService games;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService(hasSession: true);
    games = FakeGameService();
  });

  /// 10 × 10 tahtada taçlar [crowns] sütunlarında durur; -1 satırı boştur.
  void store(List<int> crowns) {
    final puzzle = rowPuzzle(10);
    final board = QueensguardBoard(size: 10, regions: puzzle.regions);
    for (final (row, column) in crowns.indexed) {
      if (column >= 0) board.cells[row * 10 + column] = QueensguardMark.crown;
    }
    games.queensguard = puzzle;
    SharedPreferences.setMockInitialValues({
      storeKey: jsonEncode(board.toJson()),
    });
  }

  Future<List<dynamic>?> stored() async {
    final value = (await SharedPreferences.getInstance()).getString(storeKey);
    return value == null
        ? null
        : (jsonDecode(value) as Map<String, dynamic>)['cells'] as List;
  }

  /// Oyunlar ekranının üstünde bulmacayı açar.
  Future<void> open(
    WidgetTester tester, {
    QueensguardPuzzle? puzzle,
    int reward = 2,
    double scale = 1,
    Size? size,
  }) async {
    if (puzzle != null) games.queensguard = puzzle;
    await pumpApp(tester, auth, games: games, scale: scale);
    if (size != null) tester.view.physicalSize = size;
    await openScreen(
      tester,
      (services, state) => GamesScreen(
        services: services,
        state: state,
        now: () => DateTime.utc(2026, 12, 20, 11, 30),
      ),
    );
    await openScreen(
      tester,
      (services, state) => QueensguardScreen(
        services: services,
        state: state,
        puzzle: games.queensguard! as QueensguardPuzzle,
        reward: reward,
        streakBonus: 50,
      ),
    );
  }

  Future<void> tapCell(
    WidgetTester tester,
    int row,
    int column, {
    int times = 1,
  }) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(cell(row, column));
      await tester.pump();
    }
  }

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byIcon(Icons.arrow_back));

  List<String> submissions() => [
    for (final call in games.calls)
      if (call.startsWith('submit')) call,
  ];

  Rect boardRect(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(QueensguardBoardView),
          matching: find.byType(CustomPaint),
        )
        .first,
  );

  group('yerleşim', () {
    testWidgets('SCR-017 tahta, açıklamalar ve düğme', (tester) async {
      await open(tester);
      expect(find.text('Queensguard'), findsOneWidget);
      expect(find.text('Zor · 2 kredi'), findsOneWidget);

      final board = boardRect(tester);
      expect(board.size, const Size(316, 316));
      expect(board.center.dx, 180);
      expect(tester.getSize(cell(1, 1)), const Size(39, 39));

      final rule = tester.getRect(
        find.text(
          'Her satırda, her sütunda ve kalın çizgiyle ayrılan her bölgede bir '
          'taç olmalı. Taçlar çapraz da olsa yan yana gelemez.',
        ),
      );
      final hint = tester.getRect(
        find.text(
          'Bir kez dokun: çarpı. İki kez dokun: taç. Üçüncü dokunuş temizler.',
        ),
      );
      final clear = tester.getRect(button('Tahtayı temizle'));
      expect(rule.top - board.bottom, 16);
      expect(hint.top - rule.bottom, 16);
      expect(clear.top - hint.bottom, 16);
      expect(clear.width, 328);
      expect(button('Tekrar gönder'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('ödül alınmayacaksa yalnız zorluk yazar', (tester) async {
      await open(tester, reward: 0);
      expect(find.text('Zor'), findsOneWidget);
    });

    for (final (size, cellSize) in [(5, 62.4), (12, 26.0)]) {
      testWidgets('$size karelik tahta aynı dış ölçüye sığar', (tester) async {
        await open(tester, puzzle: rowPuzzle(size));
        expect(tester.takeException(), isNull);
        expect(boardRect(tester).width, closeTo(316, 0.01));
        expect(boardRect(tester).height, closeTo(316, 0.01));
        expect(tester.getSize(cell(1, 1)).width, closeTo(cellSize, 0.001));
        expect(tester.getSize(cell(size, size)), tester.getSize(cell(1, 1)));
        expect(cell(size + 1, 1), findsNothing);

        await tapCell(tester, size, size, times: 2);
        expect(
          crownIn(tester, size, size).size,
          closeTo(cellSize * 0.6, 0.001),
        );
      });
    }

    testWidgets('dar ekranda tahta küçülür', (tester) async {
      await open(tester, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(cell(8, 8)), const Size(34, 34));
      expect(boardRect(tester).left, greaterThanOrEqualTo(20));
    });

    testWidgets('%130 yazıda tahta büyümez, metinler kesilmez', (tester) async {
      store(solved);
      await open(tester, scale: 1.3);
      expect(boardRect(tester).width, closeTo(316, 0.01));
      expectNoClippedText(tester);
      await tester.ensureVisible(button('Tahtayı temizle'));
      await tapAndSettle(tester, button('Tahtayı temizle'));
      expect(find.text(clearQuestion), findsOneWidget);
      expectNoClippedText(tester);
    });
  });

  group('dokunma', () {
    testWidgets('çarpı, taç, boş; kare konumu, bölgesi ve durumuyla okunur', (
      tester,
    ) async {
      await open(tester);
      expect(labelOf(tester, 3, 5), '3. satır, 5. sütun, 3. bölge, boş');
      await tapCell(tester, 3, 5);
      expect(labelOf(tester, 3, 5), endsWith('3. bölge, çarpı'));
      expect(find.byType(CrownIcon), findsNothing);
      await tapCell(tester, 3, 5);
      expect(labelOf(tester, 3, 5), endsWith('3. bölge, taç'));
      final crown = crownIn(tester, 3, 5);
      expect((crown.color, crown.isUnderlined), (AppColors.primary, false));
      expect(crown.size, closeTo(23.4, 0.001));
      expect(
        tester.getCenter(find.byType(CrownIcon)),
        offsetMoreOrLessEquals(tester.getCenter(cell(3, 5)), epsilon: 0.01),
      );

      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(cell(3, 5)),
        matchesSemantics(
          label: '3. satır, 5. sütun, 3. bölge, taç',
          hasTapAction: true,
        ),
      );
      handle.dispose();
      await tapCell(tester, 3, 5);
      expect(labelOf(tester, 3, 5), endsWith('boş'));
    });

    testWidgets('çapraz komşu iki taç kırmızı ve altı çizilidir', (
      tester,
    ) async {
      await open(tester);
      await tapCell(tester, 3, 3, times: 2);
      await tapCell(tester, 4, 4, times: 2);
      await tapCell(tester, 1, 7, times: 2);
      for (final (row, column, region) in [(3, 3, 1), (4, 4, 3)]) {
        final crown = crownIn(tester, row, column);
        expect((crown.color, crown.isUnderlined), (AppColors.note, true));
        expect(
          labelOf(tester, row, column),
          '$row. satır, $column. sütun, $region. bölge, taç, hatalı',
        );
      }
      expect(crownIn(tester, 1, 7).isUnderlined, isFalse);

      await tapCell(tester, 4, 4);
      expect(crownIn(tester, 3, 3).color, AppColors.primary);
      expect(submissions(), isEmpty);
    });
  });

  group('saklama', () {
    testWidgets('[FR-062 AC4] yarım tahta aynı gün geri gelir', (tester) async {
      await open(tester);
      await tapCell(tester, 1, 1);
      await tapCell(tester, 2, 3, times: 2);
      await goBack(tester);
      expect(find.text('Zor · Yarım kaldı'), findsOneWidget);

      await tapAndSettle(tester, find.text('Queensguard'));
      expect(labelOf(tester, 1, 1), endsWith('çarpı'));
      expect(labelOf(tester, 2, 3), endsWith('taç'));
      expect(labelOf(tester, 8, 8), endsWith('boş'));
    });

    testWidgets('[FR-062 AC4] yeni günün bulmacası boş gelir', (tester) async {
      store(solved);
      games.queensguard = queensguardPuzzle(id: 'p-yeni');
      await open(tester);
      expect(find.byType(CrownIcon), findsNothing);
      final clear = button('Tahtayı temizle');
      expect(isEnabled(tester, clear), isFalse);
    });

    testWidgets('son işaret silinince yarım sayılmaz', (tester) async {
      await open(tester);
      await tapCell(tester, 1, 1);
      expect((await stored())!.first, 1);
      await tapCell(tester, 1, 1);
      expect((await stored())!.first, 2);
      await tapCell(tester, 1, 1);
      expect(await stored(), isNull);
    });
  });

  group('temizleme', () {
    testWidgets('tahta boşken düğme pasiftir; onay sorulur', (tester) async {
      await open(tester);
      final clear = button('Tahtayı temizle');
      expect(isEnabled(tester, clear), isFalse);
      await tapCell(tester, 1, 1);
      await tapCell(tester, 2, 3, times: 2);
      expect(isEnabled(tester, clear), isTrue);

      await tapAndSettle(tester, clear);
      expect(find.text(clearQuestion), findsOneWidget);
      await tapAndSettle(tester, button('Geri dön'));
      expect(labelOf(tester, 1, 1), endsWith('çarpı'));
      expect(await stored(), isNotNull);

      await tapAndSettle(tester, clear);
      await tapAndSettle(tester, button('Temizle'));
      expect(find.text(clearQuestion), findsNothing);
      expect(labelOf(tester, 1, 1), endsWith('boş'));
      expect(labelOf(tester, 2, 3), endsWith('boş'));
      expect(isEnabled(tester, clear), isFalse);
      expect(await stored(), isNull);
    });
  });

  group('gönderme', () {
    testWidgets('son taç konunca gönderilir ve kazanılır', (tester) async {
      store([...solved.take(9), -1]);
      await open(tester);
      await tapCell(tester, 10, 10);
      expect(submissions(), isEmpty);
      await tapCell(tester, 10, 10);
      await tester.pumpAndSettle();
      expect(submissions(), ['submit p-queens|3064752819']);
      expect(find.text('Çözdün!'), findsOneWidget);
      expect(find.text('2 kredi hesabına geçti.'), findsOneWidget);
      expect(await stored(), isNull);

      await tapAndSettle(tester, button('Diğer bulmacalar'));
      expect(find.byType(QueensguardScreen), findsNothing);
      expect(find.text('Zor · Çözüldü'), findsOneWidget);
    });

    testWidgets('fazla taç kaldırılınca tahta tamamlanırsa gönderilir', (
      tester,
    ) async {
      store(solved);
      final json = (await stored())!..[0] = 2;
      SharedPreferences.setMockInitialValues({
        storeKey: jsonEncode({'cells': json}),
      });
      await open(tester);
      expect(crownIn(tester, 1, 1).isUnderlined, isTrue);
      expect(button('Tekrar gönder'), findsNothing);
      await tapCell(tester, 1, 1);
      await tester.pumpAndSettle();
      expect(submissions(), ['submit p-queens|3064752819']);
      expect(find.text('Çözdün!'), findsOneWidget);
    });

    testWidgets('[FR-062 AC2] çapraz komşu taç varken gönderilmez', (
      tester,
    ) async {
      store([3, 0, 6, 5, 7, 4, 2, 8, 1, -1]);
      await open(tester);
      await tapCell(tester, 10, 10, times: 2);
      await tester.pumpAndSettle();
      expect(submissions(), isEmpty);
      expect(button('Tekrar gönder'), findsNothing);
      expect(crownIn(tester, 3, 7).color, AppColors.note);
      expect(crownIn(tester, 4, 6).color, AppColors.note);
      expect(crownIn(tester, 10, 10).color, AppColors.primary);
    });

    testWidgets('gönderilirken geri tuşu çalışmaz, tahta kilitlidir', (
      tester,
    ) async {
      final pending = games.pending['submit'] = Completer<void>();
      store([...solved.take(9), -1]);
      await open(tester);
      await tapCell(tester, 10, 10, times: 2);
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(button('Tekrar gönder'), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.tap(cell(1, 1), warnIfMissed: false);
      await tester.tap(button('Tahtayı temizle'), warnIfMissed: false);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(QueensguardScreen), findsOneWidget);
      expect(find.text(clearQuestion), findsNothing);
      expect(labelOf(tester, 1, 1), endsWith('boş'));

      pending.complete();
      await tester.pumpAndSettle();
      expect(find.text('Çözdün!'), findsOneWidget);
    });

    testWidgets('bağlantı yokken [Tekrar gönder]; çarpı koymak göndermez', (
      tester,
    ) async {
      games.failures['submit'] = AppErrorCode.network;
      store([...solved.take(9), -1]);
      await open(tester);
      await tapCell(tester, 10, 10, times: 2);
      await tester.pumpAndSettle();
      expect(find.text(networkMessage), findsOneWidget);
      final resend = button('Tekrar gönder');
      expect(
        tester.getRect(resend).top - boardRect(tester).bottom,
        closeTo(16, 0.01),
      );

      await tapCell(tester, 1, 1);
      await tester.pumpAndSettle();
      expect(submissions(), hasLength(1));
      await goBack(tester);
      await tapAndSettle(tester, find.text('Queensguard'));
      expect(submissions(), hasLength(1));

      await tapAndSettle(tester, resend);
      expect(submissions(), hasLength(2));
      expect(submissions().toSet(), hasLength(1));
      expect(find.text('Çözdün!'), findsOneWidget);
    });

    testWidgets('sunucu beklenmedik biçimde yanlış derse tahta açılır', (
      tester,
    ) async {
      games.rejects = true;
      store([...solved.take(9), -1]);
      await open(tester);
      await tapCell(tester, 10, 10, times: 2);
      await tester.pumpAndSettle();
      expect(find.text('Bir şeyler ters gitti. Tekrar dene.'), findsOneWidget);
      expect(button('Tekrar gönder'), findsOneWidget);
      await tapCell(tester, 10, 10);
      expect(labelOf(tester, 10, 10), endsWith('boş'));
      expect(await stored(), isNotNull);
    });

    testWidgets('gün değiştiyse tahta silinir ve Oyunlar yenilenir', (
      tester,
    ) async {
      games.failures['submit'] = AppErrorCode.puzzleExpired;
      store([...solved.take(9), -1]);
      await open(tester);
      await tapCell(tester, 10, 10, times: 2);
      await tester.pumpAndSettle();
      expect(
        find.text('Yeni gün başladı. Bu bulmacanın süresi doldu.'),
        findsOneWidget,
      );
      expect(await stored(), isNull);
      games.calls.clear();
      await tapAndSettle(tester, button('Yeni bulmacalar'));
      expect(find.byType(QueensguardScreen), findsNothing);
      expect(games.calls, ['fetchToday']);
    });
  });
}
