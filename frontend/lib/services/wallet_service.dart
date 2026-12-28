import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/ledger_entry.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Oturumdaki kullanıcının bakiyesi ve kredi hareketleri.
class WalletService {
  WalletService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  Future<int> fetchBalance() => _guard(() async {
    final row = await _client
        .from('wallets')
        .select('balance')
        .eq('user_id', _userId)
        .single();
    return row['balance'] as int;
  });

  /// Başlangıç bonusunu yükler ve tutarını döner. Bonus daha önce verildiyse
  /// 0 döner.
  Future<int> claimSignupBonus() =>
      _guard(() => _client.rpc<int>('claim_signup_bonus'));

  /// Kullanıcının alıcı olduğu rezervasyonlarda emanette duran kredi.
  Future<int> fetchHeldAmount() => _guard(() async {
    final rows = await _client
        .from('escrows')
        .select('amount, bookings!inner(buyer_id)')
        .eq('status', 'held')
        .eq('bookings.buyer_id', _userId);
    return rows.fold<int>(0, (sum, row) => sum + (row['amount'] as int));
  });

  /// Kredi hareketlerinin [offset]. satırdan başlayan sayfası, en yeni üstte.
  Future<List<LedgerEntry>> fetchLedger(int offset) => _guard(() async {
    final rows = await _client
        .from('point_ledger')
        .select(
          'id, amount, balance_after, type, ref_type, ref_id, note, created_at',
        )
        // Admin bütün satırları okuyabilir; ekranda yalnız kendisininkiler var.
        .eq('user_id', _userId)
        .order('created_at')
        .order('id')
        .range(offset, offset + _pageSize - 1);

    List<Object> refIds(String refType) => [
      for (final row in rows)
        if (row['ref_type'] == refType) row['ref_id'] as Object,
    ];
    final [bookings, plays] = await Future.wait([
      _fetchById(
        'bookings',
        'id, listing:listings(title), escrow:escrows(fee_amount)',
        refIds('booking'),
      ),
      _fetchById(
        'game_plays',
        'id, puzzle:daily_puzzles(game:games(name))',
        refIds('game_play'),
      ),
    ]);

    return [
      for (final row in rows)
        LedgerEntry.fromJson(
          row,
          relatedName:
              bookings[row['ref_id']]?['listing']?['title'] as String? ??
              plays[row['ref_id']]?['puzzle']?['game']?['name'] as String?,
          feeAmount:
              bookings[row['ref_id']]?['escrow']?['fee_amount'] as int? ?? 0,
        ),
    ];
  });

  /// Verilen kimliklerdeki kayıtlar; anahtar kaydın kimliğidir.
  Future<Map<Object, Map<String, dynamic>>> _fetchById(
    String table,
    String columns,
    List<Object> ids,
  ) async {
    if (ids.isEmpty) return const {};
    final rows = await _client.from(table).select(columns).inFilter('id', ids);
    return {for (final row in rows) row['id'] as Object: row};
  }

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
