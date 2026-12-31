import 'package:flutter/material.dart';

import '../../models/game_result.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/format.dart';
import '../../widgets/primary_button.dart';

/// Kazanma penceresi; bütün oyunlarda aynıdır.
class WinSheet extends StatelessWidget {
  const WinSheet({super.key, required this.result, required this.streakBonus});

  final GameResult result;

  /// Seri bonusu ayarı.
  final int streakBonus;

  @override
  Widget build(BuildContext context) => _PuzzleSheet(
    title: 'Çözdün!',
    credit: result.rewarded ? result.rewardAmount : null,
    lines: [?_reward, ?_streak],
    buttonLabel: 'Diğer bulmacalar',
  );

  String? get _reward {
    if (result.rewarded) {
      return '${creditText(result.rewardAmount)} hesabına geçti.';
    }
    if (!result.limitReached) return null;
    return result.streakCompleted || result.streak == 0
        ? 'Bugünün ödül sınırı doldu.'
        : 'Bugünün ödül sınırı doldu, ama serin sürüyor.';
  }

  String? get _streak {
    final streak = result.streak;
    final days = result.streakDays;
    if (result.streakCompleted) {
      final completed = '$days günlük seri tamam!';
      final bonus = result.streakBonus;
      return bonus > 0
          ? '$completed ${creditText(bonus)} daha kazandın.'
          : completed;
    }
    // Seri bugün başka bir bulmacayla tamamlandı.
    if (streak == 0) return null;
    return 'Serin $streak gün. '
        '${streakGoalText(streak, days: days, bonus: streakBonus)}';
  }
}

/// Bulmaca açıkken gün değiştiyse kazanma penceresinin yerine açılır.
class ExpiredSheet extends StatelessWidget {
  const ExpiredSheet({super.key});

  @override
  Widget build(BuildContext context) => const _PuzzleSheet(
    title: 'Yeni gün başladı. Bu bulmacanın süresi doldu.',
    buttonLabel: 'Yeni bulmacalar',
  );
}

class _PuzzleSheet extends StatelessWidget {
  const _PuzzleSheet({
    required this.title,
    this.credit,
    this.lines = const [],
    required this.buttonLabel,
  });

  static const double _creditGap = 14;

  final String title;

  /// Hesaba geçen ödül.
  final int? credit;
  final List<String> lines;

  /// Düğme pencereyi kapatır; Oyunlar ekranına bulmacanın ekranı döner.
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        if (lines.isNotEmpty)
          Row(
            spacing: _creditGap,
            children: [
              // Tutarı yanındaki cümle de söyler.
              if (credit != null)
                ExcludeSemantics(child: CreditCircle.text('+$credit')),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final line in lines)
                      Text(
                        line,
                        style: AppText.body.copyWith(color: AppColors.text),
                      ),
                  ],
                ),
              ),
            ],
          ),
        PrimaryButton(
          label: buttonLabel,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
