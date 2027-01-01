import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_sizes.dart';
import 'app_text.dart';

const _transparent = Color(0x00000000);

const _scheme = ColorScheme.light(
  primary: AppColors.primary,
  onPrimary: AppColors.onPrimary,
  primaryContainer: AppColors.grid,
  onPrimaryContainer: AppColors.primary,
  primaryFixed: AppColors.grid,
  primaryFixedDim: AppColors.navBorder,
  onPrimaryFixed: AppColors.primary,
  onPrimaryFixedVariant: AppColors.textSecondary,
  secondary: AppColors.primary,
  onSecondary: AppColors.onPrimary,
  secondaryContainer: AppColors.grid,
  onSecondaryContainer: AppColors.primary,
  secondaryFixed: AppColors.grid,
  secondaryFixedDim: AppColors.navBorder,
  onSecondaryFixed: AppColors.primary,
  onSecondaryFixedVariant: AppColors.textSecondary,
  tertiary: AppColors.primary,
  onTertiary: AppColors.onPrimary,
  tertiaryContainer: AppColors.grid,
  onTertiaryContainer: AppColors.primary,
  tertiaryFixed: AppColors.grid,
  tertiaryFixedDim: AppColors.navBorder,
  onTertiaryFixed: AppColors.primary,
  onTertiaryFixedVariant: AppColors.textSecondary,
  error: AppColors.error,
  onError: AppColors.onPrimary,
  errorContainer: AppColors.surface,
  onErrorContainer: AppColors.error,
  surface: AppColors.surface,
  onSurface: AppColors.text,
  surfaceDim: AppColors.surface,
  surfaceBright: AppColors.surface,
  surfaceContainerLowest: AppColors.surface,
  surfaceContainerLow: AppColors.surface,
  surfaceContainer: AppColors.surface,
  surfaceContainerHigh: AppColors.surface,
  surfaceContainerHighest: AppColors.surface,
  onSurfaceVariant: AppColors.textSecondary,
  outline: AppColors.divider,
  outlineVariant: AppColors.navBorder,
  shadow: AppColors.text,
  scrim: AppColors.text,
  inverseSurface: AppColors.text,
  onInverseSurface: AppColors.surface,
  inversePrimary: AppColors.grid,
  surfaceTint: _transparent,
);

/// Uygulamanın tek teması; koyu tema yoktur.
ThemeData buildTheme() {
  const ripple = WidgetStatePropertyAll(AppColors.grid);
  final bodyText = AppText.body.copyWith(color: AppColors.text);
  final noteText = AppText.note.copyWith(color: AppColors.textSecondary);

  return ThemeData(
    colorScheme: _scheme,
    fontFamily: AppText.family,
    textTheme: TextTheme(
      displayLarge: AppText.display.copyWith(color: AppColors.primary),
      titleLarge: AppText.title.copyWith(color: AppColors.primary),
      titleMedium: AppText.item.copyWith(color: AppColors.primary),
      titleSmall: AppText.section.copyWith(color: AppColors.text),
      bodyLarge: bodyText,
      bodyMedium: bodyText,
      bodySmall: noteText,
      labelLarge: AppText.button.copyWith(color: AppColors.primary),
    ),
    scaffoldBackgroundColor: AppColors.surface,
    canvasColor: AppColors.surface,
    hintColor: AppColors.textSecondary,
    disabledColor: AppColors.textSecondary,
    unselectedWidgetColor: AppColors.textSecondary,
    splashFactory: InkRipple.splashFactory,
    splashColor: AppColors.grid,
    highlightColor: AppColors.grid,
    hoverColor: AppColors.grid,
    focusColor: AppColors.grid,
    shadowColor: _transparent,
    iconTheme: const IconThemeData(
      color: AppColors.primary,
      size: AppSize.icon,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: AppColors.primary,
      selectionColor: AppColors.primary.withValues(alpha: 0.25),
      selectionHandleColor: AppColors.primary,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.divider,
      thickness: AppSize.line,
      space: AppSize.line,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      refreshBackgroundColor: AppColors.surface,
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size.square(AppSize.touch)),
        iconSize: const WidgetStatePropertyAll(AppSize.icon),
        // Pasif düğme, öteki düğmeler gibi %40 opaktır.
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.primary,
        ),
        overlayColor: ripple,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      disabledElevation: 0,
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.surface,
      surfaceTintColor: _transparent,
      shadowColor: _transparent,
      elevation: 0,
      textStyle: bodyText,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? bodyText.copyWith(color: AppColors.textSecondary)
            : bodyText,
      ),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: AppColors.divider),
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: const BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
      ),
      textStyle: AppText.note.copyWith(color: AppColors.surface),
    ),
  );
}
