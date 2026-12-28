import 'app_select.dart';

/// Kayıt ve profil düzenleme formlarındaki sınıf seçenekleri.
final classYearOptions = [
  for (var year = 1; year <= 6; year++)
    SelectOption(value: year, label: classYearText(year)),
];

/// "3. sınıf"; 6 için "Yüksek lisans / diğer".
String classYearText(int year) =>
    year == 6 ? 'Yüksek lisans / diğer' : '$year. sınıf';
