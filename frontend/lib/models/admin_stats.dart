/// Sistemin genel durumu. Tutarlar kredidir; hepsi aynı anda okunmuştur.
class AdminStats {
  const AdminStats({
    required this.userCount,
    required this.activeListingCount,
    required this.completedBookingCount,
    required this.openReportCount,
    required this.circulating,
    required this.held,
    required this.minted,
    required this.burned,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) => AdminStats(
    userCount: json['user_count'] as int,
    activeListingCount: json['active_listing_count'] as int,
    completedBookingCount: json['completed_booking_count'] as int,
    openReportCount: json['open_report_count'] as int,
    circulating: json['circulating'] as int,
    held: json['held'] as int,
    minted: json['minted'] as int,
    burned: json['burned'] as int,
  );

  final int userCount;
  final int activeListingCount;
  final int completedBookingCount;
  final int openReportCount;

  /// Kullanıcıların bakiyelerinin toplamı.
  final int circulating;

  /// Emanette tutulan kredi.
  final int held;

  final int minted;
  final int burned;

  /// Var olan kredi: dolaşan ve emanetteki.
  int get existing => circulating + held;

  /// Defterlere göre var olması gereken kredi.
  int get expected => minted - burned;

  /// 0 ise krediler eşittir.
  int get difference => existing - expected;
}
