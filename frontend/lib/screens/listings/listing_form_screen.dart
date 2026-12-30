import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/economy_setting.dart';
import '../../models/listing.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../services/uuid.dart';
import '../../state/app_state.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_segment.dart';
import '../../widgets/app_select.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/text_validation.dart';
import 'listing_detail_screen.dart';
import 'listing_fields.dart';

/// SCR-008: ilan ver ya da ilanı düzenle. [listing] boşsa yeni ilandır.
class ListingFormScreen extends StatefulWidget {
  const ListingFormScreen({
    super.key,
    required this.services,
    required this.state,
    this.listing,
  });

  final AppServices services;
  final AppState state;
  final Listing? listing;

  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState extends State<ListingFormScreen> {
  static const double _gap = 14;

  /// Düzenlenen ilan; yeni ilanda `null`.
  late final Listing? _saved = widget.listing;

  /// Yeni ilanda işlem anahtarıdır; yeniden denemede de aynı kalır.
  late final String _id;

  late ListingType _type = _saved?.type ?? ListingType.request;
  late DeliveryMode _deliveryMode = _saved?.deliveryMode ?? DeliveryMode.online;
  late String? _categoryId = _saved?.categoryId;
  late final _title = TextEditingController(text: _saved?.title);
  late final _description = TextEditingController(text: _saved?.description);
  late final _price = TextEditingController(text: _saved?.price.toString());
  late final _capacity = TextEditingController(
    text: '${_saved?.capacity ?? 1}',
  );
  late final _location = TextEditingController(text: _saved?.locationText);
  final _locationLimit = CodePointLimitFormatter(100);

  /// Kategoriler; okunana kadar `null`.
  List<Category>? _categories;

  /// Tamamlanan işten yapılan kesintinin yüzdesi.
  int _feePercent = 0;
  AppException? _loadError;

  String? _titleError;
  String? _categoryError;
  String? _descriptionError;
  String? _priceError;
  String? _capacityError;
  String? _locationError;

  /// Yeni ilan gönderildi mi? Yanıtı gelmeyen gönderim kaydedilmiş olabilir ve
  /// kayıtlı ilanın türü değişmez.
  bool _sent = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _id = _saved?.id ?? newUuid();
    unawaited(_load());
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _capacity.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final categories = await widget.services.listings.fetchCategories();
      final settings = await widget.services.economy.fetchSettings();
      if (!mounted) return;
      setState(() {
        _categories = categories;
        _feePercent = settings[EconomySetting.platformFeePercent.key]!;
      });
    } on AppException catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  void _retry() {
    setState(() => _loadError = null);
    unawaited(_load());
  }

  /// Hataları yazar; form gönderilebiliyorsa gönderilecek ilanı döner.
  Listing? _validate() {
    const empty = 'Bu alanı doldur.';
    final titleLength = codePointLength(_title.text);
    final descriptionLength = codePointLength(_description.text);
    final price = readPrice(_price.text);
    final isOffer = _type == ListingType.offer;
    final capacity = isOffer ? readWholeNumber(_capacity.text) : 1;
    final location = trimAsciiSpace(_location.text);
    final needsLocation = _deliveryMode != DeliveryMode.online;

    setState(() {
      _titleError = switch (titleLength) {
        0 => empty,
        < 5 || > 80 => 'Başlık 5–80 karakter olmalı.',
        _ => null,
      };
      _categoryError = _categoryId == null ? empty : null;
      _descriptionError = switch (descriptionLength) {
        0 => empty,
        < 20 || > 2000 => 'Açıklama 20–2000 karakter olmalı.',
        _ => null,
      };
      _priceError = codePointLength(_price.text) == 0 ? empty : price.error;
      _capacityError = switch (capacity) {
        _ when isOffer && codePointLength(_capacity.text) == 0 => empty,
        null || < 1 || > Listing.maxCapacity =>
          'Kontenjan 1–${Listing.maxCapacity} arasında bir tam sayı olmalı.',
        _ => null,
      };
      _locationError = needsLocation && location.isEmpty ? 'Konumu yaz.' : null;
    });
    final hasError = [
      _titleError,
      _categoryError,
      _descriptionError,
      _priceError,
      _capacityError,
      _locationError,
    ].any((error) => error != null);
    if (hasError) return null;

    final profile = widget.state.profile!;
    return Listing(
      id: _id,
      ownerId: profile.id,
      type: _type,
      categoryId: _categoryId!,
      title: trimAsciiSpace(_title.text),
      description: trimAsciiSpace(_description.text),
      price: price.price!,
      capacity: capacity!,
      deliveryMode: _deliveryMode,
      locationText: needsLocation ? location : null,
      status: _saved?.status ?? ListingStatus.active,
      createdAt: _saved?.createdAt ?? DateTime.now(),
      owner: ListingOwner(
        id: profile.id,
        fullName: profile.fullName,
        avatarUrl: profile.avatarUrl,
        ratingAvg: profile.ratingAvg,
        ratingCount: profile.ratingCount,
        departmentName: profile.department.name,
        classYear: profile.classYear,
      ),
    );
  }

  Future<void> _submit() async {
    final listing = _validate();
    if (listing == null) return;
    setState(() {
      _busy = true;
      _sent = true;
    });
    try {
      await _save(listing);
      if (!mounted) return;
      showMessage(
        context,
        _saved == null ? 'İlanın yayında.' : 'İlanın güncellendi.',
      );
      _close();
    } on AppException catch (error) {
      if (!mounted) return;
      switch (error.code) {
        case AppErrorCode.stateChanged:
          // İlan bu arada kaldırılmış; güncel hâlini detay ekranı gösterir.
          showError(context, error);
          _close();
        case AppErrorCode.capacityFull:
          setState(() {
            _busy = false;
            _capacityError = 'Kontenjan, süren iş sayısından az olamaz.';
          });
        default:
          setState(() => _busy = false);
          showError(context, error);
      }
    }
  }

  Future<void> _save(Listing listing) async {
    final listings = widget.services.listings;
    if (_saved != null) return listings.update(listing);
    try {
      await listings.create(listing);
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
      // İlan, yanıtı gelmeyen önceki denemede kaydedilmiş; son içerik yazılır.
      await listings.update(listing);
    }
  }

  /// Düzenlemede altta duran detaya döner, yeni ilanda detayı formun yerine
  /// açar. Gönderirken geri dönüldüyse açık ekrana dokunmaz.
  void _close() {
    if (!ModalRoute.of(context)!.isCurrent) return;
    if (_saved != null) return Navigator.pop(context);
    unawaited(
      Navigator.pushReplacement(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ListingDetailScreen(
            services: widget.services,
            state: widget.state,
            listingId: _id,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _saved == null ? 'İlan ver' : 'İlanı düzenle';
    final categories = _categories;
    if (categories == null) {
      return PageScaffold.list(
        title: title,
        body: _loadError == null
            ? const LoadingView()
            : ErrorView(error: _loadError!, onRetry: _retry),
      );
    }

    final isOffer = _type == ListingType.offer;
    return PageScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _gap,
        children: [
          AppSegment<ListingType>(
            options: const [
              SelectOption(
                value: ListingType.request,
                label: 'Yardım istiyorum',
              ),
              SelectOption(value: ListingType.offer, label: 'Yardım ediyorum'),
            ],
            value: _type,
            onChanged: (type) => setState(() => _type = type),
            enabled: _saved == null && !_sent,
          ),
          AppInput(
            label: 'Başlık',
            controller: _title,
            maxLength: 80,
            error: _titleError,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
          ),
          AppSelect<String>(
            label: 'Kategori',
            options: categoryOptions(categories),
            value: _categoryId,
            onChanged: (id) => setState(() => _categoryId = id),
            error: _categoryError,
            enabled: !_busy,
          ),
          AppInput(
            label: 'Açıklama',
            controller: _description,
            maxLength: 2000,
            maxLines: 4,
            error: _descriptionError,
            enabled: !_busy,
          ),
          AppInput(
            label: 'Kredi',
            controller: _price,
            helper: isOffer
                ? 'Her iş tamamlanınca %$_feePercent kesintiyle hesabına '
                      'geçer.'
                : 'Birini kabul ettiğinde bakiyenden ayrılır.',
            error: _priceError,
            enabled: !_busy,
            keyboardType: TextInputType.number,
          ),
          if (isOffer)
            AppInput(
              label: 'Kontenjan',
              controller: _capacity,
              helper: 'Aynı anda kaç kişiye yardım edebilirsin?',
              error: _capacityError,
              enabled: !_busy,
              keyboardType: TextInputType.number,
            ),
          AppSegment<DeliveryMode>(
            label: 'Yapılış şekli',
            options: [
              for (final mode in DeliveryMode.values)
                SelectOption(value: mode, label: mode.label),
            ],
            value: _deliveryMode,
            onChanged: (mode) => setState(() => _deliveryMode = mode),
            enabled: !_busy,
          ),
          if (_deliveryMode != DeliveryMode.online)
            AppInput(
              label: 'Konum',
              controller: _location,
              hint: 'Ör. Merkez kütüphane, 2. kat',
              inputFormatters: [_locationLimit],
              error: _locationError,
              enabled: !_busy,
            ),
          PrimaryButton(
            label: _saved == null ? 'Yayınla' : 'Kaydet',
            loading: _busy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
