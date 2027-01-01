import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/report_group.dart';
import '../../services/app_exception.dart';
import '../../services/moderation_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/option_list.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_validation.dart';

/// Şikâyet penceresini açar. Sonucu [context]'in ekranında bildirir.
void showReportSheet(
  BuildContext context,
  ModerationService moderation,
  ReportTarget targetType,
  String targetId,
) {
  Future<void> submit(ReportReason reason, String details) async {
    var result = 'Şikâyetin alındı. Moderatör inceleyecek.';
    try {
      await moderation.createReport(targetType, targetId, reason, details);
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
      result = 'Bunu zaten şikâyet ettin.';
    }
    if (context.mounted) showMessage(context, result);
  }

  unawaited(showAppSheet<void>(context, (_) => _ReportSheet(onSubmit: submit)));
}

class _ReportSheet extends StatefulWidget {
  const _ReportSheet({required this.onSubmit});

  /// Şikâyeti gönderir. Hata verirse pencere açık kalır, vermezse kapanır.
  final Future<void> Function(ReportReason reason, String details) onSubmit;

  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final _details = TextEditingController();
  ReportReason? _reason;

  /// Ayrıntı alanının altındaki hata.
  String? _detailsError;
  AppException? _error;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  void _select(ReportReason reason) {
    if (_busy) return;
    setState(() {
      _reason = reason;
      _detailsError = null;
    });
  }

  Future<void> _submit() async {
    final reason = _reason!;
    final details = trimAsciiSpace(_details.text);
    final isMissing = reason == ReportReason.other && details.isEmpty;
    setState(() {
      _detailsError = isMissing ? 'Ne olduğunu yaz.' : null;
      _error = null;
      _busy = !isMissing;
    });
    if (isMissing) return;
    try {
      await widget.onSubmit(reason, details);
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
            'Şikâyet et',
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        OptionList<ReportReason>(
          title: 'Neden?',
          options: [
            for (final reason in ReportReason.values)
              ListOption(
                value: reason,
                label: reason.label,
                description: reason == ReportReason.academicDishonesty
                    ? 'Ör. sınavda yardım istemek'
                    : null,
              ),
          ],
          value: _reason,
          onChanged: _select,
        ),
        AppInput(
          label: _reason == ReportReason.other
              ? 'Ayrıntı'
              : 'Ayrıntı (isteğe bağlı)',
          controller: _details,
          hint: 'Moderatöre yardımcı olacak bilgiyi yaz.',
          maxLength: 500,
          maxLines: 3,
          enabled: !_busy,
          error: _detailsError,
        ),
        if (_error != null) ErrorText(errorMessage(_error!)),
        PrimaryButton(
          label: 'Gönder',
          loading: _busy,
          onPressed: _reason == null ? null : _submit,
        ),
      ],
    );
  }
}
