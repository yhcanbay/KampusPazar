import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'primary_button.dart';
import 'secondary_button.dart';

/// CMP-SHEET ölçüleri.
abstract final class AppSheet {
  /// Penceredeki bölümlerin arası.
  static const double sectionGap = 15;

  /// Aynı sıradaki eşit eylemlerin arası.
  static const double actionGap = AppSpace.md;
  static const double topLine = 3;
  static const padding = EdgeInsets.fromLTRB(
    AppSpace.xl,
    18,
    AppSpace.xl,
    AppSpace.xl,
  );
}

/// CMP-SHEET: alttan açılan pencere. Klavye açılınca üstüne çıkar.
///
/// İçerik sığmazsa kayar; kendi listesini kaydıran içerik [scrollable] için
/// `false` verir.
Future<T?> showAppSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool scrollable = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    elevation: 0,
    backgroundColor: AppColors.surface,
    barrierColor: AppColors.text.withValues(alpha: 0.45),
    shape: const RoundedRectangleBorder(),
    // Uzun pencerede de arkadaki ekranın bir bölümü görünür kalır.
    constraints: BoxConstraints(
      maxWidth: double.infinity,
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    builder: (context) {
      final content = Padding(
        padding: AppSheet.padding,
        child: builder(context),
      );
      return DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.primary, width: AppSheet.topLine),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: AppSheet.topLine,
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              width: double.infinity,
              child: scrollable
                  ? SingleChildScrollView(child: content)
                  : content,
            ),
          ),
        ),
      );
    },
  );
}

/// UX-006: geri alınamayan işlemin onayı. Yalnız [confirmLabel] düğmesine
/// basılırsa `true` döner.
Future<bool> confirmAction(
  BuildContext context, {
  required String question,
  required String confirmLabel,
  String? detail,
}) async {
  final confirmed = await showAppSheet<bool>(
    context,
    (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            question,
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        if (detail != null)
          Text(detail, style: AppText.body.copyWith(color: AppColors.text)),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSheet.actionGap,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Geri dön',
                  onPressed: () => Navigator.pop(context, false),
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  label: confirmLabel,
                  onPressed: () => Navigator.pop(context, true),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
