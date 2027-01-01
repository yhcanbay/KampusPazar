import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// Bilgi satırı: solda etiketi, sağda değerleri. Her değer ayrı satırdadır.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.values, {super.key});

  static const double _labelWidth = 110;
  static const double _verticalPadding = 9;

  final String label;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            SizedBox(
              width: _labelWidth,
              child: Text(
                label,
                style: AppText.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final value in values)
                    Text(
                      value,
                      style: AppText.body.copyWith(color: AppColors.text),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
