import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../models/booking_view.dart';
import '../../models/economy_setting.dart';
import '../../services/app_exception.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/error_view.dart';
import '../../widgets/format.dart';
import '../../widgets/loading_view.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/person_row.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../chat/chat_screen.dart';
import '../listings/listing_detail_screen.dart';
import '../profile/user_profile_screen.dart';
import 'dispute_sheet.dart';
import 'review_sheet.dart';

/// Ekranın gösterdiği bilgiler.
typedef _Details = ({
  Booking booking,

  /// İlanın dolu yer sayısı; yalnız başvuru kabul edilebilirken okunur.
  int activeCount,

  /// Teslim edilen işin kendiliğinden tamamlanma süresi, saat; yalnız
  /// kullanıcının onayı beklenirken okunur.
  int autoCompleteHours,
});

/// SCR-012: rezervasyon detayı ve işlemleri.
class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({
    super.key,
    required this.services,
    required this.state,
    required this.bookingId,
    this.openReview = false,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final String bookingId;

  /// Kullanıcı değerlendirebiliyorsa değerlendirme penceresi açık gelir.
  final bool openReview;
  final Clock now;

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen>
    with ReloadOnReturn {
  static const _title = 'Rezervasyon';

  /// Oturum kapanırken ekran bir kare daha çizilebilir; o sırada profil boştur.
  late final String _userId;

  _Details? _details;
  AppException? _error;

  /// Gönderilen okumaların sayısı; yalnız sonuncusunun yanıtı gösterilir.
  int _requests = 0;

  /// Süren işlem; bitene kadar öteki düğmeler pasiftir.
  BookingAction? _running;

  /// Pencere ya da onay sorusu açık mı? Hızlı ikinci dokunuş yenisini açmasın.
  bool _asking = false;

  /// Sohbetin kimliği aranıyor mu?
  bool _openingChat = false;

  BookingView? get _view => switch (_details) {
    final details? => BookingView(details.booking, _userId),
    null => null,
  };

  /// [Kabul et]'in pasif olma nedeni; engel yoksa `null`.
  String? get _acceptBlocker => _view?.acceptBlocker(
    balance: widget.state.balance,
    activeCount: _details!.activeCount,
  );

  @override
  void initState() {
    super.initState();
    _userId = widget.state.profile!.id;
    unawaited(reload());
  }

  /// Rezervasyonu ve bakiyeyi birlikte yeniler; ilan satırı ve [Kabul et]'in
  /// pasif olması ikisine de bağlıdır.
  @override
  Future<void> reload() async {
    final request = ++_requests;
    final balance = widget.state.refreshBalance();
    try {
      final details = await _fetch();
      await balance;
      if (!mounted || request != _requests) return;
      final isFirst = _details == null;
      setState(() {
        _details = details;
        _error = null;
      });
      if (isFirst && widget.openReview && _view!.canReview) _openReviewSheet();
    } on AppException catch (error) {
      if (!mounted || request != _requests) return;
      if (_details == null) {
        setState(() => _error = error);
      } else {
        showError(context, error);
      }
    }
  }

  Future<_Details> _fetch() async {
    final services = widget.services;
    final booking = await services.bookings.fetchBooking(widget.bookingId);
    if (booking == null) throw const AppException(AppErrorCode.unexpected);

    var activeCount = 0;
    var autoCompleteHours = 0;
    final actions = BookingView(booking, _userId).actions;
    if (actions.contains(BookingAction.accept)) {
      activeCount = await services.listings.fetchActiveCount(booking.listingId);
    }
    if (actions.contains(BookingAction.confirmReceived)) {
      final settings = await services.economy.fetchSettings();
      autoCompleteHours = settings[EconomySetting.autoCompleteHours.key]!;
    }
    return (
      booking: booking,
      activeCount: activeCount,
      autoCompleteHours: autoCompleteHours,
    );
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(reload());
  }

  void _open(Widget screen) => unawaited(
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
  );

  Future<void> _openChat() async {
    if (_openingChat) return;
    _openingChat = true;
    try {
      final id = await widget.services.chat.findConversation(_view!.other.id);
      // Sohbet ilk başvuruyla açılır; rezervasyon varken bulunmaması hatadır.
      if (id == null) throw const AppException(AppErrorCode.unexpected);
      if (!mounted) return;
      openChat(
        context,
        services: widget.services,
        state: widget.state,
        conversationId: id,
      );
    } on AppException catch (error) {
      if (mounted) showError(context, error);
    } finally {
      _openingChat = false;
    }
  }

  Future<void> _onAction(BookingAction action) async {
    if (action == BookingAction.dispute) return _openDisputeSheet();
    if (action == BookingAction.review) return _openReviewSheet();
    if (_asking) return;
    final confirmation = _view!.confirmation(action)!;
    _asking = true;
    final confirmed = await confirmAction(
      context,
      question: confirmation.question,
      detail: confirmation.detail,
      confirmLabel: confirmation.confirmLabel,
    );
    _asking = false;
    if (confirmed && mounted) await _run(action, confirmation.success);
  }

  Future<void> _run(BookingAction action, String success) async {
    setState(() => _running = action);
    AppException? failure;
    try {
      await _call(action);
      // Bu işlemden sonra açılan pencere mesajı örterdi; sonucu kendisi yazar.
      if (mounted && action != BookingAction.confirmReceived) {
        showMessage(context, success);
      }
    } on AppException catch (error) {
      failure = error;
      if (mounted && !_isBlocking(error)) showError(context, error);
    }
    await _finish();
    if (!mounted) return;
    if (failure == null) {
      if (action == BookingAction.confirmReceived) {
        _openReviewSheet(result: success);
      }
    } else if (_isBlocking(failure) && _acceptBlocker == null) {
      showError(context, failure);
    }
  }

  /// Kontenjan dolu ya da bakiye yetmiyor. Bunu, ekran yenilenince pasif
  /// düğmenin üstündeki metin söyler; ayrıca mesaj gerekmez.
  bool _isBlocking(AppException error) =>
      error.code == AppErrorCode.capacityFull ||
      error.code == AppErrorCode.insufficientBalance;

  /// İşlemden sonra ekranı yeniler. Eski durumun düğmeleri, yenisi gelene kadar
  /// yeniden açılmaz.
  Future<void> _finish() async {
    if (mounted) await reload();
    if (mounted) setState(() => _running = null);
  }

  Future<void> _call(BookingAction action) {
    final bookings = widget.services.bookings;
    final id = widget.bookingId;
    return switch (action) {
      BookingAction.accept => bookings.accept(id),
      BookingAction.reject => bookings.reject(id),
      BookingAction.withdraw || BookingAction.cancel => bookings.cancel(id),
      BookingAction.markDelivered => bookings.markDelivered(id),
      BookingAction.confirmReceived => bookings.confirmReceived(id),
      BookingAction.dispute || BookingAction.review => throw StateError(
        'Kendi penceresinden gönderilir',
      ),
    };
  }

  void _openDisputeSheet() => _openSheet(
    DisputeSheet(
      booking: _details!.booking,
      onSubmit: (reason) => _submit(
        BookingAction.dispute,
        () => widget.services.bookings.openDispute(widget.bookingId, reason),
        success: 'İtirazın alındı.',
      ),
    ),
  );

  /// [result], pencereyi kendiliğinden açan işlemin sonucudur.
  void _openReviewSheet({String? result}) {
    final other = _view!.other;
    _openSheet(
      ReviewSheet(
        result: result,
        name: other.fullName,
        onSubmit: (rating, comment) => _submit(
          BookingAction.review,
          () => widget.services.bookings.addReview(
            widget.bookingId,
            other.id,
            rating,
            comment,
          ),
          success: 'Değerlendirmen gönderildi.',
        ),
      ),
    );
  }

  void _openSheet(Widget sheet) {
    if (_asking) return;
    _asking = true;
    unawaited(
      showAppSheet<void>(
        context,
        (_) => sheet,
      ).whenComplete(() => _asking = false),
    );
  }

  /// Pencereyi kapatan sonuçları burada bildirir, ötekileri pencereye iletir.
  Future<void> _submit(
    BookingAction action,
    Future<void> Function() call, {
    required String success,
  }) async {
    setState(() => _running = action);
    try {
      await call();
      if (mounted) showMessage(context, success);
    } on AppException catch (error) {
      // İkinci değerlendirme de, kaydın bu arada değiştiği anlamına gelir.
      if (error.code != AppErrorCode.stateChanged &&
          error.code != AppErrorCode.alreadyExists) {
        if (mounted) setState(() => _running = null);
        rethrow;
      }
      if (mounted) {
        showError(context, const AppException(AppErrorCode.stateChanged));
      }
    }
    unawaited(_finish());
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    if (details == null) {
      return PageScaffold.list(
        title: _title,
        body: _error == null
            ? const LoadingView()
            : ErrorView(error: _error!, onRetry: _retry),
      );
    }
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) => _content(details, widget.state.balance),
    );
  }

  Widget _content(_Details details, int? balance) {
    final booking = details.booking;
    final view = BookingView(booking, _userId);
    final blocker = _acceptBlocker;
    return PageScaffold(
      title: _title,
      actions: [
        IconButton(
          onPressed: _openChat,
          tooltip: 'Sohbet',
          icon: const Icon(Icons.chat_bubble_outline),
        ),
      ],
      onRefresh: reload,
      bottom: [
        if (blocker != null) ErrorText(blocker),
        if (view.actions.isNotEmpty)
          _Actions(
            actions: view.actions,
            blocked: blocker == null ? null : BookingAction.accept,
            running: _running,
            onPressed: _onAction,
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          _Heading(
            status: view.statusText,
            descriptions: view.descriptions(
              autoCompleteHours: details.autoCompleteHours,
            ),
          ),
          Column(
            children: [
              _ListingRow(
                title: booking.listingTitle,
                text: view.listingText(balance),
                price: booking.price,
                onTap: () => _open(
                  ListingDetailScreen(
                    services: widget.services,
                    state: widget.state,
                    listingId: booking.listingId,
                  ),
                ),
              ),
              PersonRow(
                person: view.other,
                photos: widget.services.photos,
                onTap: () => _open(
                  UserProfileScreen(
                    services: widget.services,
                    state: widget.state,
                    userId: view.other.id,
                  ),
                ),
              ),
            ],
          ),
          if (booking.note case final note? when note.isNotEmpty)
            _TextSection('Başvuru notu', note),
          if (booking.disputeReason case final reason?)
            _TextSection('İtiraz nedeni', reason),
          if (booking.escrow?.resolutionNote case final note?)
            _TextSection('Moderatörün gerekçesi', note),
          _Section(
            title: 'Adımlar',
            children: [
              for (final step in view.steps) _StepRow(step, now: widget.now),
            ],
          ),
        ],
      ),
    );
  }
}

/// Durum adı ve açıklamaları.
class _Heading extends StatelessWidget {
  const _Heading({required this.status, required this.descriptions});

  final String status;
  final List<String> descriptions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            status,
            style: AppText.title.copyWith(color: AppColors.primary),
          ),
        ),
        for (final description in descriptions)
          Text(
            description,
            style: AppText.body.copyWith(color: AppColors.text),
          ),
      ],
    );
  }
}

/// İlanın başlığı ve rezervasyonun kredisi; dokununca ilan açılır.
class _ListingRow extends StatelessWidget {
  const _ListingRow({
    required this.title,
    required this.text,
    required this.price,
    required this.onTap,
  });

  final String title;
  final String text;
  final int price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        shape: const Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
            child: Row(
              spacing: AppSpace.md,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        title,
                        style: AppText.item.copyWith(color: AppColors.primary),
                      ),
                      Text(
                        text,
                        style: AppText.secondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                CreditCircle(price),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Başlık ve altında içeriği.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppText.section.copyWith(color: AppColors.text),
          ),
        ),
        ...children,
      ],
    );
  }
}

/// Başlık ve altında kullanıcının ya da moderatörün yazdığı metin.
class _TextSection extends StatelessWidget {
  const _TextSection(this.title, this.text);

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => _Section(
    title: title,
    children: [Text(text, style: AppText.body.copyWith(color: AppColors.text))],
  );
}

/// Adımın simgesi, adı ve gerçekleştiği tarih.
class _StepRow extends StatelessWidget {
  const _StepRow(this.step, {required this.now});

  final BookingStep step;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    final date = step.date;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: Row(
        spacing: AppSpace.sm,
        children: [
          Icon(
            date == null ? Icons.radio_button_unchecked : Icons.check_circle,
            color: date == null ? AppColors.textSecondary : AppColors.primary,
          ),
          Expanded(
            child: Text(
              step.label,
              style: AppText.body.copyWith(
                color: date == null ? AppColors.textSecondary : AppColors.text,
              ),
            ),
          ),
          if (date != null)
            Text(
              inlineDate(date, now: now),
              style: AppText.note.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

/// Alttaki bir ya da iki düğme. İkisi yan yana ve eşit genişliktedir; adlardan
/// biri sığmazsa aynı sırayla alt alta geçer.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.actions,
    required this.blocked,
    required this.running,
    required this.onPressed,
  });

  final List<BookingAction> actions;

  /// Yapılamadığı için pasif olan işlem.
  final BookingAction? blocked;

  /// Süren işlem.
  final BookingAction? running;
  final ValueChanged<BookingAction> onPressed;

  @override
  Widget build(BuildContext context) {
    if (actions.length == 1) return _button(actions.single);
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - AppSheet.actionGap) / 2;
        final fits = actions.every(
          (action) => PrimaryButton.widthOf(context, action.label) <= half,
        );
        return Flex(
          direction: fits ? Axis.horizontal : Axis.vertical,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: fits
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.stretch,
          spacing: fits ? AppSheet.actionGap : AppSpace.sm,
          children: [
            for (final action in actions)
              fits ? Expanded(child: _button(action)) : _button(action),
          ],
        );
      },
    );
  }

  Widget _button(BookingAction action) {
    final onPressed =
        action == blocked || (running != null && action != running)
        ? null
        : () => this.onPressed(action);
    final loading = action == running;
    // Kararı ileri götüren düğme birincildir; başvurudan vazgeçmek ve itiraz
    // etmek tek başına da ikincildir.
    final isPrimary = switch (action) {
      BookingAction.accept ||
      BookingAction.markDelivered ||
      BookingAction.confirmReceived ||
      BookingAction.review => true,
      _ => false,
    };
    return isPrimary
        ? PrimaryButton(
            label: action.label,
            loading: loading,
            onPressed: onPressed,
          )
        : SecondaryButton(
            label: action.label,
            loading: loading,
            onPressed: onPressed,
          );
  }
}
