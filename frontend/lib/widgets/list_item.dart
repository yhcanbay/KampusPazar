import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// CMP-LIST-ITEM: başlık, ikincil satırlar ve sağda bir öğe.
class ListItem extends StatelessWidget {
  const ListItem({
    super.key,
    required this.title,
    this.lines = const [],
    this.trailing,
    this.onTap,
    this.titleStyle,
    this.divider = true,
  });

  final String title;

  /// Başlığın altındaki ikincil satırlar.
  final List<String> lines;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Verilmezse `text.item` ve `color.primary`.
  final TextStyle? titleStyle;

  /// Önceki öğeyle arasındaki çizgi; listenin ilk öğesinde `false` verilir.
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.secondary.copyWith(
      color: AppColors.textSecondary,
    );
    return Material(
      type: MaterialType.transparency,
      shape: divider
          ? const Border(
              top: BorderSide(color: AppColors.divider, width: AppSize.line),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      title,
                      style:
                          titleStyle ??
                          AppText.item.copyWith(color: AppColors.primary),
                    ),
                    for (final line in lines) Text(line, style: secondary),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
