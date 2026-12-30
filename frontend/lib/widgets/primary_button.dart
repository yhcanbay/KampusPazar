import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// CMP-BUTTON-PRIMARY: birincil düğme. [onPressed] boşsa pasiftir.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    this.loading = false,
  });

  final String label;

  /// Adın solundaki simge.
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;

  /// Adın tek satıra sığdığı en küçük genişlik. İkincil düğmenin yazısı daha
  /// incedir; ona da yeter.
  static double widthOf(BuildContext context, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: AppText.button),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = painter.width + 2 * AppButtonFrame.horizontalPadding;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    return AppButtonFrame(
      label: label,
      icon: icon,
      onPressed: onPressed,
      loading: loading,
      background: AppColors.primary,
      foreground: AppColors.onPrimary,
      pressed: AppColors.grid.withValues(alpha: 0.2),
      textStyle: AppText.button,
    );
  }
}

/// Birincil ve ikincil düğmenin ortak yapısı; ekranlar bunu kullanmaz.
class AppButtonFrame extends StatelessWidget {
  const AppButtonFrame({
    super.key,
    required this.label,
    this.icon,
    required this.onPressed,
    required this.loading,
    required this.background,
    required this.foreground,
    required this.pressed,
    required this.textStyle,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final Color background;
  final Color foreground;
  final Color pressed;
  final TextStyle textStyle;

  static const double horizontalPadding = 14;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null && !loading;
    final text = Text(label, textAlign: TextAlign.center);
    return Opacity(
      opacity: disabled ? 0.4 : 1,
      child: TextButton(
        onPressed: loading ? null : onPressed,
        style: ButtonStyle(
          backgroundColor: WidgetStatePropertyAll(background),
          foregroundColor: WidgetStatePropertyAll(foreground),
          overlayColor: WidgetStatePropertyAll(pressed),
          textStyle: WidgetStatePropertyAll(textStyle),
          elevation: const WidgetStatePropertyAll(0),
          minimumSize: const WidgetStatePropertyAll(
            Size(AppSize.touch, AppSize.touch),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 9),
          ),
          side: const WidgetStatePropertyAll(
            BorderSide(color: AppColors.primary, width: AppSize.line),
          ),
          shape: const WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
            ),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Metin yer tutmaya ve okunmaya devam eder; düğme daralmaz.
            Opacity(
              opacity: loading ? 0 : 1,
              alwaysIncludeSemantics: true,
              child: icon == null
                  ? text
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpace.sm,
                      children: [
                        Icon(icon, size: AppSize.icon, color: foreground),
                        Flexible(child: text),
                      ],
                    ),
            ),
            if (loading)
              SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: foreground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
