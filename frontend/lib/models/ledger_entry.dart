/// Kredi hareketinin türü.
enum LedgerType {
  signupBonus('signup_bonus'),
  gameReward('game_reward'),
  streakBonus('streak_bonus'),
  escrowHold('escrow_hold'),
  escrowRelease('escrow_release'),
  escrowRefund('escrow_refund'),
  adminAdjust('admin_adjust');

  const LedgerType(this.code);

  /// Veritabanındaki adı.
  final String code;
}

/// Kredi defterinin bir satırı.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.createdAt,
    this.note,
    this.bookingId,
    this.relatedName,
    this.feeAmount = 0,
  });

  /// İlgili kaydın bilgileri ([relatedName], [feeAmount]) ayrı okunur.
  factory LedgerEntry.fromJson(
    Map<String, dynamic> json, {
    String? relatedName,
    int feeAmount = 0,
  }) => LedgerEntry(
    id: json['id'] as String,
    type: LedgerType.values.singleWhere((type) => type.code == json['type']),
    amount: json['amount'] as int,
    balanceAfter: json['balance_after'] as int,
    createdAt: DateTime.parse(json['created_at'] as String),
    note: json['note'] as String?,
    bookingId: json['ref_type'] == 'booking' ? json['ref_id'] as String : null,
    relatedName: relatedName,
    feeAmount: feeAmount,
  );

  final String id;
  final LedgerType type;

  /// Eklenen kredi artı, çıkan kredi eksidir.
  final int amount;

  /// Hareketten sonraki bakiye.
  final int balanceAfter;
  final DateTime createdAt;

  /// Serinin uzunluğu ya da adminin gerekçesi.
  final String? note;

  /// Hareketin bağlı olduğu rezervasyonun kimliği.
  final String? bookingId;

  /// Rezervasyonun ilan başlığı ya da oyunun adı; okunamadıysa boştur.
  final String? relatedName;

  /// Rezervasyon tamamlanınca yakılan kesinti.
  final int feeAmount;
}
