import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/booking.dart';
import '../../services/app_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/option_list.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/reload_on_return.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/text_validation.dart';
import '../chat/dispute_chat_screen.dart';
import 'review_page.dart';

/// SCR-024: itiraz edilen iş ve moderatörün kararı.
class DisputeReviewScreen extends StatefulWidget {
  const DisputeReviewScreen({
    super.key,
    required this.services,
    required this.bookingId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final String bookingId;
  final Clock now;

  @override
  State<DisputeReviewScreen> createState() => _DisputeReviewScreenState();
}

class _DisputeReviewScreenState extends State<DisputeReviewScreen>
    with ReloadOnReturn, ReviewPage<DisputeReviewScreen, Booking> {
  final _note = TextEditingController();
  final _noteField = GlobalKey();
  String? _noteError;

  /// [BookingStatus.refunded] ya da [BookingStatus.completed].
  BookingStatus? _outcome;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Future<Booking?> fetch() =>
      widget.services.moderation.fetchDispute(widget.bookingId);

  Future<void> _decide(Booking booking, BookingStatus outcome) async {
    // Hızlı ikinci dokunuş, onay sorusunu yeniden açmasın.
    if (!ModalRoute.of(context)!.isCurrent) return;
    final note = trimAsciiSpace(_note.text);
    setState(() => _noteError = note.isEmpty ? 'Gerekçe yaz.' : null);
    if (note.isEmpty) return _showNoteField();
    final effect = outcome == BookingStatus.refunded
        ? '${creditText(booking.price)} yardım alana hemen iade edilir.'
        : 'Yardım edene ${creditText(booking.net)} geçer, '
              '${creditText(booking.fee)} kesilir.';
    final confirmed = await confirmAction(
      context,
      question: 'Karar kaydedilsin mi?',
      detail: '$effect Karar geri alınamaz.',
      confirmLabel: 'Kararı kaydet',
    );
    if (!confirmed || !mounted) return;
    await save(
      () =>
          widget.services.moderation.resolveDispute(booking.id, outcome, note),
    );
  }

  /// Ekranın dışında kalan alanı, altındaki hatayla birlikte görünür yapar.
  void _showNoteField() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final field = _noteField.currentContext;
    if (field == null) return;
    unawaited(
      Scrollable.ensureVisible(
        field,
        duration: kThemeAnimationDuration,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ),
    );
  });

  void _openChat(Booking booking) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => DisputeChatScreen(
          services: widget.services,
          booking: booking,
          now: widget.now,
        ),
      ),
    ),
  );

  @override
  Widget buildPage(Booking booking) {
    final outcome = _outcome;
    return PageScaffold(
      title: ReviewPage.title,
      onRefresh: reload,
      bottom: [
        PrimaryButton(
          label: 'Kararı kaydet',
          loading: isSaving,
          onPressed: outcome == null ? null : () => _decide(booking, outcome),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          const ReviewTitle('İtiraz'),
          Row(
            spacing: AppSpace.md,
            children: [
              Expanded(
                child: Text(
                  booking.listingTitle,
                  style: AppText.item.copyWith(color: AppColors.primary),
                ),
              ),
              CreditCircle(booking.price),
            ],
          ),
          _InfoRows(booking, now: widget.now),
          SecondaryButton(
            label: 'Sohbetin tamamını oku',
            onPressed: isSaving ? null : () => _openChat(booking),
          ),
          OptionList<BookingStatus>(
            title: 'Karar',
            options: [
              ListOption(
                value: BookingStatus.refunded,
                label: 'Krediyi yardım alana iade et',
                description: creditText(booking.price),
              ),
              ListOption(
                value: BookingStatus.completed,
                label: 'Krediyi yardım edene aktar',
                description:
                    '${creditText(booking.net)}, '
                    '%${booking.feePercent} kesinti',
              ),
            ],
            value: outcome,
            onChanged: (value) {
              if (!isSaving) setState(() => _outcome = value);
            },
          ),
          AppInput(
            key: _noteField,
            label: 'Gerekçe',
            controller: _note,
            helper: 'İki taraf da görür.',
            maxLength: 500,
            maxLines: 3,
            enabled: !isSaving,
            error: _noteError,
          ),
        ],
      ),
    );
  }
}

class _InfoRows extends StatelessWidget {
  const _InfoRows(this.booking, {required this.now});

  final Booking booking;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoRow('Yardım alan', [booking.buyer.fullName]),
        InfoRow('Yardım eden', [booking.seller.fullName]),
        InfoRow('Kabul', [inlineDate(booking.acceptedAt!, now: now)]),
        if (booking.deliveredAt case final date?)
          InfoRow('Tamamlandı', [inlineDate(date, now: now)]),
        InfoRow('İtiraz nedeni', [booking.disputeReason!]),
      ],
    );
  }
}
