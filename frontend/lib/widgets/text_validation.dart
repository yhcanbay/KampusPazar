import 'package:flutter/services.dart';

/// Yalnız baştaki ve sondaki U+0020 boşluklarını siler; metni başka biçimde
/// değiştirmez.
String trimAsciiSpace(String value) {
  const space = 0x20;
  var start = 0;
  var end = value.length;
  while (start < end && value.codeUnitAt(start) == space) {
    start++;
  }
  while (end > start && value.codeUnitAt(end - 1) == space) {
    end--;
  }
  return value.substring(start, end);
}

/// Metnin Unicode kod noktası sayısı. Kullanıcı metninde önce baştaki ve
/// sondaki boşluklar silinir; parolada [trim] `false` verilir.
int codePointLength(String value, {bool trim = true}) =>
    (trim ? trimAsciiSpace(value) : value).runes.length;

/// E-postanın sunucuya giden biçimi: kırpılmış ve küçük harfli.
String normalizeEmail(String value) => trimAsciiSpace(value).toLowerCase();

/// FR-001'in şifre kuralı. Harf ve rakam, Supabase Auth'taki gibi yalnız a–z,
/// A–Z ve 0–9'dur.
bool isValidPassword(String value) =>
    codePointLength(value, trim: false) >= 8 &&
    value.contains(RegExp('[a-zA-Z]')) &&
    value.contains(RegExp('[0-9]'));

/// Sınırı aşan değişikliği reddeder ve son geçerli değeri korur.
///
/// Klavye bir sözcüğü birleştirirken (IME) araya girmez; birleştirme bitince
/// aynı kuralı uygular.
class CodePointLimitFormatter extends TextInputFormatter {
  CodePointLimitFormatter(this.max, {this.trim = true});

  final int max;
  final bool trim;

  TextEditingValue? _lastValid;

  bool _fits(TextEditingValue value) =>
      codePointLength(value.text, trim: trim) <= max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (_fits(oldValue)) _lastValid = oldValue;
    if (_fits(newValue)) return newValue;
    if (newValue.isComposingRangeValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    return (_lastValid ?? oldValue).copyWith(composing: TextRange.empty);
  }
}
