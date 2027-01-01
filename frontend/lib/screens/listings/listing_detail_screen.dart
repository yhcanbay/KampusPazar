import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/economy_setting.dart';
import '../../models/listing.dart';
import '../../models/report_group.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/more_menu.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/person_row.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import '../bookings/booking_detail_screen.dart';
import '../moderation/report_sheet.dart';
import '../profile/user_profile_screen.dart';
import 'apply_sheet.dart';
import 'listing_fields.dart';
import 'listing_form_screen.dart';

/// Ekranın gösterdiği bilgiler.
typedef _Details = ({
  Listing listing,

  /// "Dersler › Matematik"
  String category,

  /// Dolu yer sayısı.
  int activeCount,

  /// Kullanıcının bu ilandaki açık rezervasyonunun kimliği.
  String? openBookingId,

  /// Tamamlanan işten yapılan kesintinin yüzdesi.
  int feePercent,
  bool isFavorite,
});

/// SCR-007: ilan detayı ve başvuru.
class ListingDetailScreen extends StatefulWidget {
  const ListingDetailScreen({
    super.key,
    required this.services,
    required this.state,
    required this.listingId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final String listingId;
  final Clock now;

  @override
  State<ListingDetailScreen> createState() => _ListingDetailScreenState();
}

class _ListingDetailScreenState extends State<ListingDetailScreen>
    with ReloadOnReturn {
  static const _title = 'İlan';

  _Details? _details;

  /// İlan okunamıyor: silinmiş ya da bu kullanıcıya görünmüyor.
  bool _missing = false;
  AppException? _error;

  /// Gönderilen okumaların sayısı; yalnız sonuncusunun yanıtı gösterilir.
  int _requests = 0;
  bool _changingStatus = false;

  /// Kalbin görünen durumu; dokununca sunucunun yanıtı beklenmeden değişir.
  bool _isFavorite = false;
  bool _savingFavorite = false;

  /// Kalbe dokunma sayısı. Dokunmadan önce gönderilmiş okumanın yanıtı kalbi
  /// geri çevirmez.
  int _favoriteTaps = 0;

  @override
  void initState() {
    super.initState();
    unawaited(reload());
  }

  @override
  Future<void> reload() async {
    final request = ++_requests;
    final favoriteTaps = _favoriteTaps;
    try {
      final details = await _fetch();
      if (!mounted || request != _requests) return;
      setState(() {
        _details = details;
        _missing = details == null;
        _error = null;
        if (details != null &&
            !_savingFavorite &&
            favoriteTaps == _favoriteTaps) {
          _isFavorite = details.isFavorite;
        }
      });
    } on AppException catch (error) {
      if (!mounted || request != _requests) return;
      if (_details == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    }
  }

  Future<_Details?> _fetch() async {
    final listings = widget.services.listings;
    final listing = await listings.fetchListing(widget.listingId);
    if (listing == null) return null;

    late String category;
    late int activeCount;
    late String? openBookingId;
    late int feePercent;
    late bool isFavorite;
    await Future.wait([
      listings.fetchCategories().then(
        (categories) => category = categories
            .firstWhere((category) => category.id == listing.categoryId)
            .pathIn(categories),
      ),
      listings
          .fetchActiveCount(listing.id)
          .then((count) => activeCount = count),
      listings.fetchMyOpenBooking(listing.id).then((id) => openBookingId = id),
      widget.services.economy.fetchSettings().then(
        (settings) =>
            feePercent = settings[EconomySetting.platformFeePercent.key]!,
      ),
      widget.services.favorites
          .isFavorite(listing.id)
          .then((value) => isFavorite = value),
    ]);
    return (
      listing: listing,
      category: category,
      activeCount: activeCount,
      openBookingId: openBookingId,
      feePercent: feePercent,
      isFavorite: isFavorite,
    );
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(reload());
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  void _backToListings() {
    Navigator.popUntil(context, (route) => route.isFirst);
    widget.state.selectTab(AppState.listingsTab);
  }

  Future<void> _toggleFavorite() async {
    if (_savingFavorite) return;
    final value = !_isFavorite;
    _savingFavorite = true;
    _favoriteTaps++;
    setState(() => _isFavorite = value);
    final favorites = widget.services.favorites;
    try {
      await (value
          ? favorites.add(widget.listingId)
          : favorites.remove(widget.listingId));
    } on AppException catch (error) {
      if (mounted) {
        setState(() => _isFavorite = !value);
        showError(context, error);
      }
    }
    _savingFavorite = false;
  }

  Future<void> _changeStatus(ListingStatus status) async {
    if (_changingStatus) return;
    if (status == ListingStatus.closed) {
      final confirmed = await confirmAction(
        context,
        question: 'İlan kapatılsın mı?',
        detail: 'Bekleyen başvurular reddedilir.',
        confirmLabel: 'Kapat',
      );
      if (!confirmed || !mounted) return;
    }
    _changingStatus = true;
    try {
      await widget.services.listings.setStatus(widget.listingId, status);
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    }
    _changingStatus = false;
    if (mounted) await reload();
  }

  void _openApplySheet(_Details details) => unawaited(
    showAppSheet<void>(
      context,
      (_) => ApplySheet(
        state: widget.state,
        listing: details.listing,
        feePercent: details.feePercent,
        onApply: (note) => _apply(details.listing, note),
      ),
    ),
  );

  /// Pencereyi kapatan sonuçları burada bildirir, ötekileri pencereye iletir.
  Future<void> _apply(Listing listing, String note) async {
    try {
      await widget.services.bookings.apply(listing.id, listing.price, note);
      if (mounted) showMessage(context, 'Başvurun gönderildi.');
    } on AppException catch (error) {
      if (error.code == AppErrorCode.priceChanged) {
        if (mounted) {
          showMessage(
            context,
            'İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur.',
          );
        }
      } else if (error.code == AppErrorCode.stateChanged) {
        if (mounted) showError(context, error);
      } else {
        rethrow;
      }
    }
    unawaited(widget.state.refreshBalance());
    if (mounted) unawaited(reload());
  }

  @override
  Widget build(BuildContext context) {
    if (_missing) {
      return PageScaffold(
        title: _title,
        onRefresh: reload,
        body: Align(
          alignment: Alignment.topLeft,
          child: EmptyView(
            icon: Icons.search_off,
            text: 'Bu ilan artık yayında değil.',
            actionLabel: 'İlanlara dön',
            onAction: _backToListings,
          ),
        ),
      );
    }
    final details = _details;
    if (details == null) {
      return PageScaffold.list(
        title: _title,
        body: _error == null
            ? const LoadingView()
            : ErrorView(error: _error!, onRetry: _retry),
      );
    }

    final listing = details.listing;
    final isOwner = listing.ownerId == widget.state.profile?.id;
    final isRemoved = listing.status == ListingStatus.removed;
    return PageScaffold(
      title: _title,
      onRefresh: reload,
      actions: [
        if (!isRemoved && isOwner)
          _StatusMenu(details: details, onSelected: _changeStatus),
        if (!isRemoved && !isOwner) ...[
          IconButton(
            onPressed: _toggleFavorite,
            tooltip: _isFavorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
            icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border),
          ),
          MoreMenu({
            'Şikâyet et': () => showReportSheet(
              context,
              widget.services.moderation,
              ReportTarget.listing,
              listing.id,
            ),
          }),
        ],
      ],
      bottom: [?_mainButton(details, isOwner: isOwner)],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          _Heading(listing: listing, now: widget.now),
          if (isOwner && isRemoved)
            Text(
              'Bu ilan moderatör tarafından kaldırıldı.',
              style: AppText.body.copyWith(color: AppColors.text),
            ),
          _InfoRows(details),
          _Description(listing.description),
          PersonRow(
            person: listing.owner,
            photos: widget.services.photos,
            onTap: () => _open(
              UserProfileScreen(
                services: widget.services,
                state: widget.state,
                userId: listing.ownerId,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _mainButton(_Details details, {required bool isOwner}) {
    final listing = details.listing;
    if (isOwner) {
      return listing.status == ListingStatus.removed
          ? null
          : PrimaryButton(
              label: 'Düzenle',
              onPressed: () => _open(
                ListingFormScreen(
                  services: widget.services,
                  state: widget.state,
                  listing: listing,
                ),
              ),
            );
    }
    if (details.openBookingId case final bookingId?) {
      return PrimaryButton(
        label: 'Başvurunu gör',
        onPressed: () => _open(
          BookingDetailScreen(
            services: widget.services,
            state: widget.state,
            bookingId: bookingId,
          ),
        ),
      );
    }
    if (listing.status != ListingStatus.active) return null;
    return PrimaryButton(
      label: switch (listing.type) {
        ListingType.offer => 'Başvur',
        ListingType.request => 'Yardım etmek istiyorum',
      },
      onPressed: () => _openApplySheet(details),
    );
  }
}

/// İlan sahibinin üç nokta menüsü.
class _StatusMenu extends StatelessWidget {
  const _StatusMenu({required this.details, required this.onSelected});

  final _Details details;
  final ValueChanged<ListingStatus> onSelected;

  @override
  Widget build(BuildContext context) {
    final listing = details.listing;
    // Süren işi olan istek ilanı ikinci kez yardımcı aramaz.
    final canReopen =
        listing.type == ListingType.offer || details.activeCount == 0;
    return PopupMenuButton<ListingStatus>(
      icon: const Icon(Icons.more_vert),
      tooltip: 'Diğer seçenekler',
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => [
        if (listing.status == ListingStatus.active)
          const PopupMenuItem(
            value: ListingStatus.paused,
            child: Text('Duraklat'),
          ),
        if (listing.status == ListingStatus.paused)
          const PopupMenuItem(
            value: ListingStatus.active,
            child: Text('Yayınla'),
          ),
        if (listing.status == ListingStatus.closed)
          PopupMenuItem(
            value: ListingStatus.active,
            enabled: canReopen,
            child: const Text('Yeniden aç'),
          )
        else
          const PopupMenuItem(
            value: ListingStatus.closed,
            child: Text('Kapat'),
          ),
      ],
    );
  }
}

/// Tür, tarih ve durum; altında başlık ve kredi.
class _Heading extends StatelessWidget {
  const _Heading({required this.listing, required this.now});

  final Listing listing;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    final status = listing.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Text(
          [
            listing.type.label,
            inlineDate(listing.createdAt, now: now),
            if (status == ListingStatus.paused ||
                status == ListingStatus.closed)
              status.label,
          ].join(' · '),
          style: AppText.secondary.copyWith(color: AppColors.textSecondary),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  listing.title,
                  style: AppText.title.copyWith(color: AppColors.primary),
                ),
              ),
            ),
            CreditCircle(listing.price),
          ],
        ),
      ],
    );
  }
}

class _InfoRows extends StatelessWidget {
  const _InfoRows(this.details);

  final _Details details;

  @override
  Widget build(BuildContext context) {
    final listing = details.listing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoRow('Kategori', [details.category]),
        InfoRow('Yapılış şekli', [listing.deliveryMode.label]),
        if (listing.locationText case final location?)
          InfoRow('Konum', [location]),
        if (listing.type == ListingType.offer)
          InfoRow('Kontenjan', [capacityText(listing, details.activeCount)]),
      ],
    );
  }
}

class _Description extends StatelessWidget {
  const _Description(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Açıklama',
            style: AppText.section.copyWith(color: AppColors.text),
          ),
        ),
        Text(text, style: AppText.body.copyWith(color: AppColors.text)),
      ],
    );
  }
}
