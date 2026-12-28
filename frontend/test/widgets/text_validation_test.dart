import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/widgets/text_validation.dart';

void main() {
  const decomposed = 'I\u0307';
  const family = '👨\u200D👩\u200D👧\u200D👦';

  TextEditingValue at(String text, {int? cursor, TextRange? composing}) =>
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: cursor ?? text.length),
        composing: composing ?? TextRange.empty,
      );

  test('yalnız baştaki ve sondaki boşluk silinir', () {
    expect(trimAsciiSpace('  İ '), 'İ');
    expect(trimAsciiSpace('   '), '');
    expect(trimAsciiSpace('a  b'), 'a  b');
    expect(trimAsciiSpace('\n\u00A0a\t'), '\n\u00A0a\t');
    expect(trimAsciiSpace(decomposed), decomposed);
  });

  test('kod noktaları sayılır', () {
    expect(codePointLength('  İ '), 1);
    expect(codePointLength(decomposed), 2);
    expect(codePointLength(family), 7);
    expect(codePointLength('   '), 0);
    expect(codePointLength(' Abc1234 ', trim: false), 9);
  });

  group('sınır', () {
    test('aşan yapıştırma reddedilir, metin ve seçim korunur', () {
      final before = at('a' * 79, cursor: 40);
      final result = CodePointLimitFormatter(80)
          .formatEditUpdate(before, at('a' * 79 + decomposed));
      expect(result, before);
    });

    test('tam sınırdaki metin ve sayılmayan kenar boşluğu kabul edilir', () {
      final formatter = CodePointLimitFormatter(80);
      final full = at('a' * 80);
      expect(formatter.formatEditUpdate(at('a' * 79), full), full);
      final padded = at('${'a' * 80} ');
      expect(formatter.formatEditUpdate(full, padded), padded);
    });

    test('birleştirme sürerken beklenir, bitince son geçerli değer döner', () {
      final formatter = CodePointLimitFormatter(3);
      final valid = at('abc', composing: const TextRange(start: 0, end: 3));
      final over = at('abcd', composing: const TextRange(start: 0, end: 4));
      final more = at('abcde', composing: const TextRange(start: 0, end: 5));
      expect(formatter.formatEditUpdate(valid, over), over);
      expect(formatter.formatEditUpdate(over, more), more);
      expect(formatter.formatEditUpdate(more, at('abcde')), at('abc'));
    });

    test('şifrede boşluklar da sayılır', () {
      final formatter = CodePointLimitFormatter(3, trim: false);
      expect(formatter.formatEditUpdate(at('abc'), at('abc ')), at('abc'));
    });
  });

  test('e-posta kırpılır ve küçük harfe çevrilir', () {
    expect(normalizeEmail('  Elif@OGR.edu.tr '), 'elif@ogr.edu.tr');
  });

  test('şifre kuralı 8 kod noktası, bir harf ve bir rakam ister', () {
    for (final valid in ['abc12345', ' Abc1234 ', 'A1😀😀😀😀😀😀']) {
      expect(isValidPassword(valid), isTrue, reason: valid);
    }
    for (final invalid in ['', 'abc1234', 'abcdefgh', '12345678', 'şşşş1234']) {
      expect(isValidPassword(invalid), isFalse, reason: invalid);
    }
  });
}
