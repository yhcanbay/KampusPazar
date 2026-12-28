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
import '../../widgets/text_link.dart';
import '../../widgets/text_validation.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'verify_email_screen.dart';

/// SCR-001: giriş.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.services, required this.state});

  final AppServices services;
  final AppState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  /// Güvenli alanla başlık, başlıkla açıklama, açıklamayla ilk alan arası.
  static const double _top = 120;
  static const double _titleGap = 6;
  static const double _formGap = 34;

  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    widget.state.clearLoginNotice();
    final email = normalizeEmail(_email.text);
    setState(() {
      _emailError = email.isEmpty ? 'Bu alanı doldur.' : null;
      _passwordError = _password.text.isEmpty ? 'Bu alanı doldur.' : null;
    });
    if (_emailError != null || _passwordError != null) return;

    setState(() => _busy = true);
    try {
      await widget.services.auth.signIn(email, _password.text);
      await widget.state.openSession();
    } on AppException catch (error) {
      if (!mounted) return;
      switch (error.code) {
        case AppErrorCode.invalidCredentials:
          setState(() => _passwordError = 'E-posta ya da şifre yanlış.');
        case AppErrorCode.emailNotConfirmed:
          _open(
            VerifyEmailScreen(
              services: widget.services,
              state: widget.state,
              email: email,
            ),
          );
        default:
          showError(context, error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open(Widget screen) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: _top - AppSpace.lg),
          Semantics(
            header: true,
            child: Text(
              'KampüsMentör',
              style: AppText.display.copyWith(color: AppColors.primary),
            ),
          ),
          const SizedBox(height: _titleGap),
          Text(
            'Yardım et, kredi kazan. Kredinle yardım al.',
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: _formGap),
          AppInput(
            label: 'Okul e-postası',
            controller: _email,
            error: _emailError,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpace.lg),
          AppInput(
            label: 'Şifre',
            controller: _password,
            error: _passwordError,
            enabled: !_busy,
            obscure: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextLink(
              link: 'Şifremi unuttum',
              padding: const EdgeInsets.only(
                top: AppSpace.md,
                bottom: AppSpace.lg,
              ),
              onTap: _busy
                  ? null
                  : () => _open(
                      ForgotPasswordScreen(
                        services: widget.services,
                        state: widget.state,
                        email: _email.text,
                      ),
                    ),
            ),
          ),
          ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) {
              final notice = widget.state.loginNotice;
              if (notice == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.lg),
                child: ErrorText(notice),
              );
            },
          ),
          PrimaryButton(label: 'Giriş yap', loading: _busy, onPressed: _submit),
          const SizedBox(height: AppSpace.md),
          Center(
            child: TextLink(
              text: 'Hesabın yok mu?',
              link: 'Kayıt ol',
              padding: const EdgeInsets.all(AppSpace.md),
              onTap: _busy
                  ? null
                  : () => _open(
                      RegisterScreen(
                        services: widget.services,
                        state: widget.state,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
