import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/theme/app_theme.dart';
import 'package:kampusmentor/theme/turkish_localizations.dart';
import 'package:kampusmentor/widgets/app_avatar.dart';
import 'package:kampusmentor/widgets/app_bottom_nav.dart';
import 'package:kampusmentor/widgets/app_input.dart';
import 'package:kampusmentor/widgets/app_message.dart';
import 'package:kampusmentor/widgets/app_segment.dart';
import 'package:kampusmentor/widgets/app_select.dart';
import 'package:kampusmentor/widgets/app_sheet.dart';
import 'package:kampusmentor/widgets/count_badge.dart';
import 'package:kampusmentor/widgets/credit_circle.dart';
import 'package:kampusmentor/widgets/empty_view.dart';
import 'package:kampusmentor/widgets/error_view.dart';
import 'package:kampusmentor/widgets/list_item.dart';
import 'package:kampusmentor/widgets/loading_view.dart';
import 'package:kampusmentor/widgets/margin_row.dart';
import 'package:kampusmentor/widgets/option_list.dart';
import 'package:kampusmentor/widgets/page_scaffold.dart';
import 'package:kampusmentor/widgets/paged_list.dart';
import 'package:kampusmentor/widgets/primary_button.dart';
import 'package:kampusmentor/widgets/reload_on_return.dart';
import 'package:kampusmentor/widgets/secondary_button.dart';
import 'package:kampusmentor/widgets/top_bar.dart';

import '../support/fake_photo_service.dart';

DateTime now() => DateTime(2026, 12, 20, 14, 30);

/// [home] ekranını 360 × 800 birimde, uygulamanın temasıyla açar.
Future<void> pumpPage(
  WidgetTester tester,
  Widget home, {
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: turkishLocalizationsDelegates,
      navigatorObservers: [screenObserver],
      home: home,
    ),
  );
}

Widget centered(Widget child) => Scaffold(body: Center(child: child));

/// Ekrandaki hiçbir metin kesilmemiş olmalı.
void expectNoClippedText(WidgetTester tester) {
  expect(tester.takeException(), isNull);
  for (final paragraph
      in tester.allRenderObjects.whereType<RenderParagraph>()) {
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: paragraph.text.toPlainText(),
    );
  }
}

void main() {
  group('kenar notlu satır', () {
    testWidgets('bugünün notu kırmızı, diğerleri gridir', (tester) async {
      await pumpPage(
        tester,
        PageScaffold.list(
          body: ListView(
            children: [
              MarginRow(date: now(), now: now, child: const Text('a')),
              MarginRow(
                date: DateTime(2026, 12, 19),
                now: now,
                child: const Text('b'),
              ),
              MarginRow(
                date: DateTime(2025, 12, 18),
                now: now,
                child: const Text('c'),
              ),
            ],
          ),
        ),
      );
      Color? colorOf(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;
      expect(colorOf('Bugün\n14.30'), AppColors.note);
      expect(colorOf('Dün'), AppColors.textSecondary);
      expect(colorOf('18 Ara 2025'), AppColors.textSecondary);
    });

    testWidgets('çizgi satır aralarında kesilmez, içeriğin altına iner', (
      tester,
    ) async {
      final key = GlobalKey();
      await pumpPage(
        tester,
        RepaintBoundary(
          key: key,
          child: PageScaffold.list(
            title: 'Başlık',
            body: ListView(
              padding: EdgeInsets.zero,
              children: const [
                MarginRow.empty(child: SizedBox(height: 50)),
                MarginRow.empty(child: SizedBox(height: 50)),
              ],
            ),
            bottom: [PrimaryButton(label: 'Kaydet', onPressed: () {})],
          ),
        ),
      );
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      late ByteData pixels;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        pixels = (await image.toByteData())!;
        image.dispose();
      });
      Color at(int x, int y) {
        final offset = (y * 360 + x) * 4;
        return Color.fromARGB(
          pixels.getUint8(offset + 3),
          pixels.getUint8(offset),
          pixels.getUint8(offset + 1),
          pixels.getUint8(offset + 2),
        );
      }

      // Alttaki düğme alanı 48 + 2 × 16 birimdir.
      const bottom = 800 - 80;
      for (var y = TopBar.height.toInt(); y < bottom; y++) {
        expect(at(70, y), AppColors.margin, reason: 'y=$y');
        expect(at(71, y), AppColors.margin, reason: 'y=$y');
      }
      expect(at(69, 100), isNot(AppColors.margin));
      expect(at(72, 100), isNot(AppColors.margin));
      expect(at(70, 10), isNot(AppColors.margin));
      expect(at(70, bottom + 5), isNot(AppColors.margin));
    });
  });

  group('kredi dairesi', () {
    for (final scale in [1.0, 1.3]) {
      testWidgets('ölçek $scale: uzun sayı sığar, yükseklik 38 kalır', (
        tester,
      ) async {
        await pumpPage(tester, centered(CreditCircle(1250)), scale: scale);
        final circle = tester.getRect(find.byType(CreditCircle));
        final text = tester.getRect(find.text('1250'));
        expect(circle.height, 38);
        expect(circle.width, greaterThan(38));
        expect(circle.left + 2, lessThan(text.left));
        expect(circle.right - 2, greaterThan(text.right));
        expect(circle.height - 4, greaterThanOrEqualTo(text.height));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('üç haneye kadar tam dairedir', (tester) async {
      for (final amount in [5, 30, 888]) {
        await pumpPage(tester, centered(CreditCircle(amount)));
        expect(tester.getSize(find.byType(CreditCircle)), const Size(38, 38));
      }
    });

    testWidgets('ekran okuyucu birimiyle okur', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(
        tester,
        centered(
          Column(children: [CreditCircle(30), const CreditCircle.text('+2')]),
        ),
      );
      expect(find.bySemanticsLabel('30 kredi'), findsOneWidget);
      expect(find.bySemanticsLabel('+2 kredi'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('düğme', () {
    testWidgets('yükleniyorken ikinci dokunuş yok sayılır', (tester) async {
      var calls = 0;
      var loading = false;
      await pumpPage(
        tester,
        centered(
          StatefulBuilder(
            builder: (context, setState) => PrimaryButton(
              label: 'Kaydet',
              loading: loading,
              onPressed: () => setState(() {
                calls++;
                loading = true;
              }),
            ),
          ),
        ),
      );
      final before = tester.getSize(find.byType(PrimaryButton));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(PrimaryButton)), before);

      await tester.tap(find.byType(PrimaryButton));
      await tester.pump();
      expect(calls, 1);
    });

    testWidgets('simge, adın solunda ve aynı renktedir', (tester) async {
      await pumpPage(
        tester,
        centered(
          PrimaryButton(icon: Icons.add, label: 'İlan ver', onPressed: () {}),
        ),
      );
      final icon = tester.getRect(find.byIcon(Icons.add));
      expect(icon.size, const Size(24, 24));
      expect(tester.getRect(find.text('İlan ver')).left, icon.right + 8);
      expect(
        tester.widget<Icon>(find.byIcon(Icons.add)).color,
        AppColors.onPrimary,
      );
      expect(tester.getSize(find.byType(PrimaryButton)).height, 48);
    });

    testWidgets('pasif düğme %40 opaktır, yükleniyorken değildir', (
      tester,
    ) async {
      double opacity() => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(SecondaryButton),
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      await pumpPage(
        tester,
        centered(const SecondaryButton(label: 'Vazgeç', onPressed: null)),
      );
      expect(opacity(), 0.4);
      await pumpPage(
        tester,
        centered(
          const SecondaryButton(
            label: 'Vazgeç',
            onPressed: null,
            loading: true,
          ),
        ),
      );
      expect(opacity(), 1);
      expect(
        tester.getSize(find.byType(SecondaryButton)).height,
        greaterThanOrEqualTo(48),
      );
    });
  });

  testWidgets('rozet 0\'da görünmez, 99\'dan sonra 99+ yazar', (tester) async {
    await pumpPage(tester, centered(const CountBadge(0)));
    expect(find.byType(Text), findsNothing);
    expect(tester.getSize(find.byType(CountBadge)), Size.zero);

    await pumpPage(tester, centered(const CountBadge(1)));
    expect(tester.getSize(find.byType(CountBadge)), const Size(18, 18));
    await pumpPage(tester, centered(const CountBadge(99)));
    expect(find.text('99'), findsOneWidget);
    await pumpPage(tester, centered(const CountBadge(100)));
    expect(find.text('99+'), findsOneWidget);
  });

  group('alt menü', () {
    for (final (width, scale) in [(360.0, 1.0), (360.0, 1.3), (412.0, 1.3)]) {
      testWidgets('$width birimde, ölçek $scale: adlar tek satırdır', (
        tester,
      ) async {
        await pumpPage(
          tester,
          Scaffold(
            bottomNavigationBar: AppBottomNav(
              index: 2,
              unreadMessages: 120,
              onSelected: (_) {},
            ),
          ),
          scale: scale,
        );
        tester.view.physicalSize = Size(width, 800);
        await tester.pump();

        final bar = tester.getRect(find.byType(AppBottomNav));
        expect(bar.height, 64);
        for (final (index, tab) in AppBottomNav.tabs.indexed) {
          final label = find.text(tab.label);
          final paragraph = tester.renderObject<RenderParagraph>(label);
          expect(
            paragraph.size.height,
            closeTo(paragraph.getMaxIntrinsicHeight(double.infinity), 0.01),
            reason: '${tab.label} tek satır olmalı',
          );
          final cell = Rect.fromLTWH(
            width / 5 * index,
            bar.top,
            width / 5,
            bar.height,
          );
          final text = tester.getRect(label);
          final icon = tester.getRect(find.byIcon(tab.icon));
          expect(text.left, greaterThanOrEqualTo(cell.left));
          expect(text.right, lessThanOrEqualTo(cell.right));
          expect(text.bottom, lessThanOrEqualTo(cell.bottom));
          expect(icon.top, greaterThanOrEqualTo(cell.top));
          expect(text.top - icon.bottom, closeTo(4, 0.01));
          expect(icon.center.dx, closeTo(cell.center.dx, 0.5));
          expect(text.center.dx, closeTo(cell.center.dx, 0.5));
        }
        expect(find.text('99+'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('üst çubuk', () {
    const long = 'Bitirme projesi için mobil uygulama geliştirme desteği';

    testWidgets('%100 ölçekte 56 birimdir ve başlık tek satırdır', (
      tester,
    ) async {
      await pumpPage(tester, const PageScaffold(title: long, body: SizedBox()));
      expect(tester.getSize(find.byType(TopBar)).height, 56);
      final title = tester.renderObject<RenderParagraph>(find.text(long));
      expect(title.didExceedMaxLines, isTrue);
      expect(tester.getTopLeft(find.text(long)).dx, 20);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('[P-11] dokunulan başlığın hedefi çubuk boyundadır', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      var taps = 0;
      await pumpPage(
        tester,
        PageScaffold.list(
          title: 'Selin Koç',
          onTitleTap: () => taps++,
          body: const SizedBox(),
        ),
      );
      expect(tester.getSize(find.byType(TopBar)).height, 56);
      final bar = tester.getRect(find.byType(TopBar));
      await tester.tapAt(Offset(60, bar.top + 4));
      await tester.tapAt(Offset(60, bar.bottom - 4));
      expect(taps, 2);
      expect(
        tester.getSemantics(find.text('Selin Koç')),
        isSemantics(label: 'Selin Koç', isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('%130 ölçekte başlık sarılır ve çubuk uzar', (tester) async {
      await pumpPage(
        tester,
        const PageScaffold(title: long, body: SizedBox()),
        scale: 1.3,
      );
      expect(tester.getSize(find.byType(TopBar)).height, greaterThan(56));
      expectNoClippedText(tester);
    });

    testWidgets('geri simgesi önceki ekrana döner', (tester) async {
      await pumpPage(
        tester,
        Builder(
          builder: (context) => centered(
            PrimaryButton(
              label: 'Aç',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const PageScaffold(title: 'İkinci', body: SizedBox()),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(IconButton)).dx, 4);
      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();
      expect(find.text('İkinci'), findsNothing);
    });
  });

  group('sayfa iskeleti', () {
    testWidgets('boşluklar 16, düğme arası 8; düğmeler kaymaz', (tester) async {
      await pumpPage(
        tester,
        PageScaffold(
          title: 'Başlık',
          body: const SizedBox(
            key: Key('icerik'),
            width: double.infinity,
            height: 1500,
          ),
          bottom: [
            PrimaryButton(label: 'Kaydet', onPressed: () {}),
            SecondaryButton(label: 'Vazgeç', onPressed: () {}),
          ],
        ),
      );
      final content = find.byKey(const Key('icerik'));
      final save = tester.getRect(find.byType(PrimaryButton));
      final cancel = tester.getRect(find.byType(SecondaryButton));
      expect(tester.getRect(content).left, 16);
      expect(tester.getRect(content).right, 360 - 16);
      expect(tester.getRect(content).top, 56 + 16);
      expect((save.left, save.right), (16.0, 344.0));
      expect(cancel.top - save.bottom, 8);
      expect(cancel.bottom, 800 - 16);

      await tester.drag(find.byType(Scrollable), const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(PrimaryButton)), save);
      expect(tester.getRect(find.byType(SecondaryButton)), cancel);
      // İçeriğin sonu ile düğme alanı arasında 16, düğmenin üstünde 16.
      expect(tester.getRect(content).bottom, save.top - 16 - 16);
    });

    testWidgets('klavye açılınca düğme klavyenin üstüne çıkar', (tester) async {
      double? contentInset;
      await pumpPage(
        tester,
        PageScaffold(
          title: 'Başlık',
          body: Builder(
            builder: (context) {
              contentInset = MediaQuery.viewInsetsOf(context).bottom;
              return const SizedBox(height: 1500);
            },
          ),
          bottom: [PrimaryButton(label: 'Kaydet', onPressed: () {})],
        ),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      // İçerik alanı küçüldü; klavye payı ikinci kez bildirilmez.
      expect(contentInset, 0);
      expect(tester.getRect(find.byType(PrimaryButton)).bottom, 800 - 300 - 16);
      expect(tester.takeException(), isNull);
    });

    testWidgets('güvenli alan çubuk ölçülerine eklenir', (tester) async {
      await pumpPage(
        tester,
        PageScaffold(
          title: 'Başlık',
          body: const SizedBox(height: 10),
          bottom: [PrimaryButton(label: 'Kaydet', onPressed: () {})],
        ),
      );
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 40);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 40);
      await tester.pump();
      expect(tester.getSize(find.byType(TopBar)).height, 56 + 24);
      expect(tester.getRect(find.byType(PrimaryButton)).bottom, 800 - 40 - 16);
    });
  });

  group('giriş alanı', () {
    late TextEditingController controller;
    setUp(() => controller = TextEditingController());
    tearDown(() => controller.dispose());

    testWidgets('sayaç kırpılmış kod noktasını sayar, fazlası yazılamaz', (
      tester,
    ) async {
      await pumpPage(
        tester,
        centered(
          AppInput(label: 'Başlık', controller: controller, maxLength: 5),
        ),
      );
      expect(find.text('0/5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' İğne ');
      await tester.pump();
      expect(find.text('4/5'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'abcdef');
      await tester.pump();
      expect(controller.text, ' İğne ');
      expect(tester.getSize(find.byType(TextField)).height, 48);
      // Yatay iç boşluk seçim alanıyla aynıdır.
      expect(
        tester.getTopLeft(find.byType(EditableText)).dx -
            tester.getTopLeft(find.byType(TextField)).dx,
        12,
      );
    });

    testWidgets('hata, simgesiyle yardım metninin yerine geçer', (
      tester,
    ) async {
      await pumpPage(
        tester,
        centered(
          AppInput(
            label: 'Kredi',
            controller: controller,
            helper: 'Yardım metni',
            error: 'Hata metni',
          ),
        ),
      );
      expect(find.text('Yardım metni'), findsNothing);
      expect(
        tester.widget<Text>(find.text('Hata metni')).style?.color,
        AppColors.error,
      );
      final icon = find.byIcon(Icons.error_outline);
      expect(tester.getSize(icon), const Size(18, 18));
      final decoration = tester
          .widget<TextField>(find.byType(TextField))
          .decoration!;
      expect(decoration.enabledBorder!.borderSide.width, 2);
      expect(decoration.focusedBorder!.borderSide.color, AppColors.error);
      expect(tester.getSize(find.byType(TextField)).height, 48);
    });

    testWidgets('göz simgesi şifreyi gösterir ve gizler', (tester) async {
      controller.text = ' Abc1234 ';
      await pumpPage(
        tester,
        centered(
          AppInput(label: 'Şifre', controller: controller, obscure: true),
        ),
      );
      bool hidden() =>
          tester.widget<EditableText>(find.byType(EditableText)).obscureText;
      expect(hidden(), isTrue);
      await tester.tap(find.byTooltip('Şifreyi göster'));
      await tester.pump();
      expect(hidden(), isFalse);
      await tester.tap(find.byTooltip('Şifreyi gizle'));
      await tester.pump();
      expect(hidden(), isTrue);
      expect(controller.text, ' Abc1234 ');
    });

    testWidgets('ekran okuyucu alanı adıyla okur', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpPage(
        tester,
        centered(AppInput(label: 'Ad soyad', controller: controller)),
      );
      expect(
        tester.getSemantics(find.byType(EditableText)),
        isSemantics(label: 'Ad soyad', isTextField: true),
      );
      expect(find.bySemanticsLabel('Ad soyad'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('seçim alanı', () {
    Future<List<int>> openSelect(
      WidgetTester tester,
      List<String> labels,
    ) async {
      final chosen = <int>[];
      int? value;
      await pumpPage(
        tester,
        centered(
          StatefulBuilder(
            builder: (context, setState) => AppSelect<int>(
              label: 'Bölüm',
              value: value,
              options: [
                for (final (index, label) in labels.indexed)
                  SelectOption(value: index, label: label, indent: index.isOdd),
              ],
              onChanged: (selected) => setState(() {
                value = selected;
                chosen.add(selected);
              }),
            ),
          ),
        ),
      );
      expect(find.text('Seç'), findsOneWidget);
      await tester.tap(find.text('Seç'));
      await tester.pumpAndSettle();
      return chosen;
    }

    final names = [
      'İktisat', 'Isı Mühendisliği', 'Hukuk', 'Tıp', 'Matematik', 'Fizik', //
      'Kimya', 'Biyoloji', 'Tarih', 'Felsefe', 'Sosyoloji',
    ];

    testWidgets('11 seçenekte arama alanı süzer', (tester) async {
      final chosen = await openSelect(tester, names);
      expect(find.widgetWithText(TextField, 'Ara'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'ikt');
      await tester.pump();
      expect(find.text('İktisat'), findsOneWidget);
      expect(find.text('Hukuk'), findsNothing);

      await tester.enterText(find.byType(TextField), 'ISI');
      await tester.pump();
      expect(find.text('Isı Mühendisliği'), findsOneWidget);
      expect(find.text('İktisat'), findsNothing);

      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.pump();
      expect(find.text('Sonuç yok.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'tıp');
      await tester.pump();
      await tester.tap(find.text('Tıp'));
      await tester.pumpAndSettle();
      expect(chosen, [3]);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Tıp'), findsOneWidget);
    });

    testWidgets('10 seçenekte arama alanı yoktur; seçili satır işaretlidir', (
      tester,
    ) async {
      final chosen = await openSelect(tester, names.sublist(0, 10));
      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.check), findsNothing);
      // Alt kategori içeriden başlar.
      expect(
        tester.getTopLeft(find.text('Isı Mühendisliği')).dx -
            tester.getTopLeft(find.text('İktisat')).dx,
        20,
      );
      await tester.tap(find.text('Hukuk'));
      await tester.pumpAndSettle();
      expect(chosen, [2]);

      await tester.tap(find.text('Hukuk'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('pasif alan açılmaz', (tester) async {
      await pumpPage(
        tester,
        centered(
          AppSelect<int>(
            label: 'Sınıf',
            enabled: false,
            value: null,
            options: const [SelectOption(value: 1, label: '1. sınıf')],
            onChanged: (_) {},
          ),
        ),
      );
      await tester.tap(find.text('Seç'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('1. sınıf'), findsNothing);
    });
  });

  testWidgets('yan yana düğmelerde bir seçenek seçilir', (tester) async {
    var value = 'online';
    await pumpPage(
      tester,
      centered(
        StatefulBuilder(
          builder: (context, setState) => AppSegment<String>(
            value: value,
            options: const [
              SelectOption(value: 'online', label: 'Uzaktan'),
              SelectOption(value: 'in_person', label: 'Yüz yüze'),
              SelectOption(value: 'both', label: 'İkisi de'),
            ],
            onChanged: (selected) => setState(() => value = selected),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Yüz yüze'));
    await tester.pump();
    expect(value, 'in_person');
    expect(
      tester.widget<Text>(find.text('Yüz yüze')).style?.color,
      AppColors.onPrimary,
    );
    expect(tester.getSize(find.byType(AppSegment<String>)).height, 48);
  });

  testWidgets('pasif yan yana düğmeler soluktur ve seçilmez', (tester) async {
    final semantics = tester.ensureSemantics();
    final selected = <String>[];
    await pumpPage(
      tester,
      centered(
        AppSegment<String>(
          label: 'Yapılış şekli',
          value: 'online',
          enabled: false,
          options: const [
            SelectOption(value: 'online', label: 'Uzaktan'),
            SelectOption(value: 'in_person', label: 'Yüz yüze'),
          ],
          onChanged: selected.add,
        ),
      ),
    );
    await tester.tap(find.text('Yüz yüze'), warnIfMissed: false);
    await tester.pump();
    expect(selected, isEmpty);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.4);
    expect(
      tester.getRect(find.text('Yapılış şekli')).bottom,
      lessThan(tester.getRect(find.text('Uzaktan')).top),
    );
    expect(find.bySemanticsLabel('Yapılış şekli'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('satırdaki ★ simge olarak çizilir, ekran okuyucu metni okur', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(
      tester,
      centered(
        const ListItem(
          title: 'Calculus',
          lines: ['Teklif · Yüz yüze', 'Selin Koç · ★ 4,8'],
        ),
      ),
    );
    final star = tester.widget<Icon>(find.byIcon(Icons.star));
    expect((star.size, star.color), (16, AppColors.textSecondary));
    expect(find.textContaining('★', findRichText: true), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Selin Koç · ★ 4,8')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('seçenek listesinde pasif satır seçilmez', (tester) async {
    int? value;
    await pumpPage(
      tester,
      centered(
        StatefulBuilder(
          builder: (context, setState) => OptionList<int>(
            title: 'Karar',
            value: value,
            options: const [
              ListOption(value: 1, label: 'İlanı kaldır'),
              ListOption(value: 2, label: 'Askıya al', enabled: false),
            ],
            onChanged: (selected) => setState(() => value = selected),
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.radio_button_checked), findsNothing);
    await tester.tap(find.text('Askıya al'), warnIfMissed: false);
    await tester.pump();
    expect(value, isNull);
    await tester.tap(find.text('İlanı kaldır'));
    await tester.pump();
    expect(value, 1);
    expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
  });

  group('avatar', () {
    test('baş harfler ad ve soyaddandır', () {
      expect(initialsOf('Selin Koç'), 'SK');
      expect(initialsOf('  irem  can ışık '), 'İI');
      expect(initialsOf('Deniz'), 'D');
      expect(initialsOf(''), '');
    });

    testWidgets('fotoğraf yüklenirken ve bozuksa baş harfler görünür', (
      tester,
    ) async {
      final photo = Completer<Uint8List?>();
      await pumpPage(
        tester,
        centered(AppAvatar(name: 'Selin Koç', photo: photo.future)),
      );
      expect(find.text('SK'), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
      await tester.runAsync(() async {
        photo.complete(Uint8List.fromList([1, 2, 3]));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(find.text('SK'), findsOneWidget);
    });

    testWidgets('fotoğraf kalkınca ya da değişince öncekisi görünmez', (
      tester,
    ) async {
      Future<void> pump(Future<Uint8List?>? photo) async {
        await pumpPage(
          tester,
          centered(AppAvatar(name: 'Selin Koç', photo: photo)),
        );
        await tester.pumpAndSettle();
      }

      for (final next in [null, Completer<Uint8List?>().future]) {
        await pump(Future.value(pngBytes));
        expect(find.byType(Image), findsOneWidget);
        await pump(next);
        expect(find.byType(Image), findsNothing);
        expect(find.text('SK'), findsOneWidget);
      }
    });
  });

  group('pencere ve mesaj', () {
    testWidgets('[SEC-101] askı hatası ayrıca mesaj göstermez', (tester) async {
      await pumpPage(tester, const Scaffold(body: SizedBox()));
      final context = tester.element(find.byType(SizedBox).last);
      showError(context, const AppException(AppErrorCode.accountSuspended));
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      showError(context, const AppException(AppErrorCode.unexpected));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
    });

    Future<List<Object?>> openFrom(
      WidgetTester tester,
      Future<Object?> Function(BuildContext context) action,
    ) async {
      final results = <Object?>[];
      await pumpPage(
        tester,
        Builder(
          builder: (context) => centered(
            PrimaryButton(
              label: 'Aç',
              onPressed: () async => results.add(await action(context)),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();
      return results;
    }

    Future<bool> ask(BuildContext context) => confirmAction(
      context,
      question: 'Kullanıcı askıya alınsın mı?',
      confirmLabel: 'Askıya al',
      detail: 'Oturumu kapanır.',
    );

    testWidgets('onay yalnız ana düğmede true döner', (tester) async {
      var results = await openFrom(tester, ask);
      await tester.tap(find.text('Askıya al'));
      await tester.pumpAndSettle();
      expect(results, [true]);

      results = await openFrom(tester, ask);
      await tester.tap(find.text('Geri dön'));
      await tester.pumpAndSettle();
      expect(results, [false]);

      results = await openFrom(tester, ask);
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(results, [false]);
    });

    testWidgets('pencere ölçüleri', (tester) async {
      await openFrom(tester, ask);
      final sheet = tester.getRect(find.byType(BottomSheet));
      final question = tester.getRect(
        find.text('Kullanıcı askıya alınsın mı?'),
      );
      final back = tester.getRect(find.byType(SecondaryButton));
      final confirm = tester.getRect(
        find.widgetWithText(PrimaryButton, 'Askıya al'),
      );
      expect((sheet.left, sheet.right, sheet.bottom), (0.0, 360.0, 800.0));
      expect(question.top, sheet.top + 3 + 18);
      expect((back.left, confirm.right), (20.0, 340.0));
      expect(confirm.left - back.right, 12);
      expect(back.width, confirm.width);
      expect(confirm.bottom, 800 - 20);
    });

    testWidgets('klavye açılınca pencere yukarı kayar', (tester) async {
      await openFrom(tester, ask);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.widgetWithText(PrimaryButton, 'Askıya al')).bottom,
        800 - 300 - 20,
      );
    });

    testWidgets('mesaj 4 saniye görünür, hatada simge vardır', (tester) async {
      await openFrom(tester, (context) async {
        showError(context, const AppException(AppErrorCode.network));
        return null;
      });
      const text = 'İnternet bağlantını kontrol edip tekrar dene.';
      expect(find.text(text), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 3500));
      expect(find.text(text), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(text), findsNothing);

      await openFrom(tester, (context) async {
        showMessage(context, 'Kaydedildi.');
        return null;
      });
      expect(find.text('Kaydedildi.'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    test('hata metinleri', () {
      String textOf(AppErrorCode code) => errorMessage(AppException(code));
      expect(
        textOf(AppErrorCode.stateChanged),
        'Bu arada durum değişti. Ekran yenilendi.',
      );
      expect(
        textOf(AppErrorCode.creditLimitExceeded),
        'Kredi tutarı desteklenen sınırı aşıyor.',
      );
      for (final code in [
        AppErrorCode.unexpected,
        AppErrorCode.forbidden,
        AppErrorCode.invalidInput,
      ]) {
        expect(textOf(code), 'Bir şeyler ters gitti. Tekrar dene.');
      }
    });
  });

  group('sayfalı liste', () {
    late List<int> offsets;
    late List<int> rows;
    late Set<int> failing;
    Completer<void>? gate;

    setUp(() {
      offsets = [];
      rows = List.generate(45, (index) => index);
      failing = {};
      gate = null;
    });

    Future<List<int>> load(int offset) async {
      offsets.add(offset);
      await gate?.future;
      if (failing.contains(offset)) {
        throw const AppException(AppErrorCode.network);
      }
      return rows.skip(offset).take(20).toList();
    }

    Future<PagedListState<int>> pumpList(WidgetTester tester) async {
      final key = GlobalKey<PagedListState<int>>();
      await pumpPage(
        tester,
        PageScaffold.list(
          title: 'Liste',
          body: PagedList<int>(
            key: key,
            load: load,
            idOf: (row) => row,
            header: const Text('Üst bölüm'),
            empty: const EmptyView(icon: Icons.search_off, text: 'Boş.'),
            itemBuilder: (context, row, index) => ListItem(
              title: 'Satır $row',
              lines: const ['Teklif · Yüz yüze', 'Selin Koç · ★ 4,8'],
              divider: index > 0,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return key.currentState!;
    }

    Finder list() => find.byType(CustomScrollView);

    testWidgets('sona yaklaşınca 20, 20 ve 5 kayıt yüklenir', (tester) async {
      await pumpList(tester);
      expect(offsets, [0]);
      await tester.drag(list(), const Offset(0, -900));
      await tester.pumpAndSettle();
      expect(offsets, [0, 20]);
      await tester.fling(list(), const Offset(0, -3000), 8000);
      await tester.pumpAndSettle();
      expect(offsets, [0, 20, 40]);
      await tester.fling(list(), const Offset(0, -3000), 8000);
      await tester.pumpAndSettle();
      expect(find.text('Satır 44'), findsOneWidget);
      expect(offsets, [0, 20, 40]);
    });

    testWidgets('ikinci sayfa hata verirse ilk satırlar kalır', (tester) async {
      failing = {20};
      await pumpList(tester);
      await tester.fling(list(), const Offset(0, -3000), 8000);
      await tester.pumpAndSettle();
      expect(offsets, [0, 20]);
      expect(find.text('Satır 19'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);

      failing = {};
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(offsets, [0, 20, 20]);
      expect(find.text('Tekrar dene'), findsNothing);
      expect(find.text('Satır 20'), findsOneWidget);
    });

    testWidgets('ilk sayfa hatası ekranda gösterilir, yeniden denenir', (
      tester,
    ) async {
      failing = {0};
      await pumpList(tester);
      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Üst bölüm'), findsOneWidget);
      failing = {};
      gate = Completer();
      await tester.tap(find.text('Tekrar dene'));
      await tester.pump();
      expect(find.byType(LoadingView), findsOneWidget);
      gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Satır 0'), findsOneWidget);
    });

    testWidgets('kayıt yoksa boş durum görünür', (tester) async {
      rows = [];
      await pumpList(tester);
      expect(find.text('Boş.'), findsOneWidget);
      expect(find.text('Üst bölüm'), findsOneWidget);
    });

    testWidgets('araya kayıt girerse aynı satır iki kez gösterilmez', (
      tester,
    ) async {
      await pumpList(tester);
      rows = [100, ...rows];
      await tester.fling(list(), const Offset(0, -3000), 8000);
      await tester.pumpAndSettle();
      await tester.fling(list(), const Offset(0, -9000), 9000);
      await tester.pumpAndSettle();
      expect(offsets, [0, 20, 40]);
      expect(find.text('Satır 44'), findsOneWidget);
      // İkinci sayfada yeniden gelen "Satır 19" elenir.
      final rowCount = tester
          .widget<SliverList>(find.byType(SliverList))
          .delegate
          .estimatedChildCount;
      expect(rowCount, 45);
    });

    testWidgets('yenileme eski satırları silmez, hatada mesaj gösterir', (
      tester,
    ) async {
      final state = await pumpList(tester);
      failing = {0};
      unawaited(state.reload());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Satır 0'), findsOneWidget);
      expect(
        find.text('İnternet bağlantını kontrol edip tekrar dene.'),
        findsOneWidget,
      );

      failing = {};
      rows = [7, 8];
      await tester.drag(list(), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(find.text('Satır 0'), findsNothing);
      expect(find.text('Satır 7'), findsOneWidget);
    });

    group('satır çıkarma', () {
      int rowCount(WidgetTester tester) => tester
          .widget<SliverList>(find.byType(SliverList))
          .delegate
          .estimatedChildCount!;

      testWidgets('sonraki sayfa bir satır geriden istenir', (tester) async {
        final state = await pumpList(tester);
        rows.remove(3);
        state.remove(3);
        await tester.pumpAndSettle();
        expect(find.text('Satır 3'), findsNothing);
        expect(offsets, [0]);

        for (var i = 0; i < 3; i++) {
          await tester.fling(list(), const Offset(0, -9000), 9000);
          await tester.pumpAndSettle();
        }
        expect(offsets, [0, 19, 39]);
        expect(rowCount(tester), 44);
      });

      testWidgets('sonraki sayfa yüklenirken çıkarılınca sayfa yeniden '
          'istenir', (tester) async {
        final state = await pumpList(tester);
        final old = gate = Completer();
        await tester.drag(list(), const Offset(0, -900));
        await tester.pump();
        expect(offsets, [0, 20]);

        gate = null;
        rows.remove(3);
        state.remove(3);
        await tester.pumpAndSettle();
        old.complete();
        await tester.pumpAndSettle();
        expect(offsets, [0, 20, 19]);
        expect(rowCount(tester), 39);
      });

      testWidgets('yenilenirken çıkarılan satır geri gelmez', (tester) async {
        rows = [1, 2, 3];
        final state = await pumpList(tester);
        final answers = [Completer<void>(), Completer<void>()];
        gate = answers[0];
        unawaited(state.reload());
        await tester.pump();
        gate = answers[1];
        final before = rows;
        rows = [1, 3];
        state.remove(2);
        await tester.pump();
        expect(offsets, [0, 0, 0]);

        // Eski istek, çıkarılan satırı da içeren yanıtla biter.
        rows = before;
        answers[0].complete();
        await tester.pump();
        expect(find.text('Satır 2'), findsNothing);
        rows = [1, 3];
        answers[1].complete();
        await tester.pumpAndSettle();
        expect(find.text('Satır 2'), findsNothing);
        expect(rowCount(tester), 2);
      });

      testWidgets('son satır çıkınca boş durum görünür', (tester) async {
        rows = [1];
        final state = await pumpList(tester);
        rows = [];
        state
          ..remove(9)
          ..remove(1);
        await tester.pumpAndSettle();
        expect(find.text('Boş.'), findsOneWidget);
      });
    });

    testWidgets('eski isteğin geç gelen yanıtı atılır', (tester) async {
      final answers = <Completer<List<int>>>[];
      final key = GlobalKey<PagedListState<int>>();
      await pumpPage(
        tester,
        PageScaffold.list(
          body: PagedList<int>(
            key: key,
            load: (_) => (answers..add(Completer())).last.future,
            idOf: (row) => row,
            empty: const SizedBox(),
            itemBuilder: (_, row, _) => ListItem(title: 'Satır $row'),
          ),
        ),
      );
      unawaited(key.currentState!.reload());
      answers[1].complete([2]);
      await tester.pump();
      answers[0].complete([1]);
      await tester.pump();
      expect(find.text('Satır 2'), findsOneWidget);
      expect(find.text('Satır 1'), findsNothing);
    });
  });

  group('geri dönünce yenileme', () {
    testWidgets('ekrandan dönünce yeniler, pencereden dönünce yenilemez', (
      tester,
    ) async {
      final log = <String>[];
      await pumpPage(tester, Scaffold(body: _Reloading('ekran', log)));
      await tester.pumpAndSettle();
      expect(log, isEmpty);

      final context = tester.element(find.text('ekran'));
      unawaited(showAppSheet<void>(context, (_) => const Text('pencere')));
      await tester.pumpAndSettle();
      Navigator.pop(context);
      await tester.pumpAndSettle();
      expect(log, isEmpty);

      unawaited(
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      Navigator.pop(tester.element(find.byType(Scaffold).last));
      await tester.pumpAndSettle();
      expect(log, ['ekran']);
    });

    testWidgets('sekme seçilince yalnız o sekme yenilenir', (tester) async {
      final log = <String>[];
      var index = 0;
      late StateSetter select;
      await pumpPage(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              select = setState;
              return IndexedStack(
                index: index,
                children: [_Reloading('bir', log), _Reloading('iki', log)],
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(log, isEmpty);
      select(() => index = 1);
      await tester.pumpAndSettle();
      expect(log, ['iki']);
      select(() => index = 0);
      await tester.pumpAndSettle();
      expect(log, ['iki', 'bir']);

      log.clear();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pumpAndSettle();
      navigator.pop();
      await tester.pumpAndSettle();
      expect(log, ['bir']);
    });
  });

  group('%130 yazı boyutu', () {
    final controller = TextEditingController();
    final longText = 'Bitirme projesi için mobil uygulama geliştirme desteği';
    const options = [
      SelectOption(value: 1, label: 'Bilgisayar Mühendisliği'),
      SelectOption(value: 2, label: 'Elektrik Elektronik Mühendisliği'),
    ];
    final pages = <String, Widget>{
      'liste': PageScaffold.list(
        title: 'Şikâyetler ve itirazlar',
        actions: [
          IconButton(
            onPressed: () {},
            tooltip: 'Bildirimler',
            icon: const CountBadge.over(
              120,
              child: Icon(Icons.notifications_outlined),
            ),
          ),
        ],
        body: ListView(
          children: [
            MarginRow(
              date: now(),
              now: now,
              child: ListItem(
                title: longText,
                divider: false,
                lines: const ['Teklif · Yüz yüze', 'Selin Koç · ★ 4,8'],
                trailing: CreditCircle(1250),
                onTap: () {},
              ),
            ),
            MarginRow(
              date: DateTime(2025, 12, 18),
              now: now,
              child: ListItem(title: longText, trailing: CreditCircle(888)),
            ),
            MarginRow.icon(
              icon: Icons.extension_outlined,
              color: AppColors.note,
              child: const ListItem(
                title: 'Günün bulmacası',
                trailing: CreditCircle.text('+2'),
              ),
            ),
            MarginRow.empty(
              child: EmptyView(
                icon: Icons.favorite_border,
                text: 'Henüz favori ilanın yok.',
                actionLabel: 'İlanlara göz at',
                onAction: () {},
              ),
            ),
          ],
        ),
      ),
      'form': PageScaffold(
        title: 'İlan oluştur',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            AppInput(
              label: 'Başlık',
              controller: controller,
              hint: 'Ör. Merkez kütüphane, 2. kat',
              helper: 'En az 8 karakter; en az bir harf ve bir rakam.',
              maxLength: 2000,
            ),
            AppInput(
              label: 'Şifre',
              controller: controller,
              obscure: true,
              error: 'E-postan @ogr.ornekuni.edu.tr ile bitmeli.',
            ),
            AppSelect<int>(
              label: 'Bölüm',
              options: options,
              value: 2,
              onChanged: (_) {},
              error: 'Bölümünü seç.',
            ),
            AppSegment<int>(
              value: 1,
              onChanged: (_) {},
              options: const [
                SelectOption(value: 1, label: 'Yardım istiyorum'),
                SelectOption(value: 2, label: 'Yardım ediyorum'),
              ],
            ),
          ],
        ),
        bottom: [
          PrimaryButton(label: 'İlanı kaldır ve bildir', onPressed: () {}),
          const SecondaryButton(label: 'Vazgeç', onPressed: null),
        ],
      ),
      'seçenekler': PageScaffold(
        body: Column(
          spacing: 16,
          children: [
            const AppAvatar(name: 'Mehmet Muslu'),
            const AppAvatar(name: 'Mehmet Muslu', size: AppAvatar.large),
            OptionList<int>(
              title: 'Karar',
              value: 1,
              onChanged: (_) {},
              options: const [
                ListOption(
                  value: 1,
                  label: 'İlanı kaldır ve kullanıcıyı askıya al',
                  description: 'Bekleyen ve süren işleri iptal edilir.',
                ),
                ListOption(value: 2, label: 'Şikâyeti reddet', enabled: false),
              ],
            ),
            AppSegment<int>(
              value: 3,
              onChanged: (_) {},
              options: const [
                SelectOption(value: 1, label: 'Uzaktan'),
                SelectOption(value: 2, label: 'Yüz yüze'),
                SelectOption(value: 3, label: 'İkisi de'),
              ],
            ),
          ],
        ),
      ),
      'hata': Scaffold(
        body: ErrorView(
          error: const AppException(AppErrorCode.network),
          onRetry: () {},
        ),
        bottomNavigationBar: AppBottomNav(
          index: 0,
          onSelected: (_) {},
          unreadMessages: 7,
        ),
      ),
      'yükleniyor': const Scaffold(body: LoadingView()),
    };

    for (final MapEntry(key: name, value: page) in pages.entries) {
      testWidgets('$name taşmadan çizilir, simge düğmelerinin adı vardır', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpPage(tester, page, scale: 1.3);
        expectNoClippedText(tester);

        for (final button in tester.widgetList<IconButton>(
          find.byType(IconButton),
        )) {
          expect(button.tooltip, isNotEmpty);
        }
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        semantics.dispose();
      });
    }

    testWidgets('onay penceresi, seçim penceresi ve mesaj', (tester) async {
      late BuildContext context;
      await pumpPage(
        tester,
        Builder(
          builder: (inner) {
            context = inner;
            return centered(
              AppSelect<int>(
                label: 'Bölüm',
                options: options,
                value: 1,
                onChanged: (_) {},
              ),
            );
          },
        ),
        scale: 1.3,
      );
      unawaited(
        confirmAction(
          context,
          question: 'İlan kaldırılsın ve kullanıcı askıya alınsın mı?',
          confirmLabel: 'Kullanıcıyı askıya al',
          detail: 'Bekleyen ve süren işleri iptal edilir.',
        ),
      );
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      expect(
        tester.getSize(find.byType(SecondaryButton)).height,
        tester.getSize(find.byType(PrimaryButton)).height,
      );
      Navigator.pop(context);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bilgisayar Mühendisliği'));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
      Navigator.pop(context);
      await tester.pumpAndSettle();

      showError(context, const AppException(AppErrorCode.network));
      await tester.pumpAndSettle();
      expectNoClippedText(tester);
    });
  });
}

class _Reloading extends StatefulWidget {
  const _Reloading(this.name, this.log);

  final String name;
  final List<String> log;

  @override
  State<_Reloading> createState() => _ReloadingState();
}

class _ReloadingState extends State<_Reloading> with ReloadOnReturn {
  @override
  Future<void> reload() async => widget.log.add(widget.name);

  @override
  Widget build(BuildContext context) => Text(widget.name);
}
