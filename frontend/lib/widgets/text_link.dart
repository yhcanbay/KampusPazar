import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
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
    this.icon,
  });

  final String? text;
  final String link;
  final VoidCallback? onTap;

  /// Çevredeki boşluk; dokunma alanına katılır.
  final EdgeInsets padding;

  /// Bağlantının solundaki simge.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final label = Text.rich(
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
    );
    return Semantics(
      link: true,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: icon == null
              ? label
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpace.sm,
                  children: [
                    Icon(icon, color: AppColors.primary),
                    Flexible(child: label),
                  ],
                ),
        ),
      ),
    );
  }
}
