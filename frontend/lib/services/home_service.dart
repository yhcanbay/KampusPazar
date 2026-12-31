import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/listing.dart';
import '../widgets/format.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Defter ekranının kendi bilgileri.
class HomeService {
  HomeService(this._client, this._auth);

  static const _requestCount = 5;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Bölümdeki başka öğrencilerin yayındaki isteklerinin en yeni 5 tanesi.
  Future<List<Listing>> fetchDepartmentRequests(String departmentId) =>
      _guard(() async {
        final rows = await _client
            .rpc<dynamic>(
              'get_listed_listings',
              params: {'p_department_id': departmentId},
            )
            .eq('type', ListingType.request.name)
            .neq('owner_id', _userId)
            .select(Listing.columns)
            .order('created_at')
            .order('id')
            .limit(_requestCount);
        return rows.map(Listing.fromJson).toList();
      });

  /// Kullanıcının bu hafta, tamamlanan işlerle yardım ettiği kişi sayısı.
  Future<int> fetchHelpedThisWeek() => _guard(() async {
    final rows = await _client
        .from('bookings')
        .select('buyer_id')
        .eq('seller_id', _userId)
        .eq('status', 'completed')
        .gte('completed_at', turkeyWeekStart().toIso8601String());
    return {for (final row in rows) row['buyer_id']}.length;
  });

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
