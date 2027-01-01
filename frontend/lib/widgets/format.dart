/// Şu anı veren saat. Testlerde yerine sabit bir an verilir.
typedef Clock = DateTime Function();

const _months = [
  'Oca',
  'Şub',
  'Mar',
  'Nis',
  'May',
  'Haz',
  'Tem',
  'Ağu',
  'Eyl',
  'Eki',
  'Kas',
  'Ara',
];

String _two(int value) => value.toString().padLeft(2, '0');

String _time(DateTime local) => '${_two(local.hour)}.${_two(local.minute)}';

/// "14.30"
String timeText(DateTime date) => _time(date.toLocal());

/// Tarihin telefon saatine göre kaç gün önce olduğu; bugün 0, dün 1.
int _daysAgo(DateTime local, DateTime now) {
  // Gün farkı UTC'de alınır; yaz saati geçişinde bir gün 24 saat olmayabilir.
  final today = DateTime.utc(now.year, now.month, now.day);
  return today
      .difference(DateTime.utc(local.year, local.month, local.day))
      .inDays;
}

String _date(DateTime date, Clock now, {required String todaySuffix}) {
  final local = date.toLocal();
  final current = now().toLocal();
  final days = _daysAgo(local, current);
  if (days == 0) return 'Bugün$todaySuffix';
  if (days == 1) return 'Dün';
  return local.year == current.year
      ? _dayAndMonth(local)
      : '${_dayAndMonth(local)} ${local.year}';
}

String _dayAndMonth(DateTime local) =>
    '${local.day} ${_months[local.month - 1]}';

/// Bugünün tarihi: "20 Ara".
String todayText({Clock now = DateTime.now}) => _dayAndMonth(now().toLocal());

/// Tarih, telefonun saatine göre bugün mü?
bool isToday(DateTime date, {Clock now = DateTime.now}) =>
    _daysAgo(date.toLocal(), now().toLocal()) == 0;

/// Kenar notu: "Bugün" ve ikinci satırda saat · "Dün" · "18 Ara" ·
/// "18 Ara 2025".
String marginDate(DateTime date, {Clock now = DateTime.now}) =>
    _date(date, now, todaySuffix: '\n${_time(date.toLocal())}');

/// Kenar notuyla aynı kural, tek satırda: "Bugün 14.30".
String inlineDate(DateTime date, {Clock now = DateTime.now}) =>
    _date(date, now, todaySuffix: ' ${_time(date.toLocal())}');

/// Kenar notuyla aynı kural, saatsiz: "Bugün".
String dayText(DateTime date, {Clock now = DateTime.now}) =>
    _date(date, now, todaySuffix: '');

/// "22 Ara 16.20"
String dateTimeText(DateTime date) {
  final local = date.toLocal();
  return '${_dayAndMonth(local)} ${_time(local)}';
}

/// "4,8"; tam sayıda "5,0".
String ratingText(double rating) =>
    rating.toStringAsFixed(1).replaceAll('.', ',');

/// "30 kredi"; basamak ayırıcı yoktur.
String creditText(int amount) => '$amount kredi';

/// Serinin hedefi: "2 gün daha oyna, 50 kredi kazan.", seri yoksa "7 gün üst
/// üste oyna, 50 kredi kazan.". Bonus 0 ise kredi yerine "serini tamamla" yazar.
String streakGoalText(int streak, {required int days, required int bonus}) {
  final goal = bonus > 0 ? '${creditText(bonus)} kazan' : 'serini tamamla';
  if (streak == 0) return '$days gün üst üste oyna, $goal.';
  // Seri uzunluğu ayarı, süren serinin altına düşürülmüş olabilir.
  final left = days > streak ? days - streak : 1;
  return '$left gün daha oyna, $goal.';
}

/// Adın tamlayan eki, son ünlüsüne göre: "Selin Koç'un", "Ayşe Kaya'nın".
String possessive(String name) {
  const vowels = 'aıeiouöü';
  final letters = lowerTurkish(name)
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u');
  final last = letters.lastIndexOf(RegExp('[$vowels]'));
  final suffix = switch (last < 0 ? '' : letters[last]) {
    'a' || 'ı' => 'ın',
    'o' || 'u' => 'un',
    'ö' || 'ü' => 'ün',
    _ => 'in',
  };
  final endsWithVowel = last >= 0 && last == letters.length - 1;
  return "$name'${endsWithVowel ? 'n' : ''}$suffix";
}

/// Askıya alma onayının açıklaması.
String suspensionText(String name) =>
    '${possessive(name)} erişimi kesilir. Bekleyen ve süren işleri iptal '
    'edilir, emanetteki krediler alıcılara döner.';

/// Okunmamış mesaj rozetinin ekran okuyucudaki adı.
String unreadMessagesText(int count) => '$count okunmamış mesaj';

/// Türkiye saatiyle (UTC+3) şu an. Yıl, ay, gün ve saat alanları Türkiye'ye
/// göredir.
DateTime turkeyNow({Clock now = DateTime.now}) =>
    now().toUtc().add(_turkeyOffset);

const _turkeyOffset = Duration(hours: 3);

/// Türkiye'de bugünün tarihi; veritabanındaki `date` gibi `YYYY-AA-GG`.
String turkeyToday({Clock now = DateTime.now}) {
  final today = turkeyNow(now: now);
  return '${today.year}-${_two(today.month)}-${_two(today.day)}';
}

/// Türkiye'de bu haftanın başladığı an: pazartesi 00.00.
DateTime turkeyWeekStart({Clock now = DateTime.now}) {
  final today = turkeyNow(now: now);
  return DateTime.utc(
    today.year,
    today.month,
    today.day - (today.weekday - DateTime.monday),
  ).subtract(_turkeyOffset);
}

/// Türkçede "I" harfinin küçüğü "ı", "İ" harfininki "i"dir.
String lowerTurkish(String value) =>
    value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

const _alphabet = 'abcçdefgğhıijklmnoöpqrsştuüvwxyz';

/// Harfin Türk alfabesindeki yeri. Harf olmayan karakterler harflerden önce,
/// başka alfabelerin harfleri sonra gelir.
int _letterOrder(int rune) {
  final index = _alphabet.indexOf(String.fromCharCode(rune));
  return index < 0 ? rune : 0x80 + index;
}

/// İki metni Türk alfabesine göre, büyük ve küçük harf ayırmadan karşılaştırır.
int compareTurkish(String a, String b) {
  final first = lowerTurkish(a).runes.map(_letterOrder).iterator;
  final second = lowerTurkish(b).runes.map(_letterOrder).iterator;
  while (true) {
    final firstHasNext = first.moveNext();
    final secondHasNext = second.moveNext();
    if (!firstHasNext || !secondHasNext) {
      return (firstHasNext ? 1 : 0) - (secondHasNext ? 1 : 0);
    }
    final order = first.current.compareTo(second.current);
    if (order != 0) return order;
  }
}
