/// Mesajın türü; adları veritabanındaki `message_kind` ile aynıdır.
enum MessageKind {
  text,

  /// Rezervasyon olayının kartı.
  system,
}

/// Gönderilen mesajın durumu; yalnız istemcidedir.
enum MessageSendState { sending, sent, failed }

/// Sohbetteki bir mesaj.
class Message implements Comparable<Message> {
  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.kind,
    required this.body,
    required this.bookingId,
    required this.listingTitle,
    required this.createdAt,
    this.deletedAt,
    this.removedAt,
    this.senderName,
    this.sendState = MessageSendState.sent,
  });

  /// [columns] ile okunan satır ya da canlı yayından gelen satır. Yayında
  /// ilanın başlığı bulunmaz.
  factory Message.fromJson(Map<String, dynamic> json) {
    final booking = json['booking'] as Map<String, dynamic>?;
    final listing = booking?['listing'] as Map<String, dynamic>?;
    return Message(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String?,
      kind: MessageKind.values.byName(json['kind'] as String),
      body: json['body'] as String?,
      bookingId: json['booking_id'] as String?,
      listingTitle: listing?['title'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      deletedAt: _date(json['deleted_at']),
      removedAt: _date(json['removed_at']),
    );
  }

  /// İtiraz incelemesinde gelen satır: silinen ve kaldırılan metin de doludur,
  /// sohbetin ve rezervasyonun kimliği gelmez.
  factory Message.fromDispute(Map<String, dynamic> json) => Message(
    id: json['id'] as String,
    conversationId: '',
    senderId: json['sender_id'] as String?,
    senderName: json['sender_name'] as String?,
    kind: MessageKind.values.byName(json['kind'] as String),
    body: json['body'] as String?,
    bookingId: null,
    listingTitle: json['listing_title'] as String?,
    createdAt: DateTime.parse(json['created_at'] as String),
    deletedAt: _date(json['deleted_at']),
    removedAt: _date(json['removed_at']),
  );

  static const columns =
      'id, conversation_id, sender_id, kind, body, booking_id, created_at, '
      'deleted_at, removed_at, booking:bookings(listing:listings(title))';

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  final String id;
  final String conversationId;

  /// Sistem mesajında boştur.
  final String? senderId;

  /// Yazanın adı; yalnız itiraz incelemesinde gelir.
  final String? senderName;
  final MessageKind kind;

  /// Silinen ve kaldırılan mesajda, itiraz incelemesi dışında boştur.
  final String? body;

  /// Sistem mesajının rezervasyonu ve ilanının başlığı.
  final String? bookingId;
  final String? listingTitle;
  final DateTime createdAt;

  /// Yazan sildiyse dolu.
  final DateTime? deletedAt;

  /// Moderatör kaldırdıysa dolu.
  final DateTime? removedAt;
  final MessageSendState sendState;

  /// Metni duruyor mu? Silinen ya da kaldırılan mesajda `false`.
  bool get hasText => deletedAt == null && removedAt == null;

  /// Eskiden yeniye; aynı anda yazılanları kimlikleri sıralar.
  @override
  int compareTo(Message other) {
    final order = createdAt.compareTo(other.createdAt);
    return order != 0 ? order : id.compareTo(other.id);
  }

  Message withSendState(MessageSendState sendState) =>
      _copy(sendState: sendState);

  /// Yazanın sildiği hâli.
  Message deleted(DateTime at) => Message(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    kind: kind,
    body: null,
    bookingId: bookingId,
    listingTitle: listingTitle,
    createdAt: createdAt,
    deletedAt: at,
    removedAt: removedAt,
  );

  /// Sunucudan sonradan gelen [other] ile yenilenmiş hâli. Silinen ya da
  /// kaldırılan mesaj, geç gelen eski bir hâlle geri dönmez.
  Message updatedWith(Message other) {
    if (removedAt != null && other.removedAt == null) return this;
    if (!hasText && other.hasText) return this;
    return other._copy(listingTitle: other.listingTitle ?? listingTitle);
  }

  Message _copy({String? listingTitle, MessageSendState? sendState}) => Message(
    id: id,
    conversationId: conversationId,
    senderId: senderId,
    kind: kind,
    body: body,
    bookingId: bookingId,
    listingTitle: listingTitle ?? this.listingTitle,
    createdAt: createdAt,
    deletedAt: deletedAt,
    removedAt: removedAt,
    sendState: sendState ?? this.sendState,
  );
}
