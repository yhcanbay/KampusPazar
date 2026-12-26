import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'primary_button.dart';

/// CMP-BUTTON-SECONDARY: ikincil düğme. [onPressed] boşsa pasiftir.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return AppButtonFrame(
      label: label,
      onPressed: onPressed,
      loading: loading,
      background: AppColors.surface,
      foreground: AppColors.primary,
      pressed: AppColors.grid,
      textStyle: AppText.buttonSecondary,
    );
  }
}
