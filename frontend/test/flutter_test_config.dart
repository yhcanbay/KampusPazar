import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/theme/app_text.dart';

/// Bütün testlerde uygulamanın kendi yazı tipi kullanılır; metin ölçüleri
/// böylece telefondakiyle aynıdır.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader(AppText.family);
  for (final weight in ['Regular', 'Bold']) {
    loader.addFont(
      rootBundle.load('assets/fonts/AtkinsonHyperlegibleNext-$weight.ttf'),
    );
  }
  await loader.load();
  await testMain();
}
