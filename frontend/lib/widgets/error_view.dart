import 'package:flutter/material.dart';

import '../services/app_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'app_message.dart';
import 'secondary_button.dart';

/// UX-001: ekran yüklenirken oluşan hata, ekranın ortasında.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final AppException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.md,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error),
            Text(
              errorMessage(error),
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.error),
            ),
            SecondaryButton(label: 'Tekrar dene', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
