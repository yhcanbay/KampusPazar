import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// Açık kalan pencerede başarılı işlemin sonucu; kısa mesaj pencerenin arkasında
/// kalırdı.
class SuccessText extends StatelessWidget {
  const SuccessText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.xs,
        children: [
          const Icon(Icons.check, size: 18, color: AppColors.primary),
          Expanded(
            child: Text(
              text,
              style: AppText.note.copyWith(color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}
