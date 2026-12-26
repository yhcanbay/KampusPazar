// Uygulama simgesinin PNG dosyalarını uygulamanın yazı tipiyle çizer.
//
// Çalıştırma (frontend klasöründe): flutter test tool/render_launcher_icon.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/theme/app_text.dart';
import 'package:kampusmentor/widgets/paper_background.dart';

const _resources = 'android/app/src/main/res';

const _densities = {
  'mdpi': 1.0,
  'hdpi': 1.5,
  'xhdpi': 2.0,
  'xxhdpi': 3.0,
  'xxxhdpi': 4.0,
};

/// Android 7 simgesinin kenarı.
const _legacySize = 48.0;

/// Uyarlanabilir simgenin katman kenarı. Telefon bunun ortadaki 72 birimini
/// gösterir; "K" her maskede görünsün diye ortadaki 66 birime sığar.
const _layerSize = 108.0;
const _visibleSize = 72.0;
const _safeSize = 66.0;

/// Harf ve kare boyu, görünen alana oranla iki simgede de aynıdır.
const _letterRatio = 60 / 72;
const _cellRatio = 12 / 72;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uygulama simgesi dosyaları üretilir', () async {
    final font = File('assets/fonts/AtkinsonHyperlegibleNext-Bold.ttf')
        .readAsBytes();
    await (FontLoader(
      AppText.family,
    )..addFont(font.then(ByteData.sublistView))).load();

    for (final MapEntry(key: density, value: scale) in _densities.entries) {
      final folder = '$_resources/mipmap-$density';
      await _write('$folder/ic_launcher.png', _legacySize, scale, (canvas) {
        _drawPaper(canvas, _legacySize, _legacySize);
        _drawLetter(canvas, _legacySize, _legacySize);
      });
      await _write('$folder/ic_launcher_background.png', _layerSize, scale, (
        canvas,
      ) {
        _drawPaper(canvas, _layerSize, _visibleSize);
      });
      await _write('$folder/ic_launcher_foreground.png', _layerSize, scale, (
        canvas,
      ) {
        final letter = _drawLetter(canvas, _layerSize, _visibleSize);
        expect(letter.longestSide, lessThan(_safeSize));
      });
    }
  });
}

void _drawPaper(Canvas canvas, double size, double visible) {
  PaperPainter(cell: visible * _cellRatio).paint(canvas, Size.square(size));
}

/// "K" harfini [size] kenarlı alanın ortasına çizer ve ölçüsünü döner.
Size _drawLetter(Canvas canvas, double size, double visible) {
  final painter = TextPainter(
    text: TextSpan(
      text: 'K',
      style: AppText.display.copyWith(
        color: AppColors.primary,
        fontSize: visible * _letterRatio,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final baseline = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  // Büyük harf, satır kutusunda değil taban çizgisine göre ortalanır.
  final capHeight = visible * _letterRatio * _capHeight;
  painter.paint(
    canvas,
    Offset((size - painter.width) / 2, (size + capHeight) / 2 - baseline),
  );
  return Size(painter.width, capHeight);
}

/// Yazı tipinin büyük harf yüksekliği, yazı boyutuna oranla (OS/2 tablosu).
const _capHeight = 0.668;

Future<void> _write(
  String path,
  double size,
  double scale,
  void Function(Canvas canvas) draw,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  draw(canvas);
  final pixels = (size * scale).round();
  final image = await recorder.endRecording().toImage(pixels, pixels);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  await File(path).create(recursive: true);
  await File(path).writeAsBytes(Uint8List.sublistView(bytes!));
}
