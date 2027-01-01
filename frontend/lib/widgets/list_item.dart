import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// Değerlendirme yıldızının boyutu.
const double starSize = 16;

/// İçindeki "★" yerine yıldız simgesi çizen metin; yazı tipinde bu karakter
/// yoktur.
class StarText extends StatelessWidget {
  const StarText(this.text, {super.key, required this.style});

  static const _star = '★';

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    if (!text.contains(_star)) return Text(text, style: style);
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, part) in text.split(_star).indexed) ...[
            if (index > 0)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.star, size: starSize, color: style.color),
              ),
            TextSpan(text: part),
          ],
        ],
      ),
      style: style,
      semanticsLabel: text,
    );
  }
}

/// CMP-LIST-ITEM: başlık, ikincil satırlar ve sağda bir öğe.
class ListItem extends StatelessWidget {
  const ListItem({
    super.key,
    required this.title,
    this.lines = const [],
    this.status,
    this.trailing,
    this.centersTrailing = false,
    this.onTap,
    this.titleStyle,
    this.divider = true,
  });

  /// Başlık ve [lines], [StarText] ile yazılır.
  final String title;

  /// Başlığın altındaki ikincil satırlar.
  final List<String> lines;

  /// Son ikincil satır. Biçimi verilmeyen bölümü öteki satırlar gibidir; kalın
  /// ya da başka renkte bölümü olabilir.
  final TextSpan? status;
  final Widget? trailing;

  /// Sağdaki öğe başlık hizasında değil, satırın ortasında durur.
  final bool centersTrailing;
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
            crossAxisAlignment: centersTrailing
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    StarText(
                      title,
                      style:
                          titleStyle ??
                          AppText.item.copyWith(color: AppColors.primary),
                    ),
                    for (final line in lines) StarText(line, style: secondary),
                    if (status != null) Text.rich(status!, style: secondary),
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
