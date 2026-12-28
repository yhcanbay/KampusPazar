import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/resend_button.dart';

/// Kod kabul edilince hesaba yazılacak son kayıt formu. Yalnız bellektedir.
class SignupForm {
  const SignupForm({
    required this.password,
    required this.fullName,
    required this.departmentId,
    required this.classYear,
  });

  final String password;
  final String fullName;
  final String departmentId;
  final int classYear;
}

/// E-postayla gelen 6 haneli kodun alanı.
class CodeInput extends StatelessWidget {
  const CodeInput({
    super.key,
    required this.controller,
    required this.error,
    required this.enabled,
    required this.textInputAction,
    this.onSubmitted,
  });

  static const _length = 6;

  static bool isComplete(String code) => code.length == _length;

  final TextEditingController controller;
  final String? error;
  final bool enabled;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => AppInput(
    label: 'Kod',
    controller: controller,
    error: error,
    enabled: enabled,
    keyboardType: TextInputType.number,
    textInputAction: textInputAction,
    inputFormatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(_length),
    ],
    onSubmitted: onSubmitted,
  );
}

/// SCR-003: e-postanı doğrula.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.services,
    required this.state,
    required this.email,
    this.form,
  });

  final AppServices services;
  final AppState state;
  final String email;

  /// Girişten gelindiyse `null`.
  final SignupForm? form;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const double _top = 110;
  static const double _gap = 14;

  final _code = TextEditingController();
  String? _codeError;
  bool _busy = false;

  /// Kod kabul edildi; form yazılamadıysa yeniden sorulmaz.
  bool _codeAccepted = false;

  /// Form hesaba yazıldı; oturum artık kalıcıdır.
  bool _formApplied = false;

  @override
  void dispose() {
    // Form yazılmadan çıkılırsa geçici oturum kapanır.
    if (widget.form != null && !_formApplied) {
      unawaited(widget.services.auth.signOut());
    }
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_codeAccepted) {
      setState(() {
        _codeError = CodeInput.isComplete(_code.text)
            ? null
            : '6 haneli kodu yaz.';
      });
      if (_codeError != null) return;
    }

    final auth = widget.services.auth;
    final form = widget.form;
    setState(() => _busy = true);
    try {
      if (!_codeAccepted) {
        await auth.verifySignup(
          widget.email,
          _code.text,
          temporary: form != null,
        );
        if (!mounted) return;
        setState(() => _codeAccepted = true);
      }
      if (form != null && !_formApplied) {
        await auth.applySignupForm(
          password: form.password,
          fullName: form.fullName,
          departmentId: form.departmentId,
          classYear: form.classYear,
        );
        _formApplied = true;
      }
      await widget.state.openSession();
      // Oturum açılamadıysa nedeni giriş ekranında yazar.
      if (mounted && widget.state.status == SessionStatus.signedOut) {
        _openLogin();
      }
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      switch (error.code) {
        case AppErrorCode.invalidCode:
          setState(() => _codeError = 'Kod yanlış ya da süresi dolmuş.');
        case AppErrorCode.accountSuspended:
          _openLogin();
        default:
          showError(context, error);
      }
    }
  }

  void _openLogin() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final body = AppText.body.copyWith(color: AppColors.text);
    return PopScope(
      canPop: !_busy,
      child: PageScaffold(
        title: 'KampüsMentör',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: _gap,
          children: [
            const SizedBox(height: _top - AppSpace.lg - _gap),
            const Icon(Icons.mail_outline),
            Semantics(
              header: true,
              child: Text(
                'E-postanı doğrula',
                textAlign: TextAlign.center,
                style: AppText.title.copyWith(color: AppColors.primary),
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: widget.email,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(
                    text:
                        ' adresine 6 haneli bir kod gönderdik. Kod 1 saat '
                        'geçerlidir.',
                  ),
                ],
              ),
              textAlign: TextAlign.center,
              style: body,
            ),
            CodeInput(
              controller: _code,
              error: _codeError,
              enabled: !_busy && !_codeAccepted,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            PrimaryButton(label: 'Doğrula', loading: _busy, onPressed: _submit),
            ResendButton(
              onResend: () => widget.services.auth.resendSignup(widget.email),
              startsCounting: widget.form != null,
              enabled: !_busy && !_codeAccepted,
            ),
            Text(
              'Gelmediyse istenmeyen klasörüne bak.',
              textAlign: TextAlign.center,
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
