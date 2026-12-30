import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/listing.dart';
import '../../models/university.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/text_validation.dart';
import 'listing_fields.dart';

/// Filtre penceresini açar. Kullanıcı [Uygula]'ya basmadan kapatırsa `null`
/// döner.
Future<ListingFilter?> showFilterSheet(
  BuildContext context, {
  required ListingFilter filter,
  required List<Category> categories,
  required List<University> universities,
}) => showAppSheet<ListingFilter>(
  context,
  (_) => _FilterSheet(
    filter: filter,
    categories: categories,
    universities: universities,
  ),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.filter,
    required this.categories,
    required this.universities,
  });

  final ListingFilter filter;
  final List<Category> categories;
  final List<University> universities;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _categoryId = widget.filter.categoryId;
  late DeliveryMode? _deliveryMode = widget.filter.deliveryMode;
  late String? _universityId = widget.filter.universityId;
  late final _minPrice = TextEditingController(
    text: widget.filter.minPrice?.toString(),
  );
  late final _maxPrice = TextEditingController(
    text: widget.filter.maxPrice?.toString(),
  );
  String? _minPriceError;
  String? _maxPriceError;

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    _categoryId = null;
    _deliveryMode = null;
    _universityId = null;
    _minPrice.clear();
    _maxPrice.clear();
    _minPriceError = null;
    _maxPriceError = null;
  });

  void _apply() {
    final min = _readOptionalPrice(_minPrice.text);
    final max = _readOptionalPrice(_maxPrice.text);
    final reversed =
        min.price != null && max.price != null && min.price! > max.price!;
    setState(() {
      _minPriceError = reversed
          ? 'En az kredi, en çok krediden büyük olamaz.'
          : min.error;
      _maxPriceError = max.error;
    });
    if (_minPriceError != null || _maxPriceError != null) return;

    Navigator.pop(
      context,
      ListingFilter(
        categoryId: _categoryId,
        deliveryMode: _deliveryMode,
        universityId: _universityId,
        minPrice: min.price,
        maxPrice: max.price,
      ),
    );
  }

  /// Boş kredi alanı süzmez.
  ({int? price, String? error}) _readOptionalPrice(String text) =>
      trimAsciiSpace(text).isEmpty
      ? (price: null, error: null)
      : readPrice(text);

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
            'Filtrele',
            style: AppText.item.copyWith(color: AppColors.primary),
          ),
        ),
        AppSelect<String?>(
          label: 'Kategori',
          options: [
            const SelectOption(value: null, label: 'Bütün kategoriler'),
            ...categoryOptions(widget.categories),
          ],
          value: _categoryId,
          onChanged: (id) => setState(() => _categoryId = id),
        ),
        AppSegment<DeliveryMode?>(
          label: 'Yapılış şekli',
          options: [
            const SelectOption(value: null, label: 'Hepsi'),
            for (final mode in [DeliveryMode.online, DeliveryMode.inPerson])
              SelectOption(value: mode, label: mode.label),
          ],
          value: _deliveryMode,
          onChanged: (mode) => setState(() => _deliveryMode = mode),
        ),
        AppSelect<String?>(
          label: 'Üniversite',
          options: [
            const SelectOption(value: null, label: 'Bütün üniversiteler'),
            for (final university in widget.universities)
              SelectOption(value: university.id, label: university.name),
          ],
          value: _universityId,
          onChanged: (id) => setState(() => _universityId = id),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: AppInput(
                label: 'En az kredi',
                controller: _minPrice,
                error: _minPriceError,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
              ),
            ),
            Expanded(
              child: AppInput(
                label: 'En çok kredi',
                controller: _maxPrice,
                error: _maxPriceError,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
              ),
            ),
          ],
        ),
        Row(
          spacing: AppSheet.actionGap,
          children: [
            Expanded(
              child: SecondaryButton(label: 'Temizle', onPressed: _clear),
            ),
            Expanded(
              child: PrimaryButton(label: 'Uygula', onPressed: _apply),
            ),
          ],
        ),
      ],
    );
  }
}
