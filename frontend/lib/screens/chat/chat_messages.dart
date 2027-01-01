import 'dart:async';

import '../../models/message.dart';
import '../../services/app_exception.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/uuid.dart';
import '../../widgets/format.dart';
import 'message_source.dart';

/// Açık sohbetin mesajları. Sayfaları, canlı olayları ve gönderilen mesajları
/// tek listede birleştirir; bağlantı kopup gelince aradaki mesajları tamamlar.
class ChatMessages implements MessageSource {
  /// Liste değişince [onChanged], sunucu yazmaya izin vermeyince [onForbidden]
  /// çalışır.
  ChatMessages({
    required this._chat,
    required this._auth,
    required this.conversationId,
    required this.userId,
    required this.onChanged,
    required this.onForbidden,
    this.now = DateTime.now,
  }) {
    _stopWatching = _chat.watch(conversationId, _onEvent, _onReady);
  }

  /// Canlı yayının hazır olması en çok bu kadar beklenir.
  static const _readyTimeout = Duration(seconds: 5);

  final ChatService _chat;
  final AuthService _auth;
  final String conversationId;

  /// Oturumdaki kullanıcı.
  final String userId;
  final void Function() onChanged;
  final void Function() onForbidden;
  final Clock now;

  late final void Function() _stopWatching;

  /// Canlı yayın ilk kez hazır olunca ya da bekleme süresi dolunca biter.
  final _ready = Completer<void>();

  /// Sunucudaki mesajlar; eskiden yeniye.
  final _messages = <Message>[];

  /// Sunucuya ulaşmamış mesajlar; yazılma sırasıyla.
  final _unsent = <Message>[];

  /// Sırasını bekleyen canlı olaylar.
  final _events = <Message>[];

  /// Henüz yüklenmemiş eski mesajların canlı gelen değişiklikleri.
  final _olderChanges = <String, Message>{};

  /// Öncesinde eksik mesaj kalmadığı bilinen en yeni mesaj.
  Message? _last;

  bool _needsSync = false;
  bool _working = false;
  bool _closed = false;
  Future<void> _sending = Future.value();

  /// İlk sayfa geldi mi?
  bool isLoaded = false;
  bool hasOlder = false;

  @override
  bool isLoadingOlder = false;

  @override
  bool olderFailed = false;

  @override
  List<Message> get items => [..._messages, ..._unsent];

  /// Okundu sayılabilecek en yeni mesaj. Eşitleme bitmeden `null`'dır; aradaki
  /// mesajlar henüz ekrana gelmemiş olabilir.
  String? get readThrough =>
      isLoaded && !_needsSync && !_working ? _last?.id : null;

  /// İlk sayfayı getirir. Olaylar kaçmasın diye önce canlı yayın beklenir;
  /// yayın gecikirse mesajlar onsuz gelir.
  Future<void> load() async {
    await _ready.future.timeout(_readyTimeout, onTimeout: _stopWaiting);
    if (_closed) return;
    final page = await _chat.fetchMessages(conversationId, null, null);
    _messages
      ..clear()
      ..addAll(page.reversed);
    _last = page.firstOrNull;
    hasOlder = page.length == ChatService.messagePageSize;
    isLoaded = true;
    await _work();
  }

  void _stopWaiting() {
    if (!_ready.isCompleted) _ready.complete();
  }

  void _onReady() {
    if (_ready.isCompleted) {
      unawaited(sync());
    } else {
      _ready.complete();
    }
  }

  void _onEvent(Message message) {
    _events.add(message);
    unawaited(_work());
  }

  /// Bağlantı yokken yazılan, silinen ve kaldırılan mesajları tamamlar.
  Future<void> sync() {
    _needsSync = true;
    return _work();
  }

  /// Bekleyen eşitlemeyi, sonra canlı olayları sırayla işler. Bağlantı koparsa
  /// yarım kalan eşitleme sonraki olayda yeniden başlar.
  Future<void> _work() async {
    if (!isLoaded || _working) return;
    _working = true;
    try {
      while (!_closed && (_needsSync || _events.isNotEmpty)) {
        if (_needsSync) {
          _needsSync = false;
          await _fetchMissing();
        } else {
          await _apply(_events.removeAt(0));
        }
      }
    } on AppException {
      _needsSync = true;
    }
    _working = false;
    _notify();
  }

  Future<void> _fetchMissing() async {
    await _auth.checkSession();
    final shownIds = [for (final message in _messages) message.id];
    final newest = (await _chat.fetchMessages(
      conversationId,
      null,
      null,
    )).firstOrNull;
    var last = _last;
    if (newest == null || last == null) return;
    while (!_closed && last!.compareTo(newest) < 0) {
      final page = await _chat.fetchAfter(
        conversationId,
        last.createdAt,
        last.id,
        newest.createdAt,
        newest.id,
      );
      page.forEach(_merge);
      last = _last = page.lastOrNull ?? newest;
      _notify();
    }
    final shown = await _chat.refreshMessages(conversationId, shownIds);
    shown.forEach(_merge);
  }

  Future<void> _apply(Message event) async {
    final oldest = _messages.firstOrNull;
    if (oldest != null && event.compareTo(oldest) < 0) {
      _olderChanges[event.id] = event;
      return;
    }
    var message = event;
    if (event.kind == MessageKind.system) {
      final rows = await _chat.refreshMessages(conversationId, [event.id]);
      message = rows.firstOrNull ?? event;
    }
    _merge(message);
    final last = _last;
    if (last == null || last.compareTo(message) < 0) _last = message;
  }

  /// Mesajı yerine koyar; listede varsa yeniler.
  void _merge(Message message) {
    _unsent.removeWhere((unsent) => unsent.id == message.id);
    final index = _messages.indexWhere((shown) => shown.id == message.id);
    if (index >= 0) {
      _messages[index] = _messages[index].updatedWith(message);
      return;
    }
    var position = _messages.length;
    while (position > 0 && _messages[position - 1].compareTo(message) > 0) {
      position--;
    }
    _messages.insert(position, message);
  }

  @override
  Future<void> loadOlder() async {
    if (!hasOlder || isLoadingOlder) return;
    isLoadingOlder = true;
    olderFailed = false;
    _notify();
    try {
      final oldest = _messages.first;
      final page = await _chat.fetchMessages(
        conversationId,
        oldest.createdAt,
        oldest.id,
      );
      for (final message in page) {
        _merge(message);
        final change = _olderChanges.remove(message.id);
        if (change != null) _merge(change);
      }
      hasOlder = page.length == ChatService.messagePageSize;
    } on AppException {
      olderFailed = true;
    }
    isLoadingOlder = false;
    _notify();
  }

  /// Mesajı hemen listeye ekler, sonra gönderir.
  void send(String body) {
    final message = Message(
      id: newUuid(),
      conversationId: conversationId,
      senderId: userId,
      kind: MessageKind.text,
      body: body,
      bookingId: null,
      listingTitle: null,
      createdAt: now(),
      sendState: MessageSendState.sending,
    );
    _unsent.add(message);
    _deliver(message);
  }

  /// Gönderilemeyen mesajı aynı kimlikle yeniden gönderir.
  void retry(Message message) {
    _setUnsent(message.id, MessageSendState.sending);
    _deliver(message);
  }

  void _deliver(Message message) {
    _notify();
    // Sunucudaki sıra yazılma sırasıyla aynı olsun diye tek tek gider.
    _sending = _sending.then((_) => _send(message));
  }

  Future<void> _send(Message message) async {
    try {
      _merge(await _chat.send(message.id, conversationId, message.body!));
    } on AppException catch (error) {
      _setUnsent(message.id, MessageSendState.failed);
      if (error.code == AppErrorCode.forbidden && !_closed) onForbidden();
    }
    _notify();
  }

  void _setUnsent(String id, MessageSendState sendState) {
    // Yanıtı gelmeyen mesaj kaydedilmiş ve canlı gelmiş olabilir.
    final index = _unsent.indexWhere((message) => message.id == id);
    if (index >= 0) _unsent[index] = _unsent[index].withSendState(sendState);
  }

  /// Kullanıcının kendi mesajını iki tarafta da siler.
  Future<void> delete(Message message) async {
    await _chat.delete(message.id);
    _merge(message.deleted(now()));
    _notify();
  }

  void _notify() {
    if (!_closed) onChanged();
  }

  void dispose() {
    _closed = true;
    _stopWatching();
    _stopWaiting();
  }
}
