import 'dart:async';

import 'package:flutter/material.dart';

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
import 'register_screen.dart';
import 'verify_email_screen.dart';

/// SCR-005: yeni şifre.
class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({
    super.key,
    required this.services,
    required this.state,
    required this.email,
  });

  final AppServices services;
  final AppState state;
  final String email;

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  String? _codeError;
  String? _passwordError;
  bool _busy = false;

  /// Kod kabul edildi; şifre kaydedilemediyse yeniden sorulmaz.
  bool _codeAccepted = false;

  /// Şifre kaydedildi ve geçici oturum kapandı.
  bool _finished = false;

  @override
  void dispose() {
    // Şifre kaydedilmeden çıkılırsa geçici oturum kapanır.
    if (!_finished) unawaited(widget.services.auth.signOut());
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _codeError = _codeAccepted || CodeInput.isComplete(_code.text)
          ? null
          : '6 haneli kodu yaz.';
      _passwordError = passwordError(_password.text);
    });
    if (_codeError != null || _passwordError != null) return;

    final auth = widget.services.auth;
    setState(() => _busy = true);
    try {
      if (!_codeAccepted) {
        await auth.verifyReset(widget.email, _code.text);
        if (!mounted) return;
        setState(() => _codeAccepted = true);
      }
      await auth.saveNewPassword(_password.text);
      await auth.signOut();
      _finished = true;
      if (!mounted) return;
      showMessage(context, 'Şifren değişti.');
      Navigator.popUntil(context, (route) => route.isFirst);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      switch (error.code) {
        case AppErrorCode.invalidCode:
          setState(() => _codeError = 'Kod yanlış ya da süresi dolmuş.');
        case AppErrorCode.samePassword:
          setState(
            () => _passwordError = 'Yeni şifren eskisinden farklı olmalı.',
          );
        default:
          showError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: PageScaffold(
        title: 'Yeni şifre',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: widget.email,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(
                    text:
                        ' adresiyle bir hesap varsa 6 haneli bir kod '
                        'gönderdik. Kod 1 saat geçerlidir.',
                  ),
                ],
              ),
              style: AppText.body.copyWith(color: AppColors.text),
            ),
            CodeInput(
              controller: _code,
              error: _codeError,
              enabled: !_busy && !_codeAccepted,
              textInputAction: TextInputAction.next,
            ),
            AppInput(
              label: 'Yeni şifren',
              controller: _password,
              helper: passwordHelper,
              error: _passwordError,
              enabled: !_busy,
              obscure: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
            ),
            PrimaryButton(label: 'Kaydet', loading: _busy, onPressed: _submit),
            ResendButton(
              onResend: () => widget.services.auth.requestReset(widget.email),
              startsCounting: true,
              enabled: !_busy && !_codeAccepted,
            ),
            Text(
              'Gelmediyse istenmeyen klasörüne bak.',
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
