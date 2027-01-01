import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/widgets/format.dart';

void main() {
  DateTime now() => DateTime(2026, 12, 20, 14, 30);

  group('marginDate', () {
    test('bugün iki satırdır', () {
      expect(marginDate(now(), now: now), 'Bugün\n14.30');
      expect(
        marginDate(DateTime(2026, 12, 20, 9, 5), now: now),
        'Bugün\n09.05',
      );
    });

    test('dün, bu yıl ve önceki yıl', () {
      expect(marginDate(DateTime(2026, 12, 19, 23, 59), now: now), 'Dün');
      expect(marginDate(DateTime(2026, 12, 18, 14, 30), now: now), '18 Ara');
      expect(
        marginDate(DateTime(2025, 12, 18, 14, 30), now: now),
        '18 Ara 2025',
      );
    });

    test('yılın ilk gününde önceki gün "Dün", ondan öncesi yıllıdır', () {
      DateTime newYear() => DateTime(2027, 1, 1, 0, 10);
      expect(marginDate(DateTime(2026, 12, 31, 23, 50), now: newYear), 'Dün');
      expect(marginDate(DateTime(2026, 12, 30), now: newYear), '30 Ara 2026');
    });

    test('UTC zamanı telefonun saatine çevrilir', () {
      final local = DateTime(2026, 12, 20, 14, 30);
      expect(marginDate(local.toUtc(), now: now), 'Bugün\n14.30');
    });
  });

  test('inlineDate tek satırdır, dayText saat yazmaz', () {
    expect(inlineDate(now(), now: now), 'Bugün 14.30');
    expect(dayText(now(), now: now), 'Bugün');
    for (final text in [inlineDate, dayText]) {
      expect(text(DateTime(2026, 12, 19), now: now), 'Dün');
      expect(text(DateTime(2026, 12, 18), now: now), '18 Ara');
      expect(text(DateTime(2025, 12, 18), now: now), '18 Ara 2025');
    }
  });

  test('timeText yalnız saati, telefonun saatiyle yazar', () {
    final local = DateTime(2026, 12, 20, 9, 5);
    expect(timeText(local), '09.05');
    expect(timeText(local.toUtc()), '09.05');
  });

  test('dateTimeText günü, ayı ve saati yazar', () {
    expect(dateTimeText(DateTime(2026, 12, 22, 16, 20)), '22 Ara 16.20');
    expect(
      [for (var m = 1; m <= 12; m++) dateTimeText(DateTime(2026, m, 1))],
      [
        for (final month in [
          'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', //
          'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
        ])
          '1 $month 00.00',
      ],
    );
  });

  test('puan virgüllü ve tek ondalıklı, kredi ayırıcısızdır', () {
    expect(ratingText(4.8), '4,8');
    expect(ratingText(5), '5,0');
    expect(creditText(30), '30 kredi');
    expect(creditText(1250), '1250 kredi');
  });

  test('adın tamlayan eki son ünlüsüne uyar', () {
    for (final (name, expected) in [
      ('Selin Koç', "Selin Koç'un"),
      ('Elif Aydın', "Elif Aydın'ın"),
      ('Ayşe Kaya', "Ayşe Kaya'nın"),
      ('Onur Tekin', "Onur Tekin'in"),
      ('Can Öztürk', "Can Öztürk'ün"),
      ('Ali Sergici', "Ali Sergici'nin"),
      ('Ece Sönmezoğlu', "Ece Sönmezoğlu'nun"),
      ('Can Ünlü', "Can Ünlü'nün"),
      // Türkçede "I" harfinin küçüğü "ı"dır.
      ('CAN KIR', "CAN KIR'ın"),
      ('Ebru Âlâ', "Ebru Âlâ'nın"),
      ('KRT', "KRT'in"),
    ]) {
      expect(possessive(name), expected);
    }
  });

  test('Türkiye günü UTC 21.00\'de değişir', () {
    final before = DateTime.parse('2026-12-20T20:59:59Z');
    final after = DateTime.parse('2026-12-20T21:00:00Z');
    expect(turkeyToday(now: () => before), '2026-12-20');
    expect(turkeyToday(now: () => after), '2026-12-21');
    final time = turkeyNow(now: () => DateTime.parse('2026-12-20T11:30:00Z'));
    expect((time.day, time.hour, time.minute), (20, 14, 30));
  });

  test('hafta, Türkiye saatiyle pazartesi 00.00\'da başlar', () {
    for (final (now, start) in [
      // Pazar gecesi, pazartesi başı ve hafta ortası.
      ('2026-12-20T20:59:59Z', '2026-12-13T21:00:00Z'),
      ('2026-12-20T21:00:00Z', '2026-12-20T21:00:00Z'),
      ('2026-12-23T11:30:00Z', '2026-12-20T21:00:00Z'),
      // Hafta yılbaşını aşar.
      ('2027-01-01T09:00:00Z', '2026-12-27T21:00:00Z'),
    ]) {
      expect(
        turkeyWeekStart(now: () => DateTime.parse(now)),
        DateTime.parse(start),
        reason: now,
      );
    }
  });

  test('todayText yılı yazmaz', () {
    expect(todayText(now: () => DateTime(2026, 12, 20, 14, 30)), '20 Ara');
    expect(todayText(now: () => DateTime(2027, 1, 3)), '3 Oca');
  });

  test('Türkçe sıralama harfleri alfabedeki yerine koyar', () {
    final names = ['Zemin', 'Şiir', 'Örnek', 'İşletme', 'Iğdır', 'Çevre'];
    names.addAll(['Cebir', 'Gıda', 'Ğ', 'Hukuk', 'Orman', 'Üretim', 'Uzay']);
    names.addAll(['Sanat', 'Tarih']);
    names.sort(compareTurkish);
    expect(names, [
      'Cebir', 'Çevre', 'Gıda', 'Ğ', 'Hukuk', 'Iğdır', 'İşletme', 'Orman', //
      'Örnek', 'Sanat', 'Şiir', 'Tarih', 'Uzay', 'Üretim', 'Zemin',
    ]);
  });

  test('Türkçe sıralama büyük harfe bakmaz; kısa metin öndedir', () {
    expect(compareTurkish('IŞIK', 'ışık'), 0);
    expect(compareTurkish('Fizik', 'Fizik Mühendisliği'), isNegative);
    expect(compareTurkish('Fizik Müh.', 'Fizikçi'), isNegative);
  });
}
