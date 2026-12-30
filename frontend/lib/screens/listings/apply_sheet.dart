import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../services/app_exception.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/format.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_validation.dart';

/// Başvuru penceresinin içeriği.
class ApplySheet extends StatefulWidget {
  const ApplySheet({
    super.key,
    required this.state,
    required this.listing,
    required this.feePercent,
    required this.onApply,
  });

  final AppState state;
  final Listing listing;

  /// Tamamlanan işten yapılan kesintinin yüzdesi.
  final int feePercent;

  /// Başvuruyu gönderir. Hata verirse pencere açık kalır, vermezse kapanır.
  final Future<void> Function(String note) onApply;

  @override
  State<ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<ApplySheet> {
  final _note = TextEditingController();
  AppException? _error;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// İlanın kredisi bakiyeden fazla mı? Başvuran yalnız teklifte öder.
  bool _isShort(int? balance) =>
      widget.listing.type == ListingType.offer &&
      balance != null &&
      balance < widget.listing.price;

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await widget.onApply(trimAsciiSpace(_note.text));
      // Gönderirken elle kapatılan pencere, altındaki ekranı da kapatmasın.
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } on AppException catch (error) {
      if (error.code == AppErrorCode.insufficientBalance) {
        await widget.state.refreshBalance();
      }
      if (!mounted) return;
      setState(() {
        // Güncel bakiye yetmiyorsa bunu bakiye satırı söyler.
        _error = _isShort(widget.state.balance) ? null : error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = AppText.body.copyWith(color: AppColors.text);
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final listing = widget.listing;
        final balance = widget.state.balance;
        final isShort = _isShort(balance);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSheet.sectionGap,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Başvur: ${listing.title}',
                style: AppText.item.copyWith(color: AppColors.primary),
              ),
            ),
            ...switch (listing.type) {
              ListingType.request => [Text(_earningText(), style: body)],
              ListingType.offer => [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Bakiyenden '),
                      TextSpan(
                        text: creditText(listing.price),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const TextSpan(
                        text:
                            ' ayrılır ve iş bitene kadar emanette bekler. '
                            'Başvurun kabul edilmezse geri döner.',
                      ),
                    ],
                  ),
                  style: body,
                ),
                if (isShort)
                  ErrorText(
                    'Bakiyen yetmiyor. ${creditText(balance!)}n var, '
                    '${creditText(listing.price)} gerekiyor.',
                  )
                else if (balance != null)
                  Text(
                    'Başvurudan sonra bakiyen: '
                    '${creditText(balance - listing.price)}',
                    style: body,
                  ),
              ],
            },
            AppInput(
              label: 'Not (isteğe bağlı)',
              controller: _note,
              maxLength: 500,
              maxLines: 3,
              enabled: !_busy,
            ),
            if (_error != null) ErrorText(errorMessage(_error!)),
            PrimaryButton(
              label: listing.type == ListingType.offer
                  ? 'Başvur, ${creditText(listing.price)}'
                  : 'Başvur',
              loading: _busy,
              onPressed: isShort ? null : _submit,
            ),
          ],
        );
      },
    );
  }

  String _earningText() {
    final price = widget.listing.price;
    final fee = price * widget.feePercent ~/ 100;
    return 'Kabul edilirsen ve iş tamamlanırsa ${creditText(price - fee)} '
        'alırsın (${creditText(price)}, %${widget.feePercent} kesinti).';
  }
}
