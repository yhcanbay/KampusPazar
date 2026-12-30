import 'package:flutter/material.dart';

import '../../services/app_exception.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/text_validation.dart';

/// Değerlendirme penceresinin içeriği.
class ReviewSheet extends StatefulWidget {
  const ReviewSheet({
    super.key,
    this.result,
    required this.name,
    required this.onSubmit,
  });

  /// Pencereyi kendiliğinden açan işlemin sonucu; sorunun üstünde yazar.
  final String? result;

  /// Değerlendirilen kişinin adı.
  final String name;

  /// Değerlendirmeyi gönderir. Hata verirse pencere açık kalır, vermezse
  /// kapanır.
  final Future<void> Function(int rating, String comment) onSubmit;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  final _comment = TextEditingController();

  /// Seçilen yıldız sayısı; seçilmediyse 0.
  int _rating = 0;
  AppException? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await widget.onSubmit(_rating, trimAsciiSpace(_comment.text));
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
        if (widget.result case final result?)
          Text(result, style: AppText.body.copyWith(color: AppColors.text)),
        Semantics(
          header: true,
          child: Text(
            '${widget.name} ile deneyimin nasıldı?',
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        Row(
          children: [
            for (var rating = 1; rating <= 5; rating++)
              _Star(
                rating: rating,
                filled: rating <= _rating,
                selected: rating == _rating,
                onPressed: _busy
                    ? null
                    : () => setState(() => _rating = rating),
              ),
          ],
        ),
        AppInput(
          label: 'Yorum (isteğe bağlı)',
          controller: _comment,
          maxLength: 500,
          maxLines: 3,
          enabled: !_busy,
        ),
        if (_error != null) ErrorText(errorMessage(_error!)),
        Row(
          spacing: AppSheet.actionGap,
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Sonra',
                onPressed: _busy ? null : () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: PrimaryButton(
                label: 'Gönder',
                loading: _busy,
                onPressed: _rating == 0 ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Star extends StatelessWidget {
  const _Star({
    required this.rating,
    required this.filled,
    required this.selected,
    required this.onPressed,
  });

  static const double _iconSize = 38;

  final int rating;
  final bool filled;

  /// Verilen puan bu yıldız mı? Ekran okuyucu söyler.
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    // Adı ve seçili olduğu birlikte okunur.
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        selected: selected,
        child: IconButton(
          onPressed: onPressed,
          tooltip: '$rating yıldız',
          iconSize: _iconSize,
          padding: const EdgeInsets.all((AppSize.touch - _iconSize) / 2),
          icon: Icon(
            filled ? Icons.star : Icons.star_border,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
