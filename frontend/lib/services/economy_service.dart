import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/economy_setting.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Ekonomi ayarları.
class EconomyService {
  EconomyService(this._client, this._auth);

  final SupabaseClient _client;
  final AuthService _auth;

  /// Bütün ayarların değeri; anahtar, [EconomySetting.key]'dir.
  Future<Map<String, int>> fetchSettings() => guard(() async {
    final rows = await _client.from('economy_settings').select('key, value');
    final settings = {
      for (final row in rows) row['key'] as String: row['value'] as int,
    };
    if (EconomySetting.values.any((s) => !settings.containsKey(s.key))) {
      throw const AppException(AppErrorCode.unexpected);
    }
    return settings;
  }, onAccountSuspended: _auth.onAccountSuspended);

  /// Ayarı değiştirir; yalnız admin yapabilir.
  Future<void> updateSetting(String key, int value) => guard(
    () => _client.rpc<void>(
      'update_economy_setting',
      params: {'p_key': key, 'p_value': value},
    ),
    onAccountSuspended: _auth.onAccountSuspended,
  );
}
