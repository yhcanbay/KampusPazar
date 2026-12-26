import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'secondary_button.dart';

/// UX-001: boş durum. Eylem yoksa düğme de yoktur.
class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.text,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.md,
        children: [
          Icon(icon, size: AppSize.emptyIcon, color: AppColors.textSecondary),
          Text(text, style: AppText.body.copyWith(color: AppColors.text)),
          if (actionLabel != null)
            SecondaryButton(label: actionLabel!, onPressed: onAction),
        ],
      ),
    );
  }
}
