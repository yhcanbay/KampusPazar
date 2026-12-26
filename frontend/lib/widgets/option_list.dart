import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// Seçenek listesinin bir satırı.
class ListOption<T> {
  const ListOption({
    required this.value,
    required this.label,
    this.description,
    this.enabled = true,
  });

  final T value;
  final String label;
  final String? description;
  final bool enabled;
}

/// CMP-OPTION-LIST: en çok biri seçilen, yuvarlak simgeli seçenekler.
class OptionList<T> extends StatelessWidget {
  const OptionList({
    super.key,
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  static const double _iconSize = 20;

  final String title;
  final List<ListOption<T>> options;

  /// Başlangıçta `null`; seçili seçenek yoktur.
  final T? value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: AppText.section.copyWith(color: AppColors.text),
            ),
          ),
          for (final (index, option) in options.indexed) ...[
            if (index > 0) const Divider(),
            _row(option),
          ],
        ],
      ),
    );
  }

  Widget _row(ListOption<T> option) {
    final selected = option.value == value;
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: option.enabled,
        child: InkWell(
          onTap: option.enabled ? () => onChanged(option.value) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSize.touch),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              child: Row(
                spacing: AppSpace.md,
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: _iconSize,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          option.label,
                          style: AppText.body.copyWith(
                            color: option.enabled
                                ? AppColors.text
                                : AppColors.textSecondary,
                          ),
                        ),
                        if (option.description != null)
                          Text(
                            option.description!,
                            style: AppText.note.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
