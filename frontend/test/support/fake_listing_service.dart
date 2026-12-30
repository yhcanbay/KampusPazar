import 'package:kampusmentor/models/category.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/listing_service.dart';

import 'fake_calls.dart';

const categories = [
  Category(id: 'c1', parentId: null, name: 'Dersler', sortOrder: 1),
  Category(id: 'c11', parentId: 'c1', name: 'Matematik', sortOrder: 1),
  Category(id: 'c2', parentId: null, name: 'Ödev ve proje', sortOrder: 2),
  Category(id: 'c12', parentId: 'c1', name: 'Programlama', sortOrder: 4),
];

const selinOwner = ListingOwner(
  id: 'selin',
  fullName: 'Selin Koç',
  avatarUrl: null,
  ratingAvg: 4.8,
  ratingCount: 12,
  departmentName: 'Matematik',
  classYear: 4,
);

const elifOwner = ListingOwner(
  id: 'elif',
  fullName: 'Elif Aydın',
  avatarUrl: null,
  ratingAvg: 4.8,
  ratingCount: 5,
  departmentName: 'Bilgisayar Mühendisliği',
  classYear: 3,
);

/// Örnek A ilanı; verilen alanları değişir.
Listing calculus({
  String id = 'a',
  ListingOwner owner = selinOwner,
  ListingType type = ListingType.offer,
  String title = 'Calculus 1-2 eğitimi veriyorum',
  int price = 30,
  int capacity = 1,
  DeliveryMode deliveryMode = DeliveryMode.inPerson,
  String? locationText = 'Merkez kütüphane, 2. kat',
  ListingStatus status = ListingStatus.active,
  DateTime? createdAt,
}) => Listing(
  id: id,
  ownerId: owner.id,
  type: type,
  categoryId: 'c11',
  title: title,
  description: 'Limit, türev ve integral konularını örneklerle anlatıyorum.',
  price: price,
  capacity: capacity,
  deliveryMode: deliveryMode,
  locationText: locationText,
  status: status,
  createdAt: createdAt ?? DateTime(2026, 12, 20, 12, 10),
  owner: owner,
);

/// Örnek B ilanı; verilen alanları değişir.
Listing java({
  String id = 'b',
  ListingOwner owner = elifOwner,
  int price = 20,
  ListingStatus status = ListingStatus.active,
}) => Listing(
  id: id,
  ownerId: owner.id,
  type: ListingType.request,
  categoryId: 'c12',
  title: 'Java ödevinde hata ayıklama',
  description: 'Döngüyü birlikte inceleyelim.',
  price: price,
  capacity: 1,
  deliveryMode: DeliveryMode.online,
  locationText: null,
  status: status,
  createdAt: DateTime(2026, 12, 20, 13, 5),
  owner: owner,
);

/// Ağa bağlanmayan [ListingService]. İlanları bellekte tutar.
class FakeListingService with FakeCalls implements ListingService {
  /// En yeni ilan başta.
  List<Listing> listings = [];
  Map<String, int> pendingCounts = {};
  Map<String, int> activeCounts = {};

  /// Kullanıcının açık rezervasyonu olan ilanlar.
  Set<String> openBookings = {};

  /// Süzgeçleri uygulamaz; hangi süzgeçle çağrıldığını yazar.
  @override
  Future<List<Listing>> search(
    String text,
    ListingType? type,
    ListingFilter filter,
    int offset,
  ) async {
    await record(
      'search',
      [
        text,
        type?.name,
        filter.categoryId,
        filter.deliveryMode?.name,
        filter.universityId,
        filter.minPrice,
        filter.maxPrice,
        offset,
      ].map((value) => value ?? '').join('|'),
    );
    return listings.skip(offset).take(20).toList();
  }

  @override
  Future<Listing?> fetchListing(String id) async {
    await record('fetchListing', id);
    return listings.where((listing) => listing.id == id).firstOrNull;
  }

  @override
  Future<int> fetchActiveCount(String id) async {
    await record('fetchActiveCount', id);
    return activeCounts[id] ?? 0;
  }

  @override
  Future<String?> fetchMyOpenBooking(String listingId) async {
    await record('fetchMyOpenBooking', listingId);
    return openBookings.contains(listingId) ? 'booking' : null;
  }

  @override
  Future<void> create(Listing listing) async {
    final exists = listings.any((other) => other.id == listing.id);
    // Bağlantı hatasında ekleme yapılmış, yalnız yanıtı kaybolmuştur.
    final replyLost = failures['create'] == AppErrorCode.network;
    if (!exists && replyLost) listings.insert(0, listing);
    await record('create', _text(listing));
    if (exists) throw const AppException(AppErrorCode.alreadyExists);
    if (!replyLost) listings.insert(0, listing);
  }

  @override
  Future<void> update(Listing listing) async {
    await record('update', _text(listing));
    final index = listings.indexWhere((other) => other.id == listing.id);
    if (index < 0 || listings[index].status == ListingStatus.removed) {
      throw const AppException(AppErrorCode.stateChanged);
    }
    listings[index] = listing;
  }

  @override
  Future<void> setStatus(String id, ListingStatus status) async {
    await record('setStatus', '$id|${status.name}');
    final index = listings.indexWhere((listing) => listing.id == id);
    listings[index] = withStatus(listings[index], status);
  }

  @override
  Future<List<MyListing>> fetchMine(int offset) async {
    await record('fetchMine', '$offset');
    return [
      for (final listing in listings.skip(offset).take(20))
        (
          listing: listing,
          pendingCount: pendingCounts[listing.id] ?? 0,
          activeCount: activeCounts[listing.id] ?? 0,
        ),
    ];
  }

  @override
  Future<List<Category>> fetchCategories() async {
    await record('fetchCategories');
    return categories;
  }

  /// Kimlik yazılmaz; yeni ilanınki her seferinde başkadır.
  String _text(Listing listing) => [
    listing.type.name,
    listing.title,
    listing.categoryId,
    listing.description,
    listing.price,
    listing.capacity,
    listing.deliveryMode.name,
    listing.locationText ?? '',
  ].join('|');
}

Listing withStatus(Listing listing, ListingStatus status) => Listing(
  id: listing.id,
  ownerId: listing.ownerId,
  type: listing.type,
  categoryId: listing.categoryId,
  title: listing.title,
  description: listing.description,
  price: listing.price,
  capacity: listing.capacity,
  deliveryMode: listing.deliveryMode,
  locationText: listing.locationText,
  status: status,
  createdAt: listing.createdAt,
  owner: listing.owner,
);
