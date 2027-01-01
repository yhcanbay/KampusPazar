import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// "Yönetim" gibi bir bölümün başlığı.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppText.section.copyWith(color: AppColors.text),
        ),
      ),
    );
  }
}
