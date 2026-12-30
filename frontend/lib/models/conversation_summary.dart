import 'message.dart';

/// Sohbet listesinin bir satırı.
class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.otherUserId,
    required this.otherName,
    required this.lastMessageAt,
    required this.lastMessageKind,
    required this.lastMessageBody,
    required this.lastMessageMine,
    required this.lastMessageState,
    required this.unreadCount,
  });

  /// `get_conversations` satırı; [userId] oturumdaki kullanıcıdır.
  factory ConversationSummary.fromJson(
    Map<String, dynamic> json,
    String userId,
  ) {
    final at = json['last_message_at'] as String?;
    final kind = json['last_message_kind'] as String?;
    return ConversationSummary(
      id: json['conversation_id'] as String,
      otherUserId: json['other_user_id'] as String,
      otherName: json['other_name'] as String,
      lastMessageAt: at == null ? null : DateTime.parse(at),
      lastMessageKind: kind == null ? null : MessageKind.values.byName(kind),
      lastMessageBody: json['last_message_body'] as String?,
      lastMessageMine: json['last_message_sender_id'] == userId,
      // Kaldırılan mesaj önceden silinmiş de olabilir.
      lastMessageState: switch (json) {
        {'last_message_removed': true} => removed,
        {'last_message_deleted': true} => deleted,
        _ => null,
      },
      unreadCount: json['unread_count'] as int,
    );
  }

  /// [lastMessageState] değerleri.
  static const deleted = 'deleted';
  static const removed = 'removed';

  final String id;
  final String otherUserId;
  final String otherName;
  final DateTime? lastMessageAt;
  final MessageKind? lastMessageKind;
  final String? lastMessageBody;

  /// Son mesajı oturumdaki kullanıcı mı yazdı?
  final bool lastMessageMine;

  /// Son mesaj silindiyse [deleted], kaldırıldıysa [removed]; yoksa boş.
  final String? lastMessageState;
  final int unreadCount;
}
