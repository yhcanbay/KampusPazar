import '../widgets/format.dart';
import '../widgets/text_validation.dart';

/// Adminin değiştirdiği ekonomi ayarları, ekrandaki sırasıyla. Sınırlar
/// veritabanındaki kısıtlarla aynıdır.
enum EconomySetting {
  signupBonus(
    key: 'signup_bonus',
    title: 'Hoş geldin bonusu',
    description: 'İlk girişte, bir kez',
    fieldLabel: 'Kredi',
    min: 0,
    max: 1000,
  ),
  gameReward(
    key: 'game_reward',
    title: 'Bulmaca ödülü',
    description: 'Kazanılan her bulmaca',
    fieldLabel: 'Kredi',
    min: 0,
    max: 20,
  ),
  dailyGameRewardLimit(
    key: 'daily_game_reward_limit',
    title: 'Günlük ödül sınırı',
    description: 'Günde ödül alınan en çok bulmaca',
    fieldLabel: 'Bulmaca',
    min: 0,
    max: 3,
  ),
  streakDays(
    key: 'streak_days',
    title: 'Seri uzunluğu',
    description: 'Bonus için gereken ardışık gün',
    fieldLabel: 'Gün',
    min: 2,
    max: 30,
  ),
  streakBonus(
    key: 'streak_bonus',
    title: 'Seri bonusu',
    description: 'Seri tamamlanınca',
    fieldLabel: 'Kredi',
    min: 0,
    max: 500,
  ),
  platformFeePercent(
    key: 'platform_fee_percent',
    title: 'Kesinti oranı',
    description: 'Tamamlanan işten yakılan',
    fieldLabel: 'Yüzde',
    min: 0,
    max: 50,
  ),
  autoCompleteHours(
    key: 'auto_complete_hours',
    title: 'Otomatik tamamlanma',
    description: 'Teslimden sonra yanıt gelmezse',
    fieldLabel: 'Saat',
    min: 1,
    max: 168,
  );

  const EconomySetting({
    required this.key,
    required this.title,
    required this.description,
    required this.fieldLabel,
    required this.min,
    required this.max,
  });

  /// Veritabanındaki ayar kodu.
  final String key;
  final String title;
  final String description;

  /// Ayar penceresindeki alanın adı.
  final String fieldLabel;
  final int min;
  final int max;

  /// Değerin birimiyle yazılışı.
  String valueText(int value) => switch (this) {
    signupBonus || gameReward || streakBonus => creditText(value),
    dailyGameRewardLimit => '$value',
    streakDays => '$value gün',
    platformFeePercent => '%$value',
    autoCompleteHours => '$value saat',
  };

  String helperText(int value) => '$_range. Şu an $value.';

  String get rangeError => '$_range yaz.';

  String get _range => '$min–$max arasında bir tam sayı';

  /// Yazılan metnin değeri; sınır içinde bir tam sayı değilse `null`.
  int? parse(String text) {
    final digits = trimAsciiSpace(text);
    if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
    final value = int.tryParse(digits);
    return value != null && value >= min && value <= max ? value : null;
  }
}
