import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/count_badge.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/margin_row.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/text_validation.dart';
import 'filter_sheet.dart';
import 'listing_detail_screen.dart';
import 'listing_form_screen.dart';
import 'listing_list_item.dart';

/// SCR-006: ilanlar; İlanlar sekmesidir.
class ListingsScreen extends StatefulWidget {
  const ListingsScreen({
    super.key,
    required this.services,
    required this.state,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final Clock now;

  @override
  State<ListingsScreen> createState() => _ListingsScreenState();
}

class _ListingsScreenState extends State<ListingsScreen> with ReloadOnReturn {
  final _search = TextEditingController();

  /// Uygulanmış arama; alanda yazıp aranmayan metin sayılmaz.
  String _text = '';
  ListingType? _type;
  var _filter = const ListingFilter();

  /// Ortak durumdan gelip uygulanmış son istek.
  ListingsRequest? _request;

  /// Arama ya da filtre değişince yenilenir; liste baştan yüklenir.
  var _list = GlobalKey<PagedListState<Listing>>();
  bool _openingFilter = false;

  bool get _isFiltered =>
      _text.isNotEmpty || _type != null || _filter.count > 0;

  @override
  void initState() {
    super.initState();
    _request = widget.state.listingsRequest;
    _type = _request?.type;
    widget.state.addListener(_applyRequest);
  }

  @override
  void dispose() {
    widget.state.removeListener(_applyRequest);
    _search.dispose();
    super.dispose();
  }

  @override
  Future<void> reload() async => _list.currentState?.reload();

  void _applyRequest() {
    final request = widget.state.listingsRequest;
    if (request == null || request == _request) return;
    _request = request;
    _reset(request.type);
  }

  /// Aramayı ve filtreleri temizler, tür seçimini [type] yapar.
  void _reset(ListingType? type) {
    _search.clear();
    _query(() {
      _text = '';
      _type = type;
      _filter = const ListingFilter();
    });
  }

  /// Sorguyu değiştirir ve listeyi baştan yükler.
  void _query(VoidCallback change) => setState(() {
    change();
    _list = GlobalKey();
  });

  Future<void> _openFilter() async {
    if (_openingFilter) return;
    _openingFilter = true;
    // Pencere kapanınca klavye yeniden açılmasın.
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final categories = await widget.services.listings.fetchCategories();
      final universities = await widget.services.auth.fetchUniversities();
      if (!mounted) return;
      final filter = await showFilterSheet(
        context,
        filter: _filter,
        categories: categories,
        universities: universities,
      );
      if (mounted && filter != null) _query(() => _filter = filter);
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    } finally {
      _openingFilter = false;
    }
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  void _openForm() =>
      _open(ListingFormScreen(services: widget.services, state: widget.state));

  @override
  Widget build(BuildContext context) {
    return PageScaffold.list(
      title: 'İlanlar',
      actions: [
        NotificationBell(services: widget.services, state: widget.state),
      ],
      floatingButton: PrimaryButton(
        icon: Icons.add,
        label: 'İlan ver',
        onPressed: _openForm,
      ),
      body: Column(
        children: [
          _searchSection(),
          Expanded(
            child: PagedList<Listing>(
              key: _list,
              load: (offset) => widget.services.listings.search(
                _text,
                _type,
                _filter,
                offset,
              ),
              idOf: (listing) => listing.id,
              endSpace: PagedList.floatingButtonSpace,
              empty: MarginRow.empty(
                child: _isFiltered
                    ? EmptyView(
                        icon: Icons.search_off,
                        text: 'Aramana uyan ilan yok.',
                        actionLabel: 'Filtreleri temizle',
                        onAction: () => _reset(null),
                      )
                    : EmptyView(
                        icon: Icons.search_off,
                        text: 'Henüz ilan yok.',
                        actionLabel: 'İlan ver',
                        onAction: _openForm,
                      ),
              ),
              itemBuilder: (context, listing, index) => ListingListItem(
                listing: listing,
                divider: index > 0,
                now: widget.now,
                onTap: () => _open(
                  ListingDetailScreen(
                    services: widget.services,
                    state: widget.state,
                    listingId: listing.id,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Arama alanı, filtre düğmesi ve tür seçimi; liste kayarken yerinde kalır.
  Widget _searchSection() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.navBorder, width: AppSize.line),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.xl,
          vertical: AppSpace.md,
        ),
        child: Column(
          spacing: AppSpace.md,
          children: [
            Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: AppInput(
                    controller: _search,
                    hint: 'İlanlarda ara',
                    textInputAction: TextInputAction.search,
                    onSubmitted: (text) =>
                        _query(() => _text = trimAsciiSpace(text)),
                  ),
                ),
                _FilterButton(count: _filter.count, onPressed: _openFilter),
              ],
            ),
            AppSegment<ListingType?>(
              options: const [
                SelectOption(value: null, label: 'Hepsi'),
                SelectOption(value: ListingType.request, label: 'İstekler'),
                SelectOption(value: ListingType.offer, label: 'Teklifler'),
              ],
              value: _type,
              onChanged: (type) => _query(() => _type = type),
            ),
          ],
        ),
      ),
    );
  }
}

/// İkincil düğme görünümünde kare; üstünde seçili filtrelerin sayısı.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Filtrele',
      style: const ButtonStyle(
        fixedSize: WidgetStatePropertyAll(Size.square(AppSize.touch)),
        backgroundColor: WidgetStatePropertyAll(AppColors.surface),
        side: WidgetStatePropertyAll(
          BorderSide(color: AppColors.primary, width: AppSize.line),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
          ),
        ),
      ),
      icon: CountBadge.over(count, child: const Icon(Icons.tune)),
    );
  }
}
