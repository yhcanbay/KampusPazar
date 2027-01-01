import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/daily_puzzle.dart';
import 'package:kampusmentor/models/game_result.dart';
import 'package:kampusmentor/models/sudoku_board.dart';
import 'package:kampusmentor/screens/games/games_screen.dart';
import 'package:kampusmentor/screens/games/sudoku_board_view.dart';
import 'package:kampusmentor/screens/games/sudoku_screen.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/state/app_state.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/secondary_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth_service.dart';
import '../../support/fake_game_service.dart';
import '../../support/fake_wallet_service.dart';
import '../../support/pump_app.dart';

const wrongMessage = 'Henüz doğru değil. Rakamlarını kontrol et.';
const networkMessage = 'İnternet bağlantını kontrol edip tekrar dene.';
const storeKey = 'puzzle_elif_p-sudoku';

/// Çözülmüş tahta; [empty] hücresi boştur.
SudokuBoard almostSolved({int? empty}) {
  final board = SudokuBoard(sudokuPuzzle().givens);
  for (var i = 0; i < 81; i++) {
    if (!board.isGiven(i) && i != empty) board.enterDigit(i, sudokuSolution[i]);
  }
  return board;
}

Finder labelled(bool Function(String label) test) => find.byWidgetPredicate(
  (widget) => widget is Semantics && test(widget.properties.label ?? ''),
);

/// Satırı ve sütunu 1'den başlayan hücre.
Finder cell(int row, int column) =>
    labelled((label) => label.startsWith('$row. satır, $column. sütun, '));

/// Tuş takımındaki tuş.
Finder key(String label) => labelled((other) => other == label);

String labelOf(WidgetTester tester, int row, int column) =>
    tester.widget<Semantics>(cell(row, column)).properties.label!;

Text textIn(WidgetTester tester, int row, int column) => tester.widget<Text>(
  find.descendant(of: cell(row, column), matching: find.byType(Text)),
);

Color? backgroundOf(WidgetTester tester, int row, int column) {
  final container = tester.widget<Container>(
    find.descendant(of: cell(row, column), matching: find.byType(Container)),
  );
  return (container.decoration! as BoxDecoration).color;
}

void main() {
  late FakeAuthService auth;
  late FakeGameService games;
  late FakeWalletService wallet;
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    auth = FakeAuthService(hasSession: true);
    games = FakeGameService();
    wallet = FakeWalletService();
  });

  void store(SudokuBoard board) => SharedPreferences.setMockInitialValues({
    storeKey: jsonEncode(board.toJson()),
  });

  Future<Map<String, dynamic>?> stored() async {
    final value = (await SharedPreferences.getInstance()).getString(storeKey);
    return value == null ? null : jsonDecode(value) as Map<String, dynamic>;
  }

  /// Oyunlar ekranının üstünde bulmacayı açar.
  Future<void> open(
    WidgetTester tester, {
    SudokuPuzzle? puzzle,
    int reward = 2,
    int streakBonus = 50,
    double scale = 1,
    Size? size,
  }) async {
    state = await pumpApp(
      tester,
      auth,
      wallet: wallet,
      games: games,
      scale: scale,
    );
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
      (services, state) => SudokuScreen(
        services: services,
        state: state,
        puzzle: puzzle ?? sudokuPuzzle(),
        reward: reward,
        streakBonus: streakBonus,
      ),
    );
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(key(label));
    await tester.pump();
  }

  Future<void> write(
    WidgetTester tester,
    int row,
    int column,
    int digit,
  ) async {
    await tester.tap(cell(row, column));
    await tester.pump();
    await press(tester, '$digit');
  }

  Future<void> goBack(WidgetTester tester) =>
      tapAndSettle(tester, find.byIcon(Icons.arrow_back));

  List<String> submissions() => [
    for (final call in games.calls)
      if (call.startsWith('submit')) call,
  ];

  group('yerleşim', () {
    testWidgets('SCR-016 tahta, seçici ve tuşlar', (tester) async {
      await open(tester);

      expect(find.text('Sudoku'), findsOneWidget);
      expect(find.text('Orta · 2 kredi'), findsOneWidget);
      expect(
        find.text('Her satırda, sütunda ve kutuda 1–9 birer kez bulunur.'),
        findsOneWidget,
      );
      expect(button('Tekrar gönder'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      final board = tester.getRect(
        find
            .descendant(
              of: find.byType(SudokuBoardView),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(board.size, const Size(319, 319));
      expect(board.center.dx, 180);
      expect(tester.getSize(cell(1, 1)), const Size(35, 35));

      expect(tester.getSize(key('1')).height, 48);
      expect(tester.getTopLeft(key('5')).dy, tester.getTopLeft(key('1')).dy);
      expect(tester.getTopLeft(key('6')).dx, tester.getTopLeft(key('1')).dx);
      expect(
        tester.getTopLeft(key('6')).dy - tester.getBottomLeft(key('1')).dy,
        8,
      );
      expect(tester.getTopLeft(key('Sil')).dx, tester.getTopLeft(key('5')).dx);
      expect(
        tester.getTopLeft(key('2')).dx - tester.getTopRight(key('1')).dx,
        8,
      );
    });

    testWidgets('Mini Sudoku aynı dış ölçüde 6 × 6 tahtadır', (tester) async {
      await open(tester, puzzle: miniPuzzle(), reward: 0);
      expect(find.text('Mini Sudoku'), findsOneWidget);
      expect(find.text('Kolay'), findsOneWidget);
      expect(tester.getSize(cell(1, 1)), const Size(52.5, 52.5));
      expect(cell(6, 6), findsOneWidget);
      expect(cell(7, 1), findsNothing);
      expect(key('6'), findsOneWidget);
      expect(key('7'), findsNothing);
      expect(
        find.text('Her satırda, sütunda ve kutuda 1–6 birer kez bulunur.'),
        findsOneWidget,
      );
    });

    testWidgets('dar ekranda tahta küçülür, rakamlar orantılı kalır', (
      tester,
    ) async {
      await open(tester, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      expect(tester.getSize(cell(9, 9)), const Size(30, 30));
      expect(tester.getTopLeft(cell(1, 1)).dx, greaterThanOrEqualTo(20));
      expect(
        textIn(tester, 1, 1).style!.fontSize,
        closeTo(20 * 30 / 35, 0.001),
      );
    });

    testWidgets('kutu çizgileri kalın, hücre çizgileri incedir', (
      tester,
    ) async {
      // Kutu çizgisi hücre çizgisinin üstüne çizilir; varsa görünen odur.
      BorderSide side(int row, int column, {required bool right}) {
        final container = tester.widget<Container>(
          find.descendant(
            of: cell(row, column),
            matching: find.byType(Container),
          ),
        );
        BorderSide of(Decoration? decoration) {
          final border = (decoration! as BoxDecoration).border! as Border;
          return right ? border.right : border.bottom;
        }

        final box = of(container.foregroundDecoration);
        return box == BorderSide.none ? of(container.decoration) : box;
      }

      const thick = BorderSide(color: AppColors.primary, width: 2);
      const thin = BorderSide(color: AppColors.divider);
      await open(tester);
      expect(side(1, 3, right: true), thick);
      expect(side(1, 2, right: true), thin);
      expect(side(1, 9, right: true), BorderSide.none);
      expect(side(3, 1, right: false), thick);
      expect(side(2, 1, right: false), thin);
      expect(side(9, 1, right: false), BorderSide.none);
      await goBack(tester);

      await openScreen(
        tester,
        (services, state) => SudokuScreen(
          services: services,
          state: state,
          puzzle: miniPuzzle(),
          reward: 2,
          streakBonus: 50,
        ),
      );
      expect(side(1, 3, right: true), thick);
      expect(side(2, 1, right: false), thick);
      expect(side(3, 1, right: false), thin);
    });

    testWidgets('ilk boş hücre seçilidir; satırı, sütunu ve kutusu boyalıdır', (
      tester,
    ) async {
      await open(tester);
      expect(backgroundOf(tester, 1, 3), AppColors.divider);
      expect(backgroundOf(tester, 1, 9), AppColors.grid);
      expect(backgroundOf(tester, 9, 3), AppColors.grid);
      expect(backgroundOf(tester, 3, 1), AppColors.grid);
      expect(backgroundOf(tester, 4, 4), AppColors.surface);

      // Verilen hücre de seçilebilir.
      await tester.tap(cell(5, 1));
      await tester.pump();
      expect(backgroundOf(tester, 5, 1), AppColors.divider);
      expect(backgroundOf(tester, 1, 9), AppColors.surface);
    });

    testWidgets('verilen rakam kalın, kullanıcınınki mavidir', (tester) async {
      await open(tester);
      await write(tester, 1, 3, 4);
      final given = textIn(tester, 1, 1).style!;
      expect(
        (given.color, given.fontWeight),
        (AppColors.text, FontWeight.w700),
      );
      final own = textIn(tester, 1, 3).style!;
      expect((own.color, own.fontWeight), (AppColors.primary, FontWeight.w400));
      expect(own.fontSize, 20);
    });

    testWidgets('%130 yazıda tahta büyümez, öteki metinler kesilmez', (
      tester,
    ) async {
      store(almostSolved());
      await open(tester, scale: 1.3);
      expectNoClippedText(tester);
      expect(tester.getSize(cell(1, 1)), const Size(35, 35));
      expect(textIn(tester, 1, 1).textScaler, TextScaler.noScaling);
      await tapAndSettle(tester, key('Sil'));
      expectNoClippedText(tester);
    });

    testWidgets('ekran okuyucu hücreyi konumu ve içeriğiyle okur', (
      tester,
    ) async {
      await open(tester);
      expect(labelOf(tester, 1, 1), '1. satır, 1. sütun, 5');
      expect(labelOf(tester, 3, 5), '3. satır, 5. sütun, boş');
      await write(tester, 3, 5, 5);
      expect(labelOf(tester, 3, 5), '3. satır, 5. sütun, 5, hatalı');
      await write(tester, 3, 5, 4);
      expect(labelOf(tester, 3, 5), '3. satır, 5. sütun, 4');
      await press(tester, 'Sil');
      await tester.tap(find.text('Not'));
      await tester.pump();
      await press(tester, '7');
      await press(tester, '1');
      expect(labelOf(tester, 3, 5), '3. satır, 5. sütun, notlar 1, 7');

      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(cell(3, 5)),
        matchesSemantics(
          label: '3. satır, 5. sütun, notlar 1, 7',
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(key('Sil')),
        matchesSemantics(label: 'Sil', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });

  group('yazma', () {
    testWidgets('aynı rakama yeniden basınca silinir', (tester) async {
      await open(tester);
      await press(tester, '4');
      expect(textIn(tester, 1, 3).data, '4');
      await press(tester, '4');
      expect(labelOf(tester, 1, 3), endsWith('boş'));
    });

    testWidgets('verilen hücre değişmez', (tester) async {
      await open(tester);
      await write(tester, 1, 1, 4);
      expect(textIn(tester, 1, 1).data, '5');
      await press(tester, 'Sil');
      expect(textIn(tester, 1, 1).data, '5');
      expect(await stored(), isNull);
    });

    testWidgets('notlar rakam yazılınca silinir', (tester) async {
      await open(tester);
      await tester.tap(find.text('Not'));
      await tester.pump();
      await press(tester, '1');
      await press(tester, '7');
      final notes = tester
          .widgetList<Text>(
            find.descendant(of: cell(1, 3), matching: find.byType(Text)),
          )
          .toList();
      expect(notes.map((note) => note.data), ['1', '7']);
      expect(notes.first.style!.fontSize, 10);
      await tester.tap(find.text('Rakam'));
      await tester.pump();
      await press(tester, '4');
      expect(labelOf(tester, 1, 3), endsWith('sütun, 4'));
      await press(tester, 'Sil');
      expect(labelOf(tester, 1, 3), endsWith('boş'));
    });

    testWidgets('satırda tekrar eden iki 5 kırmızı ve altı çizilidir', (
      tester,
    ) async {
      await open(tester);
      await write(tester, 1, 9, 5);
      for (final column in [1, 9]) {
        final style = textIn(tester, 1, column).style!;
        expect(style.color, AppColors.error);
        expect(style.decoration, TextDecoration.underline);
      }
      expect(textIn(tester, 1, 2).style!.decoration, isNull);
    });
  });

  group('saklama', () {
    testWidgets('[FR-062 AC4] yarım tahta aynı gün geri gelir', (tester) async {
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.tap(cell(1, 4));
      await tester.tap(find.text('Not'));
      await tester.pump();
      await press(tester, '6');
      await goBack(tester);
      expect(find.text('Orta · Yarım kaldı'), findsOneWidget);

      await tapAndSettle(tester, find.text('Sudoku'));
      expect(labelOf(tester, 1, 3), endsWith('sütun, 4'));
      expect(labelOf(tester, 1, 4), endsWith('notlar 6'));
      expect(backgroundOf(tester, 1, 4), AppColors.divider);
    });

    testWidgets('[FR-062 AC4] yeni günün bulmacası boş gelir', (tester) async {
      store(almostSolved(empty: 2));
      await open(tester, puzzle: sudokuPuzzle(id: 'p-yeni'));
      expect(labelOf(tester, 1, 4), endsWith('boş'));
    });

    testWidgets('bütün yazılanlar silinince yarım sayılmaz', (tester) async {
      await open(tester);
      await press(tester, '4');
      expect((await stored())!['cells'], contains(4));
      await press(tester, 'Sil');
      expect(await stored(), isNull);
    });
  });

  group('gönderme', () {
    testWidgets('dolunca kendiliğinden gönderilir ve kazanılır', (
      tester,
    ) async {
      store(almostSolved(empty: 2));
      await open(tester);
      wallet.calls.clear();
      auth.calls.clear();
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();

      expect(submissions(), ['submit p-sudoku|${sudokuSolution.join()}']);
      expect(find.text('Çözdün!'), findsOneWidget);
      expect(find.text('2 kredi hesabına geçti.'), findsOneWidget);
      expect(
        find.text('Serin 5 gün. 2 gün daha oyna, 50 kredi kazan.'),
        findsOneWidget,
      );
      expect(wallet.calls, ['fetchBalance']);
      expect(auth.calls, ['fetchProfile']);
      expect(await stored(), isNull);

      await tapAndSettle(tester, button('Diğer bulmacalar'));
      expect(find.byType(SudokuScreen), findsNothing);
      expect(find.text('Orta · Çözüldü'), findsOneWidget);
    });

    testWidgets('pencere geri tuşuyla kapanınca da Oyunlar açılır', (
      tester,
    ) async {
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SudokuScreen), findsNothing);
      expect(find.text('Günün bulmacaları'), findsOneWidget);
    });

    testWidgets('tekrar varken dolu tahta gönderilmez', (tester) async {
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 6);
      await tester.pumpAndSettle();
      expect(submissions(), isEmpty);
      expect(button('Tekrar gönder'), findsNothing);
      expect(textIn(tester, 1, 3).style!.color, AppColors.error);
    });

    testWidgets('gönderilirken geri tuşu çalışmaz, tahta kilitlidir', (
      tester,
    ) async {
      final pending = games.pending['submit'] = Completer<void>();
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pump();
      final line = find.byType(LinearProgressIndicator);
      expect(tester.getTopLeft(line), const Offset(0, 56));
      expect(tester.getSize(line).width, 360);

      await tester.binding.handlePopRoute();
      await tester.tap(find.byIcon(Icons.arrow_back));
      // Ekran kapanıyorsa ilk kare geçişi başlatır, ikincisi bitirir.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SudokuScreen), findsOneWidget);
      await tester.tap(key('Sil'), warnIfMissed: false);
      await tester.tap(cell(9, 9), warnIfMissed: false);
      await tester.pump();
      expect(textIn(tester, 1, 3).data, '4');
      expect(backgroundOf(tester, 1, 3), AppColors.divider);

      pending.complete();
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      expect(find.text('Çözdün!'), findsOneWidget);
      expect(button('Tekrar gönder'), findsNothing);
    });

    testWidgets('gönderilirken başka parmakla basılan tuş işlemez', (
      tester,
    ) async {
      final pending = games.pending['submit'] = Completer<void>();
      store(almostSolved(empty: 2));
      await open(tester);
      await tester.tap(cell(1, 3));
      await tester.pump();
      final other = await tester.startGesture(tester.getCenter(key('Sil')));
      await tester.tap(key('4'));
      await other.up();
      await tester.pump();
      expect(textIn(tester, 1, 3).data, '4');
      pending.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('yanlış tahta, bir hücresi değişmeden yeniden gönderilmez', (
      tester,
    ) async {
      games.rejects = true;
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      expect(submissions(), hasLength(1));
      expect(find.text(wrongMessage), findsOneWidget);
      expect(button('Tekrar gönder'), findsNothing);
      expect((await stored())!['rejected'], isTrue);

      // Verilen hücredeki tuş rakam değiştirmez.
      await write(tester, 1, 1, 9);
      await goBack(tester);
      await tapAndSettle(tester, find.text('Sudoku'));
      expect(submissions(), hasLength(1));
      expect(button('Tekrar gönder'), findsNothing);

      await write(tester, 1, 3, 4);
      expect((await stored())!.containsKey('rejected'), isFalse);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      expect(submissions(), hasLength(2));
      expect(find.byType(SudokuScreen), findsOneWidget);
    });

    testWidgets('[FR-062 AC5] bağlantı yokken gönderilemez, sonra gönderilir', (
      tester,
    ) async {
      games.failures['submit'] = AppErrorCode.network;
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      expect(find.text(networkMessage), findsOneWidget);
      expect(textIn(tester, 1, 3).data, '4');
      final resend = find.byType(SecondaryButton);
      expect(
        tester.getTopLeft(resend).dy,
        greaterThan(tester.getBottomLeft(cell(9, 1)).dy),
      );
      expect(
        tester.getBottomLeft(resend).dy,
        lessThan(tester.getTopLeft(find.text('Rakam')).dy),
      );

      await tapAndSettle(tester, button('Tekrar gönder'));
      expect(submissions(), hasLength(2));
      expect(submissions().toSet(), hasLength(1));
      expect(find.text('Çözdün!'), findsOneWidget);
    });

    testWidgets('gönderilememiş dolu tahta kendiliğinden gönderilmez', (
      tester,
    ) async {
      store(almostSolved());
      await open(tester);
      expect(submissions(), isEmpty);
      expect(button('Tekrar gönder'), findsOneWidget);
      // Verilen hücreye basmak tahtayı değiştirmez.
      await write(tester, 1, 1, 9);
      await tester.pumpAndSettle();
      expect(submissions(), isEmpty);

      await tapAndSettle(tester, button('Tekrar gönder'));
      expect(find.text('Çözdün!'), findsOneWidget);
    });

    testWidgets('kredi sınırı aşılırsa tahta korunur', (tester) async {
      games.failures['submit'] = AppErrorCode.creditLimitExceeded;
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      expect(
        find.text('Kredi tutarı desteklenen sınırı aşıyor.'),
        findsOneWidget,
      );
      expect(button('Tekrar gönder'), findsOneWidget);
      expect((await stored())!.containsKey('rejected'), isFalse);
    });

    testWidgets('gün değiştiyse eski tahta silinir ve Oyunlar yenilenir', (
      tester,
    ) async {
      games.failures['submit'] = AppErrorCode.puzzleExpired;
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      await tester.pumpAndSettle();
      expect(
        find.text('Yeni gün başladı. Bu bulmacanın süresi doldu.'),
        findsOneWidget,
      );
      expect(find.text('Çözdün!'), findsNothing);
      expect(await stored(), isNull);

      games.calls.clear();
      await tapAndSettle(tester, button('Yeni bulmacalar'));
      expect(find.byType(SudokuScreen), findsNothing);
      expect(games.calls, ['fetchToday']);
    });

    testWidgets('gönderilirken oturum kapanırsa ekran hata vermez', (
      tester,
    ) async {
      games.failures['submit'] = AppErrorCode.accountSuspended;
      final pending = games.pending['submit'] = Completer<void>();
      store(almostSolved(empty: 2));
      await open(tester);
      await write(tester, 1, 3, 4);
      unawaited(state.signOut());
      await tester.pump(const Duration(seconds: 1));
      pending.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(SudokuScreen), findsNothing);
    });
  });

  group('kazanma penceresi', () {
    GameResult result({
      bool rewarded = true,
      bool limitReached = false,
      int streak = 5,
      bool completed = false,
      int bonus = 0,
      int days = 7,
    }) => GameResult(
      rewarded: rewarded,
      rewardAmount: rewarded ? 2 : 0,
      limitReached: limitReached,
      streak: streak,
      streakCompleted: completed,
      streakBonus: bonus,
      streakDays: days,
    );

    /// Penceredeki metinler; başlık ve düğme dışındakiler.
    Future<List<String>> win(
      WidgetTester tester,
      GameResult value, {
      int streakBonus = 50,
      double scale = 1,
    }) async {
      games.result = value;
      store(almostSolved());
      await open(tester, streakBonus: streakBonus, scale: scale);
      await tapAndSettle(tester, button('Tekrar gönder'));
      expectNoClippedText(tester);
      final sheet = find.byType(BottomSheet);
      final circle = find.descendant(
        of: sheet,
        matching: find.byType(CreditCircle),
      );
      expect(circle, value.rewarded ? findsOneWidget : findsNothing);
      return [
        for (final text in tester.widgetList<Text>(
          find.descendant(of: sheet, matching: find.byType(Text)),
        ))
          if (!{'Çözdün!', '+2', 'Diğer bulmacalar'}.contains(text.data))
            text.data!,
      ];
    }

    testWidgets('seri tamamlanınca bonus yazar', (tester) async {
      expect(await win(tester, result(streak: 0, completed: true, bonus: 50)), [
        '2 kredi hesabına geçti.',
        '7 günlük seri tamam! 50 kredi daha kazandın.',
      ]);
    });

    testWidgets('serinin tamamlandığı gün sonraki bulmaca', (tester) async {
      expect(await win(tester, result(streak: 0)), ['2 kredi hesabına geçti.']);
    });

    testWidgets('sınır dolu, seri sürüyor', (tester) async {
      expect(await win(tester, result(rewarded: false, limitReached: true)), [
        'Bugünün ödül sınırı doldu, ama serin sürüyor.',
        'Serin 5 gün. 2 gün daha oyna, 50 kredi kazan.',
      ]);
    });

    testWidgets('sınır dolu, seri bugün tamamlanmış', (tester) async {
      expect(
        await win(
          tester,
          result(rewarded: false, limitReached: true, streak: 0),
        ),
        ['Bugünün ödül sınırı doldu.'],
      );
    });

    testWidgets('sınır dolu, seri bu bulmacayla tamamlandı', (tester) async {
      expect(
        await win(
          tester,
          result(
            rewarded: false,
            limitReached: true,
            streak: 0,
            completed: true,
            bonus: 50,
            days: 3,
          ),
          scale: 1.3,
        ),
        [
          'Bugünün ödül sınırı doldu.',
          '3 günlük seri tamam! 50 kredi daha kazandın.',
        ],
      );
    });

    testWidgets('bonus 0 iken seri cümlelerinde kredi geçmez', (tester) async {
      expect(await win(tester, result(), streakBonus: 0), [
        '2 kredi hesabına geçti.',
        'Serin 5 gün. 2 gün daha oyna, serini tamamla.',
      ]);
    });

    testWidgets('bonus 0 iken tamamlanan seri', (tester) async {
      expect(await win(tester, result(streak: 0, completed: true)), [
        '2 kredi hesabına geçti.',
        '7 günlük seri tamam!',
      ]);
    });

    testWidgets('ödül 0 iken yalnız seri yazar', (tester) async {
      expect(await win(tester, result(rewarded: false)), [
        'Serin 5 gün. 2 gün daha oyna, 50 kredi kazan.',
      ]);
    });
  });
}
