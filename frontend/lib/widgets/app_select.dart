import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'app_input.dart';
import 'app_sheet.dart';

/// Seçim alanının bir seçeneği. [indent], alt kategoriyi içeriden başlatır.
class SelectOption<T> {
  const SelectOption({
    required this.value,
    required this.label,
    this.indent = false,
  });

  final T value;
  final String label;
  final bool indent;
}

/// CMP-SELECT: seçim alanı. Dokununca seçenekler alttan açılan pencerededir.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.error,
    this.sheetTitle,
  });

  final String label;
  final List<SelectOption<T>> options;

  /// Seçim yapılmadıysa `null`.
  final T? value;
  final ValueChanged<T> onChanged;
  final bool enabled;
  final String? error;

  /// Pencerenin başlığı; verilmezse [label].
  final String? sheetTitle;

  SelectOption<T>? get _selected {
    for (final option in options) {
      if (option.value == value) return option;
    }
    return null;
  }

  Future<void> _open(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final chosen = await showAppSheet<SelectOption<T>>(
      context,
      scrollable: false,
      (context) => _SelectSheet<T>(
        title: sheetTitle ?? label,
        options: options,
        selected: _selected,
      ),
    );
    if (chosen != null) onChanged(chosen.value);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    final text = selected?.label ?? 'Seç';
    final active = enabled && selected != null;

    return FieldFrame(
      label: label,
      error: error,
      child: Semantics(
        container: true,
        button: true,
        enabled: enabled,
        label: label,
        value: text,
        child: Material(
          color: AppColors.surface,
          shape: error == null
              ? fieldBorder(AppColors.divider)
              : fieldBorder(AppColors.error, width: fieldErrorLine),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => _open(context) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touch),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.sm,
                ),
                child: Row(
                  spacing: AppSpace.sm,
                  children: [
                    Expanded(
                      child: ExcludeSemantics(
                        child: Text(
                          text,
                          style: AppText.body.copyWith(
                            color: active
                                ? AppColors.text
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.expand_more,
                      color: enabled
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectSheet<T> extends StatefulWidget {
  const _SelectSheet({
    required this.title,
    required this.options,
    required this.selected,
  });

  final String title;
  final List<SelectOption<T>> options;
  final SelectOption<T>? selected;

  @override
  State<_SelectSheet<T>> createState() => _SelectSheetState<T>();
}

class _SelectSheetState<T> extends State<_SelectSheet<T>> {
  /// Bundan çok seçenek varsa arama alanı çıkar.
  static const _searchLimit = 10;

  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// Türkçede "I" harfinin küçüğü "ı", "İ" harfininki "i"dir.
  static String _lower(String value) =>
      value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final query = _lower(_search.text.trim());
    final options = [
      for (final option in widget.options)
        if (_lower(option.label).contains(query)) option,
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.title,
            style: AppText.section.copyWith(color: AppColors.text),
          ),
        ),
        if (widget.options.length > _searchLimit)
          AppInput(
            controller: _search,
            hint: 'Ara',
            onChanged: (_) => setState(() {}),
          ),
        if (options.isEmpty)
          Text(
            'Sonuç yok.',
            style: AppText.body.copyWith(color: AppColors.text),
          )
        else
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: options.length,
              itemBuilder: (context, index) => _row(options[index]),
            ),
          ),
      ],
    );
  }

  Widget _row(SelectOption<T> option) {
    final selected = option == widget.selected;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => Navigator.pop(context, option),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.touch),
          child: Padding(
            padding: EdgeInsets.only(
              left: option.indent ? AppSpace.xl : 0,
              top: AppSpace.xs,
              bottom: AppSpace.xs,
            ),
            child: Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: Text(
                    option.label,
                    style: AppText.body.copyWith(color: AppColors.text),
                  ),
                ),
                if (selected) const Icon(Icons.check, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
