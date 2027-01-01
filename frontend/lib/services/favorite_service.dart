import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/listing.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Oturumdaki kullanıcının favori ilanları.
class FavoriteService {
  FavoriteService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Gönderilen ekleme ve çıkarmaların hepsi sonuçlanınca biter, hata vermez.
  Future<void> _changes = Future.value();

  /// Favorilerden listelerde görünebilenlerin [offset]. satırdan başlayan
  /// sayfası, en yeni ilan üstte. RLS yalnız kullanıcının kendi favorilerini
  /// okuttuğu için sorguda ayrıca kullanıcı süzgeci yoktur.
  Future<List<Listing>> fetch(int offset) => _read(() async {
    final rows = await _client
        .rpc<dynamic>('get_listed_listings')
        .select('${Listing.columns}, favorites!inner(user_id)')
        .order('created_at')
        .order('id')
        .range(offset, offset + _pageSize - 1);
    return rows.map(Listing.fromJson).toList();
  });

  /// Listede görünmeyenler de sayılır.
  Future<bool> hasAny() => _read(() async {
    final rows = await _client
        .from('favorites')
        .select('listing_id')
        .eq('user_id', _userId)
        .limit(1);
    return rows.isNotEmpty;
  });

  Future<bool> isFavorite(String listingId) => _read(() async {
    final row = await _client
        .from('favorites')
        .select('listing_id')
        .eq('user_id', _userId)
        .eq('listing_id', listingId)
        .maybeSingle();
    return row != null;
  });

  /// İlan zaten favorideyse de başarılıdır.
  Future<void> add(String listingId) => _change(() async {
    try {
      await _guard(
        () => _client.from('favorites').insert({
          'user_id': _userId,
          'listing_id': listingId,
        }),
      );
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
    }
  });

  /// İlan favoride değilse de başarılıdır.
  Future<void> remove(String listingId) => _change(
    () => _guard(
      () => _client
          .from('favorites')
          .delete()
          .eq('user_id', _userId)
          .eq('listing_id', listingId),
    ),
  );

  Future<void> _change(Future<void> Function() call) {
    final change = call();
    _changes = Future.wait([_changes, change.catchError((_) {})]);
    return change;
  }

  /// Kalbe dokunup hemen listeye dönen kişi eski listeyi görmesin diye okumadan
  /// önce süren değişiklikler beklenir.
  Future<T> _read<T>(Future<T> Function() call) async {
    await _changes;
    return _guard(call);
  }

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
