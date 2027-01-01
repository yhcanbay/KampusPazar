/// Gönderilen, ama sonucu henüz bilinmeyen kredi düzeltmesi. Yeniden denenince
/// aynen gönderilir.
class PendingAdjustment {
  const PendingAdjustment({
    required this.userId,
    required this.requestId,
    required this.amount,
    required this.note,
  });

  /// Kredisi düzeltilen kullanıcı.
  final String userId;

  /// İşlem anahtarı; sunucu aynı anahtarlı düzeltmeyi bir kez uygular.
  final String requestId;

  /// Kredi çıkarılıyorsa eksidir.
  final int amount;
  final String note;
}
