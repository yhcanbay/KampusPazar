/// Boşluklar.
abstract final class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
}

/// Köşe yuvarlaklığı.
abstract final class AppRadius {
  static const double sm = 5;
}

/// Ölçüler.
abstract final class AppSize {
  /// Kareli kâğıdın kare kenarı.
  static const double grid = 20;

  /// Kenar notu sütununun genişliği; kenar çizgisi sütunun içinde, sağdadır.
  static const double marginColumn = 72;
  static const double marginLine = 2;

  /// Kredi dairesinin çapı ve çizgisi.
  static const double credit = 38;
  static const double creditLine = 2;

  /// Alt menü simgesi.
  static const double navIcon = 24;

  /// Diğer simgeler ve boş durum simgesi.
  static const double icon = 24;
  static const double emptyIcon = 48;

  /// İnce çizgi: çerçeveler, ayraçlar, kareli zemin.
  static const double line = 1;

  /// En küçük dokunma alanı.
  static const double touch = 48;
}
