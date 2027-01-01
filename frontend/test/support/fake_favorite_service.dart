import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/services/favorite_service.dart';

import 'fake_calls.dart';
import 'fake_listing_service.dart';

/// Ağa bağlanmayan [FavoriteService]. İlanlar [listings]'ten okunur.
class FakeFavoriteService with FakeCalls implements FavoriteService {
  FakeFavoriteService([FakeListingService? listings])
    : listings = listings ?? FakeListingService();

  final FakeListingService listings;

  /// Favorideki ilanların kimlikleri.
  final ids = <String>{};

  @override
  Future<List<Listing>> fetch(int offset) async {
    final page = listings.listings
        .where((listing) => ids.contains(listing.id))
        .where((listing) => listing.status == ListingStatus.active)
        .skip(offset)
        .take(20)
        .toList();
    await record('fetch', '$offset');
    return page;
  }

  @override
  Future<bool> hasAny() async {
    await record('hasAny');
    return ids.isNotEmpty;
  }

  @override
  Future<bool> isFavorite(String listingId) async {
    // Yanıt, isteğin gönderildiği andaki durumdur.
    final value = ids.contains(listingId);
    await record('isFavorite', listingId);
    return value;
  }

  @override
  Future<void> add(String listingId) async {
    await record('add', listingId);
    ids.add(listingId);
  }

  @override
  Future<void> remove(String listingId) async {
    await record('remove', listingId);
    ids.remove(listingId);
  }
}
