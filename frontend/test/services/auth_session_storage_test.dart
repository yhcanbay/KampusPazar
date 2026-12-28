import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/auth_session_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const key = 'oturum';
  late AuthSessionStorage storage;

  /// Uygulama yeniden açılınca telefonda bulunan oturum.
  Future<String?> stored() async {
    final reopened = AuthSessionStorage(
      SharedPreferencesLocalStorage(persistSessionKey: key),
    );
    await reopened.initialize();
    return await reopened.hasAccessToken() ? reopened.accessToken() : null;
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    storage = AuthSessionStorage(
      SharedPreferencesLocalStorage(persistSessionKey: key),
    );
    await storage.initialize();
  });

  test('olağan oturum telefonda saklanır', () async {
    await storage.persistSession('giriş');

    expect(await stored(), 'giriş');
  });

  test('oturum silinince telefonda kalmaz', () async {
    await storage.persistSession('giriş');
    await storage.removePersistedSession();

    expect(await stored(), isNull);
  });

  test('geçici oturum telefona yazılmaz', () async {
    storage.startTemporary();
    await storage.persistSession('geçici');

    expect(storage.isTemporary, isTrue);
    expect(await stored(), isNull);
  });

  test('biten geçici oturum telefonda iz bırakmaz', () async {
    storage.startTemporary();
    await storage.persistSession('geçici');
    await storage.removePersistedSession();
    storage.endTemporary();

    expect(storage.isTemporary, isFalse);
    expect(await stored(), isNull);
  });

  test('geçici oturumdan sonraki giriş yeniden saklanır', () async {
    storage.startTemporary();
    await storage.persistSession('geçici');
    storage.endTemporary();
    await storage.persistSession('giriş');

    expect(await stored(), 'giriş');
  });

  test('kalıcı yapılan geçici oturumun son hâli telefona yazılır', () async {
    storage.startTemporary();
    await storage.persistSession('ilk');
    await storage.persistSession('son');
    await storage.keepTemporary();

    expect(storage.isTemporary, isFalse);
    expect(await stored(), 'son');
  });

  test('önceki geçici oturum sonrakine karışmaz', () async {
    storage.startTemporary();
    await storage.persistSession('önceki');
    storage.startTemporary();
    await storage.keepTemporary();

    expect(await stored(), isNull);
  });
}
