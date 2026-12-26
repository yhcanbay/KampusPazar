import 'package:flutter/painting.dart';

/// Tasarımın yazı biçimleri. Rengi, kullanan bileşen verir.
abstract final class AppText {
  static const family = 'AtkinsonHyperlegibleNext';

  static final display = _style(34, FontWeight.w700);
  static final title = _style(22, FontWeight.w700);
  static final item = _style(17, FontWeight.w700);
  static final section = _style(16, FontWeight.w700);
  static final body = _style(16, FontWeight.w400);
  static final button = _style(16, FontWeight.w700);
  static final buttonSecondary = _style(16, FontWeight.w400);
  static final credit = _style(15, FontWeight.w700);
  static final secondary = _style(15, FontWeight.w400);
  static final note = _style(14, FontWeight.w400);
  static final nav = _style(12, FontWeight.w400);

  /// Satır yüksekliği ve harf aralığı açıkça verilir; verilmezse Material'ın
  /// kendi değerleri karışır. 1.3, yazı tipinin doğal satır yüksekliğidir.
  static TextStyle _style(double size, FontWeight weight) => TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    height: 1.3,
    letterSpacing: 0,
    leadingDistribution: TextLeadingDistribution.even,
  );
}
