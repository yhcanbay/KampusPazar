import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../services/app_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/format.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_validation.dart';

/// İtiraz penceresinin içeriği.
class DisputeSheet extends StatefulWidget {
  const DisputeSheet({
    super.key,
    required this.booking,
    required this.onSubmit,
  });

  final Booking booking;

  /// İtirazı gönderir. Hata verirse pencere açık kalır, vermezse kapanır.
  final Future<void> Function(String reason) onSubmit;

  @override
  State<DisputeSheet> createState() => _DisputeSheetState();
}

class _DisputeSheetState extends State<DisputeSheet> {
  final _reason = TextEditingController();

  /// Neden alanının altındaki hata.
  String? _reasonError;
  AppException? _error;
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = trimAsciiSpace(_reason.text);
    setState(() {
      _reasonError = reason.isEmpty ? 'Ne olduğunu yaz.' : null;
      _error = null;
      _busy = reason.isNotEmpty;
    });
    if (reason.isEmpty) return;
    try {
      await widget.onSubmit(reason);
      // Gönderirken elle kapatılan pencere, altındaki ekranı da kapatmasın.
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } on AppException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSheet.sectionGap,
      children: [
        Semantics(
          header: true,
          child: Text(
            'İtiraz et',
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text:
                    'Karar verilene kadar ${creditText(widget.booking.price)} '
                    'emanette kalır. Kararı veren moderatör, ',
              ),
              const TextSpan(
                text: 'bu kişiyle sohbetinin tamamını okuyabilir.',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: AppText.body.copyWith(color: AppColors.text),
        ),
        AppInput(
          label: 'Ne oldu?',
          controller: _reason,
          maxLength: 500,
          maxLines: 3,
          enabled: !_busy,
          error: _reasonError,
        ),
        if (_error != null) ErrorText(errorMessage(_error!)),
        PrimaryButton(
          label: 'İtirazı gönder',
          loading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
