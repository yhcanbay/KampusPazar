import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/reload_on_return.dart';
import 'listing_detail_screen.dart';
import 'listing_list_item.dart';

/// SCR-010: kullanıcının yayındaki favori ilanları, en yeni ilan üstte.
/// Favoriden çıkarma ilan detayındadır.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<Listing>>();

  /// Liste boş, ama kullanıcının yayında olmayan favorisi var.
  bool _hasHidden = false;

  @override
  Future<void> reload() async => _list.currentState?.reload();

  Future<List<Listing>> _load(int offset) async {
    final favorites = widget.services.favorites;
    final page = await favorites.fetch(offset);
    if (offset == 0 && page.isEmpty) {
      final hasHidden = await favorites.hasAny();
      if (mounted) setState(() => _hasHidden = hasHidden);
    }
    return page;
  }

  void _openListing(Listing listing) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ListingDetailScreen(
          services: widget.services,
          state: widget.state,
          listingId: listing.id,
        ),
      ),
    ),
  );

  void _browseListings() {
    Navigator.popUntil(context, (route) => route.isFirst);
    widget.state.selectTab(AppState.listingsTab);
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'Favoriler',
      body: PagedList<Listing>(
        key: _list,
        load: _load,
        idOf: (listing) => listing.id,
        empty: MarginRow.empty(
          child: EmptyView(
            icon: Icons.favorite_border,
            text: _hasHidden
                ? 'Favori ilanların şu an yayında değil. Yeniden yayınlanınca '
                      'burada görünür.'
                : 'Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, '
                      'burada görünsün.',
            actionLabel: 'İlanlara göz at',
            onAction: _browseListings,
          ),
        ),
        itemBuilder: (context, listing, index) => ListingListItem(
          listing: listing,
          divider: index > 0,
          now: widget.now,
          onTap: () => _openListing(listing),
        ),
      ),
    );
  }
}
