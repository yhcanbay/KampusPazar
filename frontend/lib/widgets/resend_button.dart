import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_exception.dart';
import 'app_message.dart';
import 'secondary_button.dart';

/// [Tekrar gönder]: kodu yeniden gönderir, sonra 60 saniye pasif kalır ve geri
/// sayar. Kod gönderilemezse geri sayım başlamaz.
class ResendButton extends StatefulWidget {
  const ResendButton({
    super.key,
    required this.onResend,
    required this.startsCounting,
    this.enabled = true,
  });

  final Future<void> Function() onResend;

  /// Kod az önce gönderildiyse geri sayım hemen başlar.
  final bool startsCounting;
  final bool enabled;

  @override
  State<ResendButton> createState() => _ResendButtonState();
}

class _ResendButtonState extends State<ResendButton> {
  static const _waitSeconds = 60;

  Timer? _timer;

  /// Kalan süre; 0 ise düğme kullanılabilir.
  int _remaining = 0;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.startsCounting) _startCounting();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCounting() {
    _remaining = _waitSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _remaining--);
      if (_remaining == 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    setState(() => _sending = true);
    try {
      await widget.onResend();
      if (!mounted) return;
      setState(_startCounting);
      showMessage(context, 'Yeni kod gönderildi.');
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final counting = _remaining > 0;
    return SecondaryButton(
      // İlk saniyede 59 yazar, 60. saniyenin sonunda düğme açılır.
      label: counting ? 'Tekrar gönder (${_remaining - 1})' : 'Tekrar gönder',
      loading: _sending,
      onPressed: widget.enabled && !counting ? _resend : null,
    );
  }
}
