import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/department.dart';
import '../../models/university.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_select.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_link.dart';
import '../../widgets/text_validation.dart';
import 'verify_email_screen.dart';

/// Şifre alanının altındaki kural.
const passwordHelper = 'En az 8 karakter; en az bir harf ve bir rakam.';

/// Şifrenin hatası; kurala uyuyorsa `null`.
String? passwordError(String password) {
  if (password.isEmpty) return 'Bu alanı doldur.';
  if (isValidPassword(password)) return null;
  return 'Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam '
      'içermeli.';
}

/// SCR-002: kayıt.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const double _gap = 14;

  static const _classYears = [
    SelectOption(value: 1, label: '1. sınıf'),
    SelectOption(value: 2, label: '2. sınıf'),
    SelectOption(value: 3, label: '3. sınıf'),
    SelectOption(value: 4, label: '4. sınıf'),
    SelectOption(value: 5, label: '5. sınıf'),
    SelectOption(value: 6, label: 'Yüksek lisans / diğer'),
  ];

  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  /// Okunana kadar `null`.
  List<University>? _universities;
  AppException? _loadError;

  University? _university;

  /// Seçili üniversitenin bölümleri; okunana kadar `null`.
  List<Department>? _departments;
  String? _departmentId;
  int? _classYear;

  String? _fullNameError;
  String? _universityError;
  String? _emailError;
  bool _emailTaken = false;
  String? _departmentError;
  String? _classYearError;
  String? _passwordError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final universities = await widget.services.auth.fetchUniversities();
      if (mounted) setState(() => _universities = universities);
    } on AppException catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _retry() {
    setState(() => _loadError = null);
    unawaited(_load());
  }

  Future<void> _selectUniversity(University university) async {
    if (university == _university && _departments != null) return;
    setState(() {
      _university = university;
      _departments = null;
      _departmentId = null;
    });
    try {
      final departments = await widget.services.auth.fetchDepartments(
        university.id,
      );
      // Bu arada başka bir üniversite seçilmiş olabilir.
      if (!mounted || university != _university) return;
      setState(() => _departments = departments);
    } on AppException catch (error) {
      if (mounted && university == _university) showError(context, error);
    }
  }

  /// Hataları yazar; form gönderilebiliyorsa `true` döner.
  bool _validate(String email) {
    const empty = 'Bu alanı doldur.';
    final nameLength = codePointLength(_fullName.text);
    setState(() {
      _emailTaken = false;
      _fullNameError = switch (nameLength) {
        0 => empty,
        < 2 || > 60 => 'Ad soyad 2–60 karakter olmalı.',
        _ => null,
      };
      _universityError = _university == null ? empty : null;
      _emailError = email.isEmpty ? empty : _domainError(email);
      _departmentError = _departmentId == null ? empty : null;
      _classYearError = _classYear == null ? empty : null;
      _passwordError = passwordError(_password.text);
    });
    return _fullNameError == null &&
        _universityError == null &&
        _emailError == null &&
        _departmentError == null &&
        _classYearError == null &&
        _passwordError == null;
  }

  /// E-posta, seçilen üniversitenin alan adıyla bitmiyorsa hata verir.
  String? _domainError(String email) {
    final university = _university;
    if (university == null) return null;
    final ending = '@${university.emailDomain.toLowerCase()}';
    // "@"dan önce en az bir karakter olmalı.
    return email.endsWith(ending) && email.indexOf('@') > 0
        ? null
        : 'E-postan $ending ile bitmeli.';
  }

  Future<void> _submit() async {
    final email = normalizeEmail(_email.text);
    if (!_validate(email)) return;

    final form = SignupForm(
      password: _password.text,
      fullName: _fullName.text,
      departmentId: _departmentId!,
      classYear: _classYear!,
    );
    setState(() => _busy = true);
    try {
      await widget.services.auth.signUp(
        email: email,
        password: form.password,
        fullName: form.fullName,
        universityId: _university!.id,
        departmentId: form.departmentId,
        classYear: form.classYear,
      );
      if (!mounted) return;
      // Doğrulama ekranından geri dönülünce giriş ekranı açılır.
      unawaited(
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(
            builder: (_) => VerifyEmailScreen(
              services: widget.services,
              state: widget.state,
              email: email,
              form: form,
            ),
          ),
        ),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      if (error.code == AppErrorCode.emailTaken) {
        setState(() {
          _emailTaken = true;
          _emailError = 'Bu e-postayla bir hesap var. Giriş yap.';
        });
      } else {
        showError(context, error);
      }
    }
  }

  void _openLogin() => Navigator.popUntil(context, (route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    const title = 'Kayıt ol';
    final loadError = _loadError;
    if (loadError != null) {
      return PageScaffold.list(
        title: title,
        body: ErrorView(error: loadError, onRetry: _retry),
      );
    }
    final universities = _universities;
    if (universities == null) {
      return const PageScaffold.list(title: title, body: LoadingView());
    }

    return PageScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [
              AppInput(
                label: 'Ad soyad',
                controller: _fullName,
                error: _fullNameError,
                enabled: !_busy,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
              ),
              AppSelect<University>(
                label: 'Üniversite',
                options: [
                  for (final university in universities)
                    SelectOption(value: university, label: university.name),
                ],
                value: _university,
                onChanged: _selectUniversity,
                error: _universityError,
                enabled: !_busy,
              ),
              AppInput(
                label: 'Okul e-postası',
                controller: _email,
                error: _emailError,
                errorLink: _emailTaken
                    ? (text: 'Giriş yap', onTap: _openLogin)
                    : null,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              AppSelect<String>(
                label: 'Bölüm',
                options: [
                  for (final department in _departments ?? const <Department>[])
                    SelectOption(value: department.id, label: department.name),
                ],
                value: _departmentId,
                onChanged: (id) => setState(() => _departmentId = id),
                error: _departmentError,
                enabled: !_busy && _departments != null,
              ),
              AppSelect<int>(
                label: 'Sınıf',
                options: _classYears,
                value: _classYear,
                onChanged: (year) => setState(() => _classYear = year),
                error: _classYearError,
                enabled: !_busy,
              ),
              AppInput(
                label: 'Şifre',
                controller: _password,
                helper: passwordHelper,
                error: _passwordError,
                enabled: !_busy,
                obscure: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              PrimaryButton(
                label: 'Kayıt ol',
                loading: _busy,
                onPressed: _submit,
              ),
            ],
          ),
          Center(
            child: TextLink(
              text: 'Zaten hesabın var mı?',
              link: 'Giriş yap',
              padding: const EdgeInsets.all(AppSpace.lg),
              onTap: _busy ? null : _openLogin,
            ),
          ),
        ],
      ),
    );
  }
}
