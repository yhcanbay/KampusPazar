/// Kazanılan bulmacanın sonucu.
class GameResult {
  const GameResult({
    required this.rewarded,
    required this.rewardAmount,
    required this.limitReached,
    required this.streak,
    required this.streakCompleted,
    required this.streakBonus,
    required this.streakDays,
  });

  factory GameResult.fromJson(Map<String, dynamic> json) => GameResult(
    rewarded: json['rewarded'] as bool,
    rewardAmount: json['reward_amount'] as int,
    limitReached: json['limit_reached'] as bool,
    streak: json['streak'] as int,
    streakCompleted: json['streak_completed'] as bool,
    streakBonus: json['streak_bonus'] as int,
    streakDays: json['streak_days'] as int,
  );

  final bool rewarded;

  /// Ödül yazılmadıysa 0.
  final int rewardAmount;

  /// Günlük ödül sınırı bu bulmacadan önce dolmuştu.
  final bool limitReached;

  /// Kazandıktan sonraki seri; seri bugün tamamlandıysa 0.
  final int streak;

  /// Seriyi bu bulmaca tamamladı.
  final bool streakCompleted;

  /// Yazılan seri bonusu; yazılmadıysa 0.
  final int streakBonus;

  /// Kazanma anındaki seri uzunluğu ayarı.
  final int streakDays;
}
