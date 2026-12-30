import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'app_input.dart';
import 'app_select.dart';

/// CMP-SEGMENT: yan yana 2–3 seçenek; her zaman tam biri seçilidir.
class AppSegment<T> extends StatelessWidget {
  const AppSegment({
    super.key,
    this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  /// Seçeneklerin üstündeki ad.
  final String? label;
  final List<SelectOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// `false` ise seçim görünür, ama değiştirilemez.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cells = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: AppColors.surface,
        shape: fieldBorder(AppColors.primary),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            for (final (index, option) in options.indexed)
              Expanded(child: _cell(option, first: index == 0)),
          ],
        ),
      ),
    );
    if (label == null) return cells;
    return FieldFrame(
      label: label,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: label,
        child: cells,
      ),
    );
  }

  Widget _cell(SelectOption<T> option, {required bool first}) {
    final selected = option.value == value;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Ink(
        height: AppSize.touch,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          border: first
              ? null
              : const Border(
                  left: BorderSide(
                    color: AppColors.primary,
                    width: AppSize.line,
                  ),
                ),
        ),
        child: InkWell(
          onTap: selected || !enabled ? null : () => onChanged(option.value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: Center(
              // Dar ekranda metin kesilmez, küçülür.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  option.label,
                  maxLines: 1,
                  style: AppText.secondary.copyWith(
                    color: selected ? AppColors.onPrimary : AppColors.primary,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
