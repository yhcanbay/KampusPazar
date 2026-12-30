import 'dart:async';

import 'package:kampusmentor/models/conversation_summary.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/chat_service.dart';

import 'fake_calls.dart';

/// Elif ile Selin'in sohbetindeki mesaj. [from] boşsa sistem mesajıdır.
Message message(
  String id, {
  String? from = 'selin',
  String? body,
  DateTime? at,
  String bookingId = 'a',
  String? listingTitle = 'Calculus 1-2 eğitimi veriyorum',
  DateTime? deletedAt,
  DateTime? removedAt,
}) {
  final isSystem = from == null;
  return Message(
    id: id,
    conversationId: 'c1',
    senderId: from,
    kind: isSystem ? MessageKind.system : MessageKind.text,
    body: deletedAt == null && removedAt == null ? body ?? 'Mesaj $id' : null,
    bookingId: isSystem ? bookingId : null,
    listingTitle: isSystem ? listingTitle : null,
    createdAt: at ?? DateTime(2026, 12, 20, 14, 10),
    deletedAt: deletedAt,
    removedAt: removedAt,
  );
}

/// Kimlikleri "m001"den başlayan [count] mesaj; her biri öncekinden bir dakika
/// sonradır. [at] verilirse hepsinin saati odur.
List<Message> messages(int count, {int first = 1, DateTime? at}) => [
  for (var n = first; n < first + count; n++)
    message('m${'$n'.padLeft(3, '0')}', at: at ?? DateTime(2026, 12, 20, 9, n)),
];

ConversationSummary conversation(
  String id, {
  String otherUserId = 'selin',
  String otherName = 'Selin Koç',
  DateTime? at,
  MessageKind kind = MessageKind.text,
  String? body = 'Birlikte bakalım.',
  bool mine = false,
  String? state,
  int unread = 0,
}) => ConversationSummary(
  id: id,
  otherUserId: otherUserId,
  otherName: otherName,
  lastMessageAt: at ?? DateTime(2026, 12, 20, 14, 10),
  lastMessageKind: kind,
  lastMessageBody: state == null ? body : null,
  lastMessageMine: mine,
  lastMessageState: state,
  unreadCount: unread,
);

/// Ağa bağlanmayan [ChatService]. [stored], sunucudaki mesajlardır; canlı olay
/// yalnız [emit] ile gelir.
class FakeChatService with FakeCalls implements ChatService {
  void Function()? onSuspended;

  @override
  void Function()? get onAccountSuspended => onSuspended;

  List<Message> stored = [];
  List<ConversationSummary> conversations = [];
  int unreadCount = 0;
  bool blocked = false;

  /// Karşı tarafın kimliği → sohbetin kimliği.
  Map<String, String> conversationIds = {'selin': 'c1', 'kerem': 'c2'};

  /// Bu mesajdan sonrası istenince bağlantı bir kez kopar.
  String? breaksAfter;

  /// Canlı yayın dinlenir dinlenmez hazır mı?
  bool isLive = true;

  /// Sunucuda kaydedilen mesajın saati.
  DateTime sentAt = DateTime(2026, 12, 20, 14, 30);

  /// Bir sonraki gönderimin yanıtı kaybolur, ama mesaj kaydedilir.
  bool savesBeforeFailing = false;

  void Function(Message message)? _onMessage;
  void Function()? _onReady;

  /// Canlı yayın hazır olur; bağlantı kurulunca ve yeniden kurulunca.
  void goLive() => _onReady!();

  /// Mesajı sunucuya yazar ve canlı bildirir.
  void emit(Message message) {
    save(message);
    push(message);
  }

  /// Yalnız canlı olayı gönderir.
  void push(Message message) => _onMessage!(message);

  /// Mesajı yalnız sunucuya yazar; varsa yerine geçer.
  void save(Message message) => stored = [
    for (final other in stored)
      if (other.id != message.id) other,
    message,
  ];

  /// Kimliği [prefix] ile başlayan çağrılar.
  List<String> named(String prefix) =>
      calls.where((call) => call.split(' ').first == prefix).toList();

  @override
  void Function() watch(
    String conversationId,
    void Function(Message message) onMessage,
    void Function() onReady,
  ) {
    calls.add('watch $conversationId');
    _onMessage = onMessage;
    _onReady = onReady;
    if (isLive) scheduleMicrotask(onReady);
    return () {
      calls.add('unwatch $conversationId');
      _onMessage = null;
      _onReady = null;
    };
  }

  static bool _isBefore(Message message, DateTime time, String id) {
    final order = message.createdAt.compareTo(time);
    return order < 0 || order == 0 && message.id.compareTo(id) < 0;
  }

  @override
  Future<List<Message>> fetchMessages(
    String conversationId,
    DateTime? before,
    String? beforeId,
  ) async {
    final page = [
      for (final message in [...stored]..sort((a, b) => b.compareTo(a)))
        if (before == null || _isBefore(message, before, beforeId!)) message,
    ].take(ChatService.messagePageSize).toList();
    await record('fetchMessages', beforeId ?? '');
    return page;
  }

  @override
  Future<List<Message>> fetchAfter(
    String conversationId,
    DateTime after,
    String afterId,
    DateTime through,
    String throughId,
  ) async {
    final page = [
      for (final message in [...stored]..sort())
        if (!_isBefore(message, after, afterId) &&
            message.id != afterId &&
            (_isBefore(message, through, throughId) || message.id == throughId))
          message,
    ].take(ChatService.messagePageSize).toList();
    if (afterId == breaksAfter) {
      breaksAfter = null;
      failures['fetchAfter'] = AppErrorCode.network;
    }
    await record('fetchAfter', '$afterId $throughId ${page.length}');
    return page;
  }

  @override
  Future<List<Message>> refreshMessages(
    String conversationId,
    List<String> ids,
  ) async {
    final rows = [
      for (final message in stored)
        if (ids.contains(message.id)) message,
    ];
    await record('refreshMessages', '${ids.length}');
    return rows;
  }

  @override
  Future<Message> send(String id, String conversationId, String body) async {
    final saved = stored.where((message) => message.id == id).firstOrNull;
    final sent = saved ?? message(id, from: 'elif', body: body, at: sentAt);
    if (savesBeforeFailing) save(sent);
    await record('send', '$id|$body');
    save(sent);
    return sent;
  }

  @override
  Future<void> delete(String messageId) => record('delete', messageId);

  @override
  Future<void> markRead(String conversationId, String throughMessageId) =>
      record('markRead', throughMessageId);

  @override
  Future<bool> isBlocked(String conversationId) async {
    await record('isBlocked');
    return blocked;
  }

  @override
  Future<int> fetchUnreadCount() async {
    // Yanıt, isteğin gönderildiği andaki sayıdır.
    final count = unreadCount;
    await record('fetchUnreadCount');
    return count;
  }

  @override
  Future<List<ConversationSummary>> fetchConversations(
    DateTime? before,
    String? beforeId,
  ) async {
    final start = beforeId == null
        ? 0
        : conversations.indexWhere((row) => row.id == beforeId) + 1;
    final page = conversations.skip(start).take(20).toList();
    await record('fetchConversations', beforeId ?? '');
    return page;
  }

  @override
  Future<ConversationHeader> fetchHeader(String conversationId) async {
    await record('fetchHeader', conversationId);
    return (otherUserId: 'selin', otherName: 'Selin Koç');
  }

  @override
  Future<String?> findConversation(String userId) async {
    await record('findConversation', userId);
    return conversationIds[userId];
  }
}
