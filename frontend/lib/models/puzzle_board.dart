/// Bir bulmacanın oynanan tahtası; ortak oyun ekranının bildiği kadarı.
abstract interface class PuzzleBoard {
  /// Kullanıcı tahtaya bir şey koydu.
  bool get isStarted;

  /// Tahta tamamlandı, hatasız ve çözüm olarak gönderilebilir.
  bool get canSubmit;

  /// Sunucunun beklediği biçimde çözüm.
  List<int> get solution;

  /// Telefonda saklanan biçimi.
  Map<String, Object?> toJson();
}
