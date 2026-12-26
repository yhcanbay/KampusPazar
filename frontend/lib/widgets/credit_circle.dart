import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'format.dart';

/// CMP-CREDIT: kredi dairesi. Uzun sayıda yana uzar, yüksekliği değişmez.
class CreditCircle extends StatelessWidget {
  CreditCircle(int amount, {super.key})
    : text = '$amount',
      semanticsLabel = creditText(amount);

  /// İşaretli tutar, ör. "+2".
  const CreditCircle.text(this.text, {super.key})
    : semanticsLabel = '$text kredi';

  final String text;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSize.credit,
      constraints: const BoxConstraints(minWidth: AppSize.credit),
      padding: EdgeInsets.symmetric(
        horizontal: text.length > 3 ? AppSpace.sm : 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.primary, width: AppSize.creditLine),
        borderRadius: BorderRadius.circular(AppSize.credit / 2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          semanticsLabel: semanticsLabel,
          maxLines: 1,
          softWrap: false,
          style: AppText.credit.copyWith(color: AppColors.primary),
        ),
      ),
    );
  }
}
