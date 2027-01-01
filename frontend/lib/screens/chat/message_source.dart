import '../../models/message.dart';

/// Mesaj listesinin gösterdiği mesajlar.
abstract interface class MessageSource {
  /// Eskiden yeniye; en az bir mesaj bulunur.
  List<Message> get items;

  bool get isLoadingOlder;

  /// Önceki mesajlar yüklenemedi mi?
  bool get olderFailed;

  /// Önceki mesajları listenin başına ekler; yoksa bir şey yapmaz.
  Future<void> loadOlder();
}
