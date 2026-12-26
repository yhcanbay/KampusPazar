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
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<SelectOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: fieldBorder(AppColors.primary),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          for (final (index, option) in options.indexed)
            Expanded(child: _cell(option, first: index == 0)),
        ],
      ),
    );
  }

  Widget _cell(SelectOption<T> option, {required bool first}) {
    final selected = option.value == value;
    return Semantics(
      container: true,
      button: true,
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
          onTap: selected ? null : () => onChanged(option.value),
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
