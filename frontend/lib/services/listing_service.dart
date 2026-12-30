import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/category.dart';
import '../models/listing.dart';
import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';

/// Kullanıcının kendi ilanı ve rezervasyon sayıları.
typedef MyListing = ({
  Listing listing,

  /// Yanıt bekleyen başvurular.
  int pendingCount,

  /// Dolu yer: kabul edilmiş ve teslim edilmiş rezervasyonlar.
  int activeCount,
});

/// İlanlar ve kategoriler.
class ListingService {
  ListingService(this._client, this._auth);

  static const _pageSize = 20;

  final SupabaseClient _client;
  final AuthService _auth;

  /// Kategoriler; uygulama açıkken bir kez okunur.
  List<Category>? _categories;

  /// Yayındaki ilanların [offset]. satırdan başlayan sayfası, en yeni üstte.
  /// [type] boşsa iki tür de gelir.
  Future<List<Listing>> search(
    String text,
    ListingType? type,
    ListingFilter filter,
    int offset,
  ) => _guard(() async {
    var query = _client.rpc<dynamic>(
      'get_listed_listings',
      params: {'p_search': text, 'p_university_id': filter.universityId},
    );
    if (type != null) query = query.eq('type', type.name);
    if (filter.categoryId case final categoryId?) {
      query = query.inFilter('category_id', [
        for (final category in await fetchCategories())
          if (category.id == categoryId || category.parentId == categoryId)
            category.id,
      ]);
    }
    if (filter.deliveryMode case final mode?) {
      query = query.inFilter('delivery_mode', [
        mode.code,
        DeliveryMode.both.code,
      ]);
    }
    if (filter.minPrice case final price?) query = query.gte('price', price);
    if (filter.maxPrice case final price?) query = query.lte('price', price);

    final rows = await query
        .select(Listing.columns)
        .order('created_at')
        .order('id')
        .range(offset, offset + _pageSize - 1);
    return rows.map(Listing.fromJson).toList();
  });

  /// Kullanıcı ilanı göremiyorsa `null` döner.
  Future<Listing?> fetchListing(String id) => _guard(() async {
    final row = await _client
        .from('listings')
        .select(Listing.columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Listing.fromJson(row);
  });

  /// İlanın dolu yer sayısı.
  Future<int> fetchActiveCount(String id) => _guard(
    () => _client.rpc<int>(
      'get_listing_active_count',
      params: {'p_listing_id': id},
    ),
  );

  /// Kullanıcının bu ilandaki açık rezervasyonunun kimliği.
  Future<String?> fetchMyOpenBooking(String listingId) => _guard(() async {
    final row = await _client
        .from('bookings')
        .select('id')
        .eq('listing_id', listingId)
        .eq('applicant_id', _userId)
        .inFilter('status', ['requested', 'accepted', 'delivered', 'disputed'])
        .limit(1)
        .maybeSingle();
    return row?['id'] as String?;
  });

  /// Yeni ilanı yayınlar. [Listing.id] işlem anahtarıdır; ilan önceki denemede
  /// kaydedildiyse `alreadyExists` hatası verir.
  Future<void> create(Listing listing) => _guard(
    () => _client.from('listings').insert({
      'id': listing.id,
      'owner_id': listing.ownerId,
      'type': listing.type.name,
      ..._editableColumns(listing),
    }),
  );

  /// Kullanıcının ilanını günceller. İlan kaldırıldıysa hiçbir satır değişmez
  /// ve `stateChanged` hatası verir.
  Future<void> update(Listing listing) => _guard(() async {
    final rows = await _client
        .from('listings')
        .update(_editableColumns(listing))
        .eq('id', listing.id)
        .select('id');
    if (rows.isEmpty) throw const AppException(AppErrorCode.stateChanged);
  });

  Map<String, Object?> _editableColumns(Listing listing) => {
    'category_id': listing.categoryId,
    'title': listing.title,
    'description': listing.description,
    'price': listing.price,
    'capacity': listing.capacity,
    'delivery_mode': listing.deliveryMode.code,
    'location_text': listing.locationText,
  };

  Future<void> setStatus(String id, ListingStatus status) => _guard(
    () => _client.rpc<void>(
      'set_listing_status',
      params: {'p_listing_id': id, 'p_status': status.name},
    ),
  );

  /// Kullanıcının bütün ilanlarının [offset]. satırdan başlayan sayfası, en
  /// yeni üstte.
  Future<List<MyListing>> fetchMine(int offset) => _guard(() async {
    final rows = await _client
        .from('listings')
        .select(Listing.columns)
        .eq('owner_id', _userId)
        .order('created_at')
        .order('id')
        .range(offset, offset + _pageSize - 1);
    if (rows.isEmpty) return const [];

    final listings = rows.map(Listing.fromJson).toList();
    final bookings = await _client
        .from('bookings')
        .select('listing_id, status')
        .inFilter('listing_id', [for (final listing in listings) listing.id])
        .inFilter('status', ['requested', 'accepted', 'delivered']);
    int count(Listing listing, {required bool pending}) => bookings
        .where((row) => row['listing_id'] == listing.id)
        .where((row) => (row['status'] == 'requested') == pending)
        .length;

    return [
      for (final listing in listings)
        (
          listing: listing,
          pendingCount: count(listing, pending: true),
          activeCount: count(listing, pending: false),
        ),
    ];
  });

  /// Bütün kategoriler; ana kategoriler kendi aralarında, alt kategoriler
  /// kendi aralarında sıralıdır.
  Future<List<Category>> fetchCategories() async =>
      _categories ??= await _guard<List<Category>>(() async {
        final rows = await _client
            .from('categories')
            .select('id, parent_id, name, sort_order')
            .order('sort_order', ascending: true);
        return rows.map(Category.fromJson).toList();
      });

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AppException(AppErrorCode.unexpected);
    return id;
  }

  Future<T> _guard<T>(Future<T> Function() call) =>
      guard(call, onAccountSuspended: _auth.onAccountSuspended);
}
