import 'package:supabase_flutter/supabase_flutter.dart';

/// Oturumu telefonda saklar. Geçici oturum süresince yazmaz: şifre kaydedilmeden
/// ya da kayıt formu hesaba yazılmadan uygulama kapanırsa oturum kaybolur.
class AuthSessionStorage extends LocalStorage {
  AuthSessionStorage(this._device);

  /// Oturumun telefondaki yeri.
  final LocalStorage _device;

  bool _temporary = false;

  /// Geçici oturumun son hâli; yalnız bellektedir.
  String? _session;

  bool get isTemporary => _temporary;

  void startTemporary() {
    _temporary = true;
    _session = null;
  }

  /// Geçici oturumu bitirir ve bellektekini unutur.
  void endTemporary() {
    _temporary = false;
    _session = null;
  }

  /// Geçici oturumu bitirir ve bellektekini telefona yazar.
  Future<void> keepTemporary() async {
    final session = _session;
    endTemporary();
    if (session != null) await _device.persistSession(session);
  }

  @override
  Future<void> initialize() => _device.initialize();

  @override
  Future<bool> hasAccessToken() => _device.hasAccessToken();

  @override
  Future<String?> accessToken() => _device.accessToken();

  @override
  Future<void> persistSession(String persistSessionString) async {
    if (_temporary) {
      _session = persistSessionString;
    } else {
      await _device.persistSession(persistSessionString);
    }
  }

  @override
  Future<void> removePersistedSession() {
    _session = null;
    return _device.removePersistedSession();
  }
}
