import 'package:flutter/material.dart';

import '../../models/economy_setting.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';

/// SCR-025: ekonomi ayarları. Yalnız admin açar.
class EconomySettingsScreen extends StatefulWidget {
  const EconomySettingsScreen({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  @override
  State<EconomySettingsScreen> createState() => _EconomySettingsScreenState();
}

class _EconomySettingsScreenState extends State<EconomySettingsScreen> {
  static const _title = 'Ekonomi ayarları';

  /// Ayarların değeri; ilk yükleme bitene kadar boştur.
  Map<String, int>? _values;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final values = await widget.services.economy.fetchSettings();
      if (mounted) setState(() => _values = values);
    } on AppException catch (error) {
      if (!mounted) return;
      if (_values == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  void _edit(EconomySetting setting, int current) => showAppSheet<void>(
    context,
    (_) => _SettingSheet(
      setting: setting,
      current: current,
      onSave: (value) => _save(setting, value),
    ),
  );

  Future<void> _save(EconomySetting setting, int value) async {
    await widget.services.economy.updateSetting(setting.key, value);
    if (!mounted) return;
    setState(() => _values = {...?_values, setting.key: value});
    showMessage(context, 'Ayar güncellendi.');
  }

  @override
  Widget build(BuildContext context) {
    final values = _values;
    if (values == null) {
      return PageScaffold.list(
        title: _title,
        body: _error == null
            ? const LoadingView()
            : ErrorView(error: _error!, onRetry: _retry),
      );
    }
    return PageScaffold(
      title: _title,
      onRefresh: _load,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.md),
            child: Text(
              'Değişiklik sonraki işlemlerde geçerli olur. Geçmiş işlemler '
              'değişmez.',
              style: AppText.body.copyWith(color: AppColors.text),
            ),
          ),
          for (final setting in EconomySetting.values)
            _SettingRow(
              setting: setting,
              value: values[setting.key]!,
              onTap: () => _edit(setting, values[setting.key]!),
            ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.setting,
    required this.value,
    required this.onTap,
  });

  final EconomySetting setting;
  final int value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      shape: const Border(
        top: BorderSide(color: AppColors.divider, width: AppSize.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            spacing: AppSpace.md,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      setting.title,
                      style: AppText.item.copyWith(color: AppColors.primary),
                    ),
                    Text(
                      setting.description,
                      style: AppText.secondary.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                setting.valueText(value),
                style: AppText.section.copyWith(color: AppColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ayarın yeni değerinin yazıldığı pencere.
class _SettingSheet extends StatefulWidget {
  const _SettingSheet({
    required this.setting,
    required this.current,
    required this.onSave,
  });

  final EconomySetting setting;
  final int current;
  final Future<void> Function(int value) onSave;

  @override
  State<_SettingSheet> createState() => _SettingSheetState();
}

class _SettingSheetState extends State<_SettingSheet> {
  late final _value = TextEditingController(text: '${widget.current}');
  String? _valueError;
  AppException? _saveError;
  bool _busy = false;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = widget.setting.parse(_value.text);
    setState(() {
      _valueError = value == null ? widget.setting.rangeError : null;
      _saveError = null;
      _busy = value != null;
    });
    if (value == null) return;

    try {
      await widget.onSave(value);
      // Kaydederken elle kapatılan pencere, altındaki ekranı da kapatmasın.
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final setting = widget.setting;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            setting.title,
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        AppInput(
          label: setting.fieldLabel,
          controller: _value,
          helper: setting.helperText(widget.current),
          error: _valueError,
          enabled: !_busy,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        // Kısa mesaj, açık pencerenin arkasında kalırdı.
        if (_saveError != null) ErrorText(errorMessage(_saveError!)),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSheet.actionGap,
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Geri dön',
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: PrimaryButton(
                  label: 'Kaydet',
                  loading: _busy,
                  onPressed: _save,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
