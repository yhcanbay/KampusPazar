import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/theme/turkish_localizations.dart';

void main() {
  Future<void> pumpPage(WidgetTester tester, Widget home) {
    return tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: turkishLocalizationsDelegates,
        home: home,
      ),
    );
  }

  testWidgets('uygulama yerelleştirme hatası vermeden Türkçe açılır', (
    tester,
  ) async {
    late Locale locale;
    await pumpPage(
      tester,
      Builder(
        builder: (context) {
          locale = Localizations.localeOf(context);
          return const SizedBox();
        },
      ),
    );

    expect(locale, const Locale('tr', 'TR'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('geri düğmesinin ekran okuyucu adı Geri olur', (tester) async {
    await pumpPage(tester, const Scaffold(body: BackButton()));

    expect(find.byTooltip('Geri'), findsOneWidget);
  });

  testWidgets('metin menüsünün düğmeleri Türkçedir', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.hasStrings' => {'value': true},
        'Clipboard.getData' => {'text': 'kopya'},
        _ => null,
      },
    );
    final controller = TextEditingController(text: 'Calculus yardımı');
    addTearDown(controller.dispose);
    await pumpPage(
      tester,
      Scaffold(
        body: Center(child: TextField(controller: controller)),
      ),
    );

    await tester.longPressAt(
      tester.getTopLeft(find.byType(EditableText)) + const Offset(10, 10),
    );
    await tester.pumpAndSettle();

    final labels = <String>{};
    void collect() => labels.addAll(
      tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(TextSelectionToolbar),
              matching: find.byType(Text),
            ),
          )
          .map((text) => text.data!),
    );
    // Sığmayan düğmeler menünün ikinci sayfasındadır.
    collect();
    await tester.tap(find.byTooltip('Diğer'));
    await tester.pumpAndSettle();
    collect();
    expect(labels, {'Kes', 'Kopyala', 'Paylaş', 'Yapıştır', 'Tümünü seç'});
  });

  testWidgets('alttan açılan pencerenin ekran okuyucu metinleri Türkçedir', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpPage(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              builder: (_) =>
                  const SizedBox(height: 200, child: Text('içerik')),
            ),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Arka plan')),
      isSemantics(label: 'Arka plan', onTapHint: 'Pencereyi kapat'),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Pencere')),
      isSemantics(label: 'Pencere', namesRoute: true, scopesRoute: true),
    );
    semantics.dispose();
  });
}
