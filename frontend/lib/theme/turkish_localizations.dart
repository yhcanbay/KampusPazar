import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// `MaterialApp.localizationsDelegates` için Türkçe metin kaynakları.
const turkishLocalizationsDelegates = <LocalizationsDelegate<Object>>[
  _TurkishMaterialDelegate(),
  _TurkishCupertinoDelegate(),
];

/// Flutter'ın kendiliğinden gösterdiği ya da ekran okuyucuya söylediği metinler.
class TurkishMaterialLocalizations extends DefaultMaterialLocalizations {
  const TurkishMaterialLocalizations();

  @override
  String get backButtonTooltip => 'Geri';

  @override
  String get closeButtonTooltip => 'Kapat';

  @override
  String get moreButtonTooltip => 'Diğer';

  @override
  String get cutButtonLabel => 'Kes';

  @override
  String get copyButtonLabel => 'Kopyala';

  @override
  String get shareButtonLabel => 'Paylaş';

  @override
  String get pasteButtonLabel => 'Yapıştır';

  @override
  String get selectAllButtonLabel => 'Tümünü seç';

  @override
  String tabLabel({required int tabIndex, required int tabCount}) =>
      'Sekme $tabIndex / $tabCount';

  @override
  String get refreshIndicatorSemanticLabel => 'Yenile';

  @override
  String get dialogLabel => 'Pencere';

  @override
  String get bottomSheetLabel => 'Pencere';

  @override
  String get scrimLabel => 'Arka plan';

  @override
  String scrimOnTapHint(String modalRouteContentName) => 'Pencereyi kapat';

  @override
  String get modalBarrierDismissLabel => 'Kapat';
}

class _TurkishMaterialDelegate
    extends LocalizationsDelegate<MaterialLocalizations> {
  const _TurkishMaterialDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tr';

  @override
  Future<MaterialLocalizations> load(Locale locale) =>
      SynchronousFuture(const TurkishMaterialLocalizations());

  @override
  bool shouldReload(_TurkishMaterialDelegate old) => false;
}

/// Uygulama Cupertino bileşeni göstermez. Bu sınıf olmazsa Flutter, `tr_TR`
/// dilinin desteklenmediğini hata olarak bildirir.
class _TurkishCupertinoDelegate
    extends LocalizationsDelegate<CupertinoLocalizations> {
  const _TurkishCupertinoDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'tr';

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture(const DefaultCupertinoLocalizations());

  @override
  bool shouldReload(_TurkishCupertinoDelegate old) => false;
}
