import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/managed_user.dart';
import '../../models/pending_adjustment.dart';
import '../../services/admin_service.dart';
import '../../services/app_exception.dart';
import '../../services/uuid.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/format.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/text_validation.dart';
import '../listings/listing_fields.dart';

enum _Stage {
  /// Telefondaki bekleyen kayıt okunuyor ya da okunamadı.
  reading,

  /// Bekleyen düzeltmenin sonucu sunucuya soruluyor.
  checking,

  /// Gönderilen düzeltmenin sonucu bilinmiyor; yalnız aynısı gönderilebilir.
  uncertain,

  /// Yeni düzeltme yazılıyor.
  editing,
}

/// Kredi düzeltme penceresinin içeriği. Yalnız admin açar.
///
/// Düzeltme gönderilmeden önce telefona yazılır ve kesin sonuç gelene kadar
/// orada kalır; aynı düzeltme yanlışlıkla iki kez yapılmaz.
class AdjustBalanceSheet extends StatefulWidget {
  const AdjustBalanceSheet({
    super.key,
    required this.admin,
    required this.state,
    required this.user,
    required this.onRefreshed,
    required this.onAdjusted,
  });

  final AdminService admin;
  final AppState state;
  final ManagedUser user;

  /// Ret üzerine yeniden okunan hesabı bildirir.
  final ValueChanged<ManagedUser> onRefreshed;

  /// Uygulanan düzeltmeden sonraki bakiyeyi bildirir. Pencere, yanıt gelmeden
  /// kapatıldıysa da çağrılır.
  final ValueChanged<int> onAdjusted;

  @override
  State<AdjustBalanceSheet> createState() => _AdjustBalanceSheetState();
}

class _AdjustBalanceSheetState extends State<AdjustBalanceSheet> {
  static const _maxBalance = 2147483647;

  final _amount = TextEditingController();
  final _note = TextEditingController();
  late int _balance = widget.user.balance!;
  bool _isAdding = true;

  /// Yazılan düzeltmenin işlem anahtarı.
  String _requestId = newUuid();

  /// Sonucu beklenen düzeltme.
  PendingAdjustment? _pending;
  _Stage _stage = _Stage.reading;
  bool _isSending = false;

  String? _amountError;
  String? _noteError;
  AppException? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_readPending());
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _readPending() async {
    try {
      final pending = await widget.state.pendingAdjustment(widget.user.id);
      if (!mounted) return;
      if (pending == null) {
        setState(() => _stage = _Stage.editing);
        return;
      }
      setState(() {
        _pending = pending;
        _isAdding = pending.amount > 0;
        _amount.text = '${pending.amount.abs()}';
        _note.text = pending.note;
        _stage = _Stage.checking;
      });
      await _check(pending);
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _retryReading() {
    setState(() => _error = null);
    unawaited(_readPending());
  }

  /// Bekleyen düzeltmenin deftere yazılıp yazılmadığını sorar.
  Future<void> _check(PendingAdjustment adjustment) async {
    int? balance;
    try {
      balance = await widget.admin.getAdjustmentStatus(
        adjustment.requestId,
        adjustment.userId,
      );
    } on AppException catch (error) {
      if (error.code == AppErrorCode.stateChanged) {
        return _reject(adjustment, error);
      }
    }
    if (balance != null) return _complete(adjustment, balance);
    if (mounted) setState(() => _stage = _Stage.uncertain);
  }

  Future<void> _save() async {
    final amount = readWholeNumber(_amount.text);
    final note = trimAsciiSpace(_note.text);
    final amountError = _validate(amount);
    final isValid = amountError == null && note.isNotEmpty;
    setState(() {
      _amountError = amountError;
      _noteError = note.isEmpty ? 'Gerekçe yaz.' : null;
      _error = null;
      _isSending = isValid;
    });
    if (!isValid) return;

    final adjustment = PendingAdjustment(
      userId: widget.user.id,
      requestId: _requestId,
      amount: _isAdding ? amount! : -amount!,
      note: note,
    );
    try {
      await widget.state.savePendingAdjustment(adjustment);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isSending = false;
      });
      return;
    }
    await _send(adjustment, isRetry: false);
  }

  void _resend() {
    setState(() => _isSending = true);
    unawaited(_send(_pending!, isRetry: true));
  }

  /// Düzeltmeyi gönderir. Pencere bu arada kapansa da sonuç işlenir.
  Future<void> _send(
    PendingAdjustment adjustment, {
    required bool isRetry,
  }) async {
    final int balance;
    try {
      balance = await widget.admin.adjustBalance(
        adjustment.userId,
        adjustment.amount,
        adjustment.note,
        adjustment.requestId,
      );
    } on AppException catch (error) {
      if (!_isUncertain(error.code, isRetry: isRetry)) {
        return _reject(adjustment, error);
      }
      if (!mounted) return;
      setState(() {
        _pending = adjustment;
        _stage = _Stage.uncertain;
        _isSending = false;
      });
      return;
    }
    await _complete(adjustment, balance);
  }

  /// Bu hatadan sonra düzeltme yapılmış olabilir mi? Yetki reddi, daha önce
  /// gönderilmiş düzeltmenin sonucunu söylemez.
  static bool _isUncertain(AppErrorCode code, {required bool isRetry}) =>
      switch (code) {
        AppErrorCode.network || AppErrorCode.unexpected => true,
        AppErrorCode.forbidden || AppErrorCode.accountSuspended => isRetry,
        _ => false,
      };

  Future<void> _complete(PendingAdjustment adjustment, int balance) async {
    await widget.state.removePendingAdjustment(adjustment);
    if (adjustment.userId == widget.state.profile?.id) {
      unawaited(widget.state.refreshBalance());
    }
    widget.onAdjusted(balance);
    // Yanıt beklenirken elle kapatılan pencere, altındakini de kapatmasın.
    if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
  }

  /// Kesin ret: bekleyen kayıt silinir, yeni düzeltme yazılabilir.
  Future<void> _reject(PendingAdjustment adjustment, AppException error) async {
    await widget.state.removePendingAdjustment(adjustment);
    final isShort = error.code == AppErrorCode.insufficientBalance;
    AppException? shown = error;
    if (isShort || error.code == AppErrorCode.stateChanged) {
      try {
        final user = await widget.admin.refreshUser(widget.user);
        widget.onRefreshed(user);
        _balance = user.balance!;
        // Yetmeyen bakiyeyi Kredi alanının hatası söyler.
        if (isShort) shown = null;
      } on AppException catch (refreshError) {
        shown = refreshError;
      }
    }
    if (!mounted) return;
    setState(() {
      _requestId = newUuid();
      _pending = null;
      _stage = _Stage.editing;
      _isSending = false;
      _amountError = isShort && shown == null ? _shortText : null;
      _error = shown;
    });
  }

  String get _shortText =>
      'Bakiyesi ${creditText(_balance)}; daha fazlası çıkarılamaz.';

  /// Kredi alanının hatası; tutar uygunsa `null`.
  String? _validate(int? amount) {
    if (amount == null || amount < 1) {
      return '1 ya da daha büyük bir tam sayı yaz.';
    }
    if (!_isAdding) return amount > _balance ? _shortText : null;
    return amount > _maxBalance - _balance
        ? errorMessage(const AppException(AppErrorCode.creditLimitExceeded))
        : null;
  }

  /// Kredi alanının altındaki sonuç; yazılan tutar uygunsa görünür.
  String? get _preview {
    final amount = readWholeNumber(_amount.text);
    if (_stage != _Stage.editing || _validate(amount) != null) return null;
    final result = _isAdding ? _balance + amount! : _balance - amount!;
    return 'Bakiyesi ${creditText(_balance)}den ${creditText(result)}ye '
        '${_isAdding ? 'çıkar' : 'iner'}.';
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _stage == _Stage.editing;
    final canEdit = isEditing && !_isSending;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Kredi düzelt: ${widget.user.fullName}',
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        AppSegment<bool>(
          options: const [
            SelectOption(value: true, label: 'Ekle'),
            SelectOption(value: false, label: 'Çıkar'),
          ],
          value: _isAdding,
          enabled: canEdit,
          onChanged: (value) => setState(() {
            _isAdding = value;
            _amountError = null;
          }),
        ),
        AppInput(
          label: 'Kredi',
          controller: _amount,
          helper: _preview,
          error: _amountError,
          enabled: canEdit,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _amountError = null),
        ),
        AppInput(
          label: 'Gerekçe',
          controller: _note,
          helper: 'Kullanıcı kredi hareketlerinde görür.',
          error: _noteError,
          maxLength: 200,
          maxLines: 3,
          enabled: canEdit,
        ),
        ?_statusLine(),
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
                  label: isEditing ? 'Kaydet' : 'Tekrar dene',
                  loading: _isSending,
                  onPressed: switch (_stage) {
                    _Stage.editing => _save,
                    _Stage.uncertain => _resend,
                    _Stage.reading when _error != null => _retryReading,
                    _Stage.reading || _Stage.checking => null,
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Düğmelerin üstünde, bekleyen düzeltmenin durumu ya da hata.
  Widget? _statusLine() {
    if (_error != null) return ErrorText(errorMessage(_error!));
    return switch (_stage) {
      _Stage.checking => Semantics(
        liveRegion: true,
        child: Text(
          'Düzeltme denetleniyor.',
          style: AppText.note.copyWith(color: AppColors.textSecondary),
        ),
      ),
      _Stage.uncertain when !_isSending => const ErrorText(
        'Önceki düzeltmenin sonucu doğrulanamadı.',
      ),
      _ => null,
    };
  }
}
