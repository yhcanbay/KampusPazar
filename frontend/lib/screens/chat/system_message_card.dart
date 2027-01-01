import 'package:flutter/material.dart';

import '../../models/message.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/format.dart';

/// Rezervasyon olayının sohbetteki kartı: ilanın başlığı, olay ve saati.
class SystemMessageCard extends StatelessWidget {
  const SystemMessageCard({super.key, required this.message, this.onTap});

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpace.md,
    vertical: 9,
  );

  final Message message;

  /// Verilmezse kart dokunulmazdır ve oku yoktur.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: onTap != null,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.divider, width: AppSize.line),
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
        ),
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sm)),
          onTap: onTap,
          child: Padding(
            padding: _padding,
            child: Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (message.listingTitle != null)
                        Text(
                          message.listingTitle!,
                          style: AppText.secondary.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Text(
                        message.body!,
                        style: AppText.secondary.copyWith(
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  timeText(message.createdAt),
                  style: AppText.nav.copyWith(color: AppColors.textSecondary),
                ),
                if (onTap != null)
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
