import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/managed_user.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/class_year.dart';
import '../../widgets/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/success_text.dart';
import 'adjust_balance_sheet.dart';

/// Kullanıcının bilgilerini ve hesabına yapılabilecek işlemleri açar.
/// [onChanged], hesap değişince çağrılır.
void showUserSheet(
  BuildContext context, {
  required AppServices services,
  required AppState state,
  required ManagedUser user,
  required VoidCallback onChanged,
}) => unawaited(
  showAppSheet<void>(
    context,
    (_) => _UserSheet(
      services: services,
      state: state,
      user: user,
      onChanged: onChanged,
    ),
  ),
);

class _UserSheet extends StatefulWidget {
  const _UserSheet({
    required this.services,
    required this.state,
    required this.user,
    required this.onChanged,
  });

  final AppServices services;
  final AppState state;
  final ManagedUser user;
  final VoidCallback onChanged;

  @override
  State<_UserSheet> createState() => _UserSheetState();
}

class _UserSheetState extends State<_UserSheet> {
  late ManagedUser _user = widget.user;

  /// Son işlemin sonucu; yeni işlem başlayınca kalkar.
  String? _success;
  AppException? _error;

  /// Süren işlemin düğmesi.
  String? _running;

  /// Rolü ve askısı uygulamadan değişebilen hesap: kendi hesabı ve admin
  /// hesapları değildir.
  bool get _isManageable =>
      !_user.isAdmin && _user.id != widget.state.profile?.id;

  void _clearResult() => setState(() {
    _success = null;
    _error = null;
  });

  /// Onay alınca [call]'u çağırır. Başarılıysa pencere [result]'ı gösterir.
  Future<void> _run(
    String label, {
    required String question,
    String? detail,
    String? confirmLabel,
    required Future<void> Function() call,
    required ManagedUser result,
    required String success,
  }) async {
    _clearResult();
    final confirmed = await confirmAction(
      context,
      question: question,
      detail: detail,
      confirmLabel: confirmLabel ?? label,
    );
    if (!confirmed || !mounted) return;
    setState(() => _running = label);
    try {
      await call();
      _show(result, success: success);
    } on AppException catch (error) {
      await _fail(error);
    }
    if (mounted) setState(() => _running = null);
  }

  /// Değişen hesabı gösterir ve listeyi yeniler. Pencere bu arada kapanmış
  /// olabilir.
  void _show(ManagedUser user, {String? success}) {
    widget.onChanged();
    if (!mounted) return;
    setState(() {
      _user = user;
      _success = success;
    });
  }

  /// Hesap bu arada değiştiyse önce güncel bilgileri okur.
  Future<void> _fail(AppException error) async {
    var shown = error;
    if (error.code == AppErrorCode.stateChanged) {
      try {
        _show(await widget.services.admin.refreshUser(_user));
      } on AppException catch (refreshError) {
        shown = refreshError;
      }
    }
    if (mounted) setState(() => _error = shown);
  }

  void _adjustBalance() {
    _clearResult();
    unawaited(
      showAppSheet<void>(
        context,
        (_) => AdjustBalanceSheet(
          admin: widget.services.admin,
          state: widget.state,
          user: _user,
          onRefreshed: _show,
          onAdjusted: (balance) => _show(
            _user.copyWith(balance: balance),
            success: 'Kredi düzeltildi.',
          ),
        ),
      ),
    );
  }

  void _makeModerator() => _run(
    'Moderatör yap',
    question: '${_user.fullName} moderatör yapılsın mı?',
    call: () => widget.services.admin.setModerator(_user.id, true),
    result: _user.copyWith(roles: [..._user.roles, 'moderator']),
    success: 'Moderatör yapıldı.',
  );

  void _removeModerator() => _run(
    'Moderatörlüğü geri al',
    question: 'Moderatörlük geri alınsın mı?',
    confirmLabel: 'Geri al',
    call: () => widget.services.admin.setModerator(_user.id, false),
    result: _user.copyWith(
      roles: [
        for (final role in _user.roles)
          if (role != 'moderator') role,
      ],
    ),
    success: 'Moderatörlük geri alındı.',
  );

  void _suspend() => _run(
    'Askıya al',
    question: 'Kullanıcı askıya alınsın mı?',
    detail: suspensionText(_user.fullName),
    call: () => widget.services.admin.setSuspension(_user.id, true),
    result: _user.copyWith(suspended: true),
    success: 'Hesap askıya alındı.',
  );

  void _unsuspend() => _run(
    'Askıyı kaldır',
    question: 'Askı kaldırılsın mı?',
    call: () => widget.services.admin.setSuspension(_user.id, false),
    result: _user.copyWith(suspended: false),
    success: 'Askı kaldırıldı.',
  );

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.state.isAdmin;
    final balance = _user.balance;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        _header(isAdmin),
        Column(
          children: [
            if (balance != null) InfoRow('Bakiye', [creditText(balance)]),
            if (isAdmin) InfoRow('Rol', [_user.roleName]),
            InfoRow('Hesap', [_user.suspended ? 'Askıda' : 'Açık']),
          ],
        ),
        if (_success != null) SuccessText(_success!),
        if (_error != null) ErrorText(errorMessage(_error!)),
        _actions(isAdmin),
      ],
    );
  }

  Widget _header(bool isAdmin) {
    final secondary = AppText.secondary.copyWith(
      color: AppColors.textSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Semantics(
          header: true,
          child: Text(
            _user.fullName,
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        if (_user.email != null) Text(_user.email!, style: secondary),
        Text(
          '${_user.departmentName}, ${classYearText(_user.classYear)}',
          style: secondary,
        ),
        if (isAdmin) Text(_user.universityName, style: secondary),
      ],
    );
  }

  Widget _actions(bool isAdmin) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        if (isAdmin) _action('Kredi düzelt', _adjustBalance),
        if (isAdmin && _isManageable)
          _user.isModerator
              ? _action('Moderatörlüğü geri al', _removeModerator)
              : _action('Moderatör yap', _makeModerator),
        // Moderatör, bu arada moderatör olmuş bir hesabı yönetemez.
        if (_isManageable && (isAdmin || !_user.isModerator))
          _user.suspended
              ? _action('Askıyı kaldır', _unsuspend)
              : _action('Askıya al', _suspend),
      ],
    );
  }

  Widget _action(String label, VoidCallback onPressed) => SecondaryButton(
    label: label,
    loading: _running == label,
    onPressed: _running != null
        ? null
        : () {
            // Hızlı ikinci dokunuş ikinci pencere açmasın.
            if (ModalRoute.of(context)!.isCurrent) onPressed();
          },
  );
}
