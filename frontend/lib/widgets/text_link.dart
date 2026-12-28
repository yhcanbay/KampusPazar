import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Altı çizili bağlantı; varsa önündeki [text] ile birlikte dokunulur.
/// [onTap] boşsa pasiftir.
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    this.text,
    required this.link,
    required this.onTap,
    this.padding = EdgeInsets.zero,
  });

  final String? text;
  final String link;
  final VoidCallback? onTap;

  /// Çevredeki boşluk; dokunma alanına katılır.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Text.rich(
            TextSpan(
              text: text == null ? null : '$text ',
              children: [
                TextSpan(
                  text: link,
                  style: const TextStyle(
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primary,
                  ),
                ),
              ],
            ),
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: AppColors.text),
          ),
        ),
      ),
    );
  }
}
