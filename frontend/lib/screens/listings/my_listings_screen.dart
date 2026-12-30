import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../services/app_services.dart';
import '../../services/listing_service.dart';
import '../../state/app_state.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import 'listing_detail_screen.dart';
import 'listing_fields.dart';
import 'listing_form_screen.dart';
import 'listing_list_item.dart';

/// SCR-009: kullanıcının kendi ilanları, bütün durumlarda.
class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen>
    with ReloadOnReturn {
  final _list = GlobalKey<PagedListState<MyListing>>();

  @override
  Future<void> reload() async => _list.currentState?.reload();

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  void _openForm() =>
      _open(ListingFormScreen(services: widget.services, state: widget.state));

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'İlanlarım',
      floatingButton: PrimaryButton(
        icon: Icons.add,
        label: 'İlan ver',
        onPressed: _openForm,
      ),
      body: PagedList<MyListing>(
        key: _list,
        load: widget.services.listings.fetchMine,
        idOf: (item) => item.listing.id,
        endSpace: PagedList.floatingButtonSpace,
        empty: MarginRow.empty(
          child: EmptyView(
            icon: Icons.search_off,
            text: 'Henüz ilanın yok.',
            actionLabel: 'İlan ver',
            onAction: _openForm,
          ),
        ),
        itemBuilder: (context, item, index) => ListingListItem(
          listing: item.listing,
          lines: _lines(item),
          divider: index > 0,
          now: widget.now,
          onTap: () => _open(
            ListingDetailScreen(
              services: widget.services,
              state: widget.state,
              listingId: item.listing.id,
            ),
          ),
        ),
      ),
    );
  }
}

List<String> _lines(MyListing item) {
  final listing = item.listing;
  return [
    '${listing.type.label} · ${listing.status.label}',
    if (item.pendingCount > 0) '${item.pendingCount} başvuru bekliyor',
    if (listing.type == ListingType.offer)
      'Kontenjan: ${capacityText(listing, item.activeCount)}',
  ];
}
