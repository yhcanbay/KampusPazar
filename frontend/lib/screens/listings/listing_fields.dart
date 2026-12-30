import '../../models/category.dart';
import '../../models/listing.dart';
import '../../services/app_exception.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_select.dart';
import '../../widgets/text_validation.dart';

/// Kategori seçenekleri: ana kategoriler ve altlarında girintili alt
/// kategorileri.
List<SelectOption<String>> categoryOptions(List<Category> categories) => [
  for (final parent in categories)
    if (parent.parentId == null) ...[
      SelectOption(value: parent.id, label: parent.name),
      for (final child in categories)
        if (child.parentId == parent.id)
          SelectOption(
            value: child.id,
            label: child.name,
            selectedLabel: child.pathIn(categories),
            indent: true,
          ),
    ],
];

/// Kredi alanına yazılan tutar. Geçersizse [price] boştur ve [error], alanın
/// altında gösterilir.
({int? price, String? error}) readPrice(String text) {
  const notWhole = 'Kredi 1 ya da daha büyük bir tam sayı olmalı.';
  final price = readWholeNumber(text);
  if (price == null || price < 1) return (price: null, error: notWhole);
  if (price > Listing.maxPrice) {
    return (
      price: null,
      error: errorMessage(const AppException(AppErrorCode.creditLimitExceeded)),
    );
  }
  return (price: price, error: null);
}

/// Yalnız rakamlardan oluşan metnin değeri. `int`'e sığmayan sayı, en büyük
/// `int` sayılır.
int? readWholeNumber(String text) {
  final digits = trimAsciiSpace(text);
  if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
  return int.tryParse(digits) ?? 0x7fffffffffffffff;
}

/// "3 kişi, 1 yer dolu"
String capacityText(Listing listing, int activeCount) =>
    '${listing.capacity} kişi, $activeCount yer dolu';
