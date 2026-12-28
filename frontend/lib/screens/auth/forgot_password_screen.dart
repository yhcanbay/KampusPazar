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
import '../../widgets/text_validation.dart';
import 'new_password_screen.dart';

/// SCR-004: şifremi unuttum.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    super.key,
    required this.services,
    required this.state,
    this.email = '',
  });

  final AppServices services;
  final AppState state;

  /// Giriş ekranında yazılmış e-posta.
  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  String? _emailError;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = normalizeEmail(_email.text);
    setState(() => _emailError = email.isEmpty ? 'Bu alanı doldur.' : null);
    if (_emailError != null) return;

    setState(() => _busy = true);
    try {
      await widget.services.auth.requestReset(email);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => NewPasswordScreen(
            services: widget.services,
            state: widget.state,
            email: email,
          ),
        ),
      );
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: 'Şifremi unuttum',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          Text(
            'Okul e-postanı yaz. Yeni şifre belirlemen için sana 6 haneli bir '
            'kod gönderelim.',
            style: AppText.body.copyWith(color: AppColors.text),
          ),
          AppInput(
            label: 'Okul e-postası',
            controller: _email,
            error: _emailError,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          PrimaryButton(
            label: 'Kod gönder',
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
