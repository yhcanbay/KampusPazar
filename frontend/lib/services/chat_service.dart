import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/conversation_summary.dart';
import '../models/message.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Sohbetin karşı tarafı.
typedef ConversationHeader = ({String otherUserId, String otherName});

/// Oturumdaki kullanıcının sohbetleri ve mesajları.
class ChatService {
  ChatService(this._client, this._auth);

  /// Bir istekte gelen en çok mesaj.
  static const messagePageSize = 30;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Son mesajı en yeni olan üstte, 20'şer. Sonraki sayfa, listedeki son
  /// sohbetin saati ve kimliğiyle istenir.
  Future<List<ConversationSummary>> fetchConversations(
    DateTime? before,
    String? beforeId,
  ) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'get_conversations',
      params: {'p_before': before?._iso, 'p_before_id': beforeId},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ConversationSummary.fromJson(row, _userId),
    ];
  });

  /// En yeniden eskiye 30 mesaj; [before] ve [beforeId] verilirse o mesajdan
  /// eskiler.
  Future<List<Message>> fetchMessages(
    String conversationId,
    DateTime? before,
    String? beforeId,
  ) => _guard(() async {
    var query = _messagesOf(conversationId);
    if (before != null && beforeId != null) {
      query = query.or(_beyond('lt', 'lt', before, beforeId));
    }
    final rows = await query
        .order('created_at')
        .order('id')
        .limit(messagePageSize);
    return rows.map(Message.fromJson).toList();
  });

  /// [after] ve [afterId]'nin verdiği mesajdan sonraki, [through] ve
  /// [throughId]'nin verdiği mesaja kadarki ilk 30 mesaj; eskiden yeniye.
  Future<List<Message>> fetchAfter(
    String conversationId,
    DateTime after,
    String afterId,
    DateTime through,
    String throughId,
  ) => _guard(() async {
    final rows = await _messagesOf(conversationId)
        .or(_beyond('gt', 'gt', after, afterId))
        .or(_beyond('lt', 'lte', through, throughId))
        .order('created_at', ascending: true)
        .order('id', ascending: true)
        .limit(messagePageSize);
    return rows.map(Message.fromJson).toList();
  });

  /// Kimlikleri verilen mesajların sunucudaki hâli.
  Future<List<Message>> refreshMessages(
    String conversationId,
    List<String> ids,
  ) async => [
    for (var start = 0; start < ids.length; start += messagePageSize)
      ...await _guard(() async {
        final rows = await _messagesOf(conversationId)
            .inFilter('id', ids.skip(start).take(messagePageSize).toList());
        return rows.map(Message.fromJson).toList();
      }),
  ];

  PostgrestFilterBuilder<PostgrestList> _messagesOf(String conversationId) =>
      _client
          .from('messages')
          .select(Message.columns)
          .eq('conversation_id', conversationId);

  /// `(created_at, id)` ikilisini karşılaştıran koşul.
  static String _beyond(
    String timeOperator,
    String idOperator,
    DateTime time,
    String id,
  ) =>
      'created_at.$timeOperator.${time._iso},'
      'and(created_at.eq.${time._iso},id.$idOperator.$id)';

  /// Mesajı yazar ve kaydedilen hâlini döner. [id] istemcide üretilir; aynı
  /// mesaj yeniden gönderilirse ikinci kez yazılmaz.
  Future<Message> send(String id, String conversationId, String body) async {
    try {
      return await _guard(() async {
        final row = await _client
            .from('messages')
            .insert({
              'id': id,
              'conversation_id': conversationId,
              'sender_id': _userId,
              'kind': MessageKind.text.name,
              'body': body,
            })
            .select(Message.columns)
            .single();
        return Message.fromJson(row);
      });
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
      return _guard(
        () async => Message.fromJson(
          await _messagesOf(conversationId).eq('id', id).single(),
        ),
      );
    }
  }

  /// Sohbetin mesajlarını canlı dinler. Mesaj eklenince ve değişince
  /// [onMessage], yayın her hazır olduğunda [onReady] çalışır; bağlantı kopup
  /// yeniden kurulunca yayın yeniden hazır olur. Dönen fonksiyon dinlemeyi
  /// bitirir.
  void Function() watch(
    String conversationId,
    void Function(Message message) onMessage,
    void Function() onReady,
  ) {
    final channel = _client.channel('conversation:$conversationId');
    for (final event in [
      PostgresChangeEvent.insert,
      PostgresChangeEvent.update,
    ]) {
      channel.onPostgresChanges(
        event: event,
        schema: 'public',
        table: 'messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: conversationId,
        ),
        callback: (payload) => onMessage(Message.fromJson(payload.newRecord)),
      );
    }
    channel.onSystemEvents((payload) {
      final system = RealtimeSystemPayload.fromJson(
        Map<String, dynamic>.from(payload as Map),
      );
      // Kanala katılmak yetmez; mesajlar bu olaydan sonra eksiksiz gelir.
      if (system.extension == 'postgres_changes' && system.status == 'ok') {
        onReady();
      }
    }).subscribe();
    return () => unawaited(_client.removeChannel(channel));
  }

  /// Oturumdaki kullanıcının kendi mesajını iki tarafta da siler. Mesaj
  /// önceden silindiyse ya da kaldırıldıysa `stateChanged` hatası verir.
  Future<void> delete(String messageId) => _guard(
    () => _client.rpc<void>(
      'delete_message',
      params: {'p_message_id': messageId},
    ),
  );

  /// [throughMessageId]'ye kadarki mesajları okundu yapar.
  Future<void> markRead(String conversationId, String throughMessageId) =>
      _guard(
        () => _client.rpc<void>(
          'mark_conversation_read',
          params: {
            'p_conversation_id': conversationId,
            'p_through_message_id': throughMessageId,
          },
        ),
      );

  /// Taraflardan biri ötekini engellemiş mi?
  Future<bool> isBlocked(String conversationId) => _guard(
    () => _client.rpc<bool>(
      'is_conversation_blocked',
      params: {'p_conversation_id': conversationId},
    ),
  );

  /// Bütün sohbetlerdeki okunmamış mesajların toplamı.
  Future<int> fetchUnreadCount() =>
      _guard(() => _client.rpc<int>('get_unread_message_count'));

  Future<ConversationHeader> fetchHeader(String conversationId) =>
      _guard(() async {
        final row = await _client
            .from('conversations')
            .select(
              'user_a:profiles!user_a_id(id, full_name), '
              'user_b:profiles!user_b_id(id, full_name)',
            )
            .eq('id', conversationId)
            .single();
        final other = [row['user_a'], row['user_b']]
            .cast<Map<String, dynamic>>()
            .firstWhere((user) => user['id'] != _userId);
        return (
          otherUserId: other['id'] as String,
          otherName: other['full_name'] as String,
        );
      });

  /// [userId] ile olan sohbetin kimliği; sohbet yoksa `null`.
  Future<String?> findConversation(String userId) => _guard(() async {
    // Sohbette küçük kimlik hep A tarafındadır.
    final [userA, userB] = [_userId, userId]..sort();
    final row = await _client
        .from('conversations')
        .select('id')
        .eq('user_a_id', userA)
        .eq('user_b_id', userB)
        .maybeSingle();
    return row?['id'] as String?;
  });

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}

extension on DateTime {
  /// Mikrosaniyesiyle birlikte UTC; sorgudaki saat veritabanındakiyle aynı olur.
  String get _iso => toUtc().toIso8601String();
}
