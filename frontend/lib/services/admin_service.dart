import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/admin_stats.dart';
import '../models/managed_user.dart';
import '../models/report_group.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Kullanıcı arama; rol, askı ve kredi işlemleri; istatistikler. Yetkiyi
/// sunucu denetler.
class AdminService {
  AdminService(this._client, this._auth);

  static const pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Ada göre sıralı kullanıcılar. [filter] `all`, `moderators` ya da
  /// `suspended`; [page] 0'dan başlar.
  Future<List<ManagedUser>> searchUsers(
    String query,
    String filter,
    int page,
  ) => _guard(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'search_users',
      params: {'p_query': query, 'p_filter': filter, 'p_page': page},
    );
    return [
      for (final row in rows.cast<Map<String, dynamic>>())
        ManagedUser.fromJson(row),
    ];
  });

  /// [user]'ın durumunu, rollerini ve bakiyesini yeniden okur. Bakiye yalnız
  /// admine gelir.
  Future<ManagedUser> refreshUser(ManagedUser user) => _guard(() async {
    final row = await _client
        .from('profiles')
        .select('${ReportedAccount.columns}, wallets(balance)')
        .eq('id', user.id)
        .single();
    final account = ReportedAccount.fromJson(row);
    final wallet = row['wallets'] as Map<String, dynamic>?;
    return user.copyWith(
      suspended: account.isSuspended,
      roles: account.roles.toList(),
      balance: wallet?['balance'] as int?,
    );
  });

  /// Moderatör rolünü verir ya da geri alır.
  Future<void> setModerator(String userId, bool value) => _guard(
    () => _client.rpc<void>(
      'set_moderator_role',
      params: {'p_user_id': userId, 'p_is_moderator': value},
    ),
  );

  /// Hesabı askıya alır ya da askıdan çıkarır.
  Future<void> setSuspension(String userId, bool value) => _guard(
    () => _client.rpc<void>(
      'set_user_suspension',
      params: {'p_user_id': userId, 'p_suspended': value},
    ),
  );

  /// Krediyi [amount] kadar değiştirir ve güncel bakiyeyi döner. Aynı
  /// [requestId] ile yeniden gönderilen düzeltme ikinci kez uygulanmaz.
  Future<int> adjustBalance(
    String userId,
    int amount,
    String note,
    String requestId,
  ) => _guard(
    () => _client.rpc<int>(
      'admin_adjust_balance',
      params: {
        'p_user_id': userId,
        'p_amount': amount,
        'p_note': note,
        'p_request_id': requestId,
      },
    ),
  );

  /// Düzeltme uygulandıysa kullanıcının güncel bakiyesi, uygulanmadıysa `null`.
  Future<int?> getAdjustmentStatus(String requestId, String userId) =>
      _guard(() async {
        final status = await _client.rpc<Map<String, dynamic>>(
          'get_admin_adjustment_status',
          params: {'p_request_id': requestId, 'p_user_id': userId},
        );
        return status['applied'] as bool ? status['balance'] as int : null;
      });

  Future<AdminStats> fetchStats() => _guard(
    () async => AdminStats.fromJson(
      await _client.rpc<Map<String, dynamic>>('get_admin_stats'),
    ),
  );

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
