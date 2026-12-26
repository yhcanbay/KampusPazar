import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'text_validation.dart';

/// Normal, seçili ve hatalı giriş alanının çerçevesi.
OutlineInputBorder fieldBorder(Color color, {double width = AppSize.line}) =>
    OutlineInputBorder(
      // Verilmezse Flutter iç boşluğa 4 birim daha ekler.
      gapPadding: 0,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.sm)),
      borderSide: BorderSide(color: color, width: width),
    );

/// Hatalı alanın çerçeve kalınlığı.
const double fieldErrorLine = 2;

/// Alanın adı, altında alan, onun altında yardım ya da hata metni ve sayaç.
/// CMP-INPUT ve CMP-SELECT kullanır.
class FieldFrame extends StatelessWidget {
  const FieldFrame({
    super.key,
    required this.child,
    this.label,
    this.helper,
    this.error,
    this.counter,
  });

  final Widget child;
  final String? label;
  final String? helper;
  final String? error;
  final Widget? counter;

  @override
  Widget build(BuildContext context) {
    final message = error == null ? _helperText() : _errorText(error!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.xs,
      children: [
        if (label != null)
          // Ad, alanın kendisiyle birlikte okunur.
          ExcludeSemantics(
            child: Text(
              label!,
              style: AppText.secondary.copyWith(color: AppColors.text),
            ),
          ),
        child,
        if (message != null || counter != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.sm,
            children: [
              Expanded(child: message ?? const SizedBox.shrink()),
              ?counter,
            ],
          ),
      ],
    );
  }

  Widget? _helperText() => helper == null
      ? null
      : Text(
          helper!,
          style: AppText.note.copyWith(color: AppColors.textSecondary),
        );

  static Widget _errorText(String error) => Semantics(
    container: true,
    liveRegion: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.xs,
      children: [
        const Icon(Icons.error_outline, size: 18, color: AppColors.error),
        Expanded(
          child: Text(
            error,
            style: AppText.note.copyWith(color: AppColors.error),
          ),
        ),
      ],
    ),
  );
}

/// CMP-INPUT: giriş alanı.
class AppInput extends StatefulWidget {
  const AppInput({
    super.key,
    this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.maxLength,
    this.error,
    this.obscure = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters = const [],
    this.maxLines = 1,
    this.onChanged,
    this.onSubmitted,
  });

  /// Arama alanında verilmez; yerine [hint] bulunur.
  final String? label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;

  /// Kod noktası sınırı. Verilince sayaç görünür ve fazlası yazılamaz.
  final int? maxLength;
  final String? error;

  /// Şifre alanı: metin gizlenir, göz simgesi çıkar, boşluklar korunur.
  final bool obscure;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter> inputFormatters;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AppInput> createState() => _AppInputState();
}

class _AppInputState extends State<AppInput> {
  late bool _hidden = widget.obscure;
  CodePointLimitFormatter? _limit;

  @override
  void initState() {
    super.initState();
    _createLimit();
  }

  @override
  void didUpdateWidget(AppInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.maxLength != oldWidget.maxLength ||
        widget.obscure != oldWidget.obscure ||
        widget.controller != oldWidget.controller) {
      _createLimit();
    }
  }

  void _createLimit() {
    final max = widget.maxLength;
    _limit = max == null
        ? null
        : CodePointLimitFormatter(max, trim: !widget.obscure);
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    final border = hasError
        ? fieldBorder(AppColors.error, width: fieldErrorLine)
        : fieldBorder(AppColors.divider);
    final multiline = widget.maxLines > 1;

    return FieldFrame(
      label: widget.label,
      helper: widget.helper,
      error: widget.error,
      counter: widget.maxLength == null ? null : _counter(widget.maxLength!),
      child: Semantics(
        label: widget.label,
        child: TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          obscureText: _hidden,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          inputFormatters: [...widget.inputFormatters, ?_limit],
          maxLines: widget.maxLines,
          onChanged: widget.onChanged,
          onSubmitted: widget.onSubmitted,
          style: AppText.body.copyWith(color: AppColors.text),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: AppText.body.copyWith(color: AppColors.textSecondary),
            hintMaxLines: widget.maxLines,
            filled: true,
            fillColor: AppColors.surface,
            hoverColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: multiline ? AppSpace.md : AppSpace.sm,
            ),
            border: border,
            enabledBorder: border,
            disabledBorder: border,
            focusedBorder: hasError ? border : fieldBorder(AppColors.primary),
            suffixIcon: widget.obscure ? _eyeButton() : null,
          ),
        ),
      ),
    );
  }

  Widget _eyeButton() => IconButton(
    onPressed: () => setState(() => _hidden = !_hidden),
    tooltip: _hidden ? 'Şifreyi göster' : 'Şifreyi gizle',
    color: AppColors.textSecondary,
    icon: Icon(
      _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
    ),
  );

  Widget _counter(int max) => ValueListenableBuilder(
    valueListenable: widget.controller,
    builder: (context, value, _) => Text(
      '${codePointLength(value.text, trim: !widget.obscure)}/$max',
      style: AppText.note.copyWith(color: AppColors.textSecondary),
    ),
  );
}
