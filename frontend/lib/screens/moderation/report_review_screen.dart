import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/listing.dart';
import '../../models/report_group.dart';
import '../../models/review.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_sheet.dart';
import '../../widgets/credit_circle.dart';
import '../../widgets/format.dart';
import '../../widgets/info_row.dart';
import '../../widgets/option_list.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/rating_stars.dart';
import '../../widgets/reload_on_return.dart';
import '../listings/listing_detail_screen.dart';
import '../profile/profile_header.dart';
import '../profile/user_profile_screen.dart';
import 'review_page.dart';

/// Ekranın gösterdiği bilgiler.
typedef _Details = ({
  /// İçeriğin açık şikâyetleri; en eskisi başta.
  List<Report> reports,

  /// Kaldırıldıysa boştur.
  ReportedContent? content,

  /// İçeriğin sahibinin hesabı; içerik kaldırıldıysa boştur.
  ReportedAccount? author,
});

/// Kararın onay sorusu.
typedef _Confirmation = ({String question, String detail, String confirmLabel});

/// SCR-024: bir içeriğin açık şikâyetleri ve moderatörün kararı.
class ReportReviewScreen extends StatefulWidget {
  const ReportReviewScreen({
    super.key,
    required this.services,
    required this.state,
    required this.targetType,
    required this.targetId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final ReportTarget targetType;
  final String targetId;
  final Clock now;

  @override
  State<ReportReviewScreen> createState() => _ReportReviewScreenState();
}

class _ReportReviewScreenState extends State<ReportReviewScreen>
    with ReloadOnReturn, ReviewPage<ReportReviewScreen, _Details> {
  ReportDecision? _decision;

  ReportTarget get _type => widget.targetType;

  /// İçerik kalkmış ya da hesap zaten askıda; şikâyet yalnız kapatılabilir.
  bool _isSettled(_Details details) =>
      details.content == null ||
      _type == ReportTarget.user && details.author!.isSuspended;

  @override
  Future<_Details?> fetch() async {
    final moderation = widget.services.moderation;
    final reports = await moderation.fetchReportsOf(_type, widget.targetId);
    if (reports.isEmpty) return null;
    final content = await moderation.fetchContent(
      _type,
      widget.targetId,
      reports.first.id,
    );
    return (
      reports: reports,
      content: content,
      author: content == null
          ? null
          : await moderation.fetchAccount(content.authorId),
    );
  }

  @override
  void onLoaded(_Details details) {
    // Seçili karar bu arada verilemez olduysa seçim kalkar.
    final options = _isSettled(details) ? null : _options(details);
    final isValid =
        options?.any((option) => option.value == _decision && option.enabled) ??
        false;
    if (!isValid) _decision = null;
  }

  List<ListOption<ReportDecision>> _options(_Details details) {
    final roles = details.author!.roles;
    final blocker = roles.contains('admin')
        ? 'Admin hesabı askıya alınamaz.'
        : roles.contains('moderator') && !widget.state.isAdmin
        ? 'Bu hesabı yalnız admin askıya alabilir.'
        : null;
    final canRemove = _type != ReportTarget.user;
    return [
      if (canRemove)
        ListOption(value: ReportDecision.removeContent, label: _removeLabel),
      ListOption(
        value: canRemove
            ? ReportDecision.removeAndSuspend
            : ReportDecision.suspend,
        label: canRemove
            ? '$_removeLabel ve kullanıcıyı askıya al'
            : 'Kullanıcıyı askıya al',
        description: blocker,
        enabled: blocker == null,
      ),
      const ListOption(value: ReportDecision.dismiss, label: 'Şikâyeti reddet'),
    ];
  }

  String get _removeLabel => switch (_type) {
    ReportTarget.listing => 'İlanı kaldır',
    ReportTarget.message => 'Mesajı kaldır',
    ReportTarget.review => 'Değerlendirmeyi kaldır',
    ReportTarget.user => throw StateError('Kullanıcı kaldırılmaz'),
  };

  /// Onay sorulmayan kararlarda `null`.
  _Confirmation? _confirmation(ReportDecision decision, String authorName) {
    final removes = '${_type.label} kaldırılır';
    return switch (decision) {
      ReportDecision.removeContent => (
        question: '${_type.label} kaldırılsın mı?',
        detail: switch (_type) {
          ReportTarget.listing =>
            'Bekleyen başvurular reddedilir ve ilan yeniden açılamaz.',
          ReportTarget.message => "Yerinde 'Bu mesaj kaldırıldı' yazar.",
          _ => 'Puan ortalamasından da çıkar.',
        },
        confirmLabel: _removeLabel,
      ),
      ReportDecision.removeAndSuspend || ReportDecision.suspend => (
        question: 'Kullanıcı askıya alınsın mı?',
        detail:
            '${decision == ReportDecision.suspend ? '' : '$removes, '}'
            '${possessive(authorName)} erişimi kesilir. Bekleyen ve süren '
            'işleri iptal edilir, emanetteki krediler alıcılara döner.',
        confirmLabel: 'Askıya al',
      ),
      ReportDecision.dismiss || ReportDecision.close => null,
    };
  }

  Future<void> _decide(_Details details, ReportDecision decision) async {
    // Hızlı ikinci dokunuş, onay sorusunu yeniden açmasın.
    if (!ModalRoute.of(context)!.isCurrent) return;
    final authorName = details.content?.authorName ?? '';
    if (_confirmation(decision, authorName) case final confirmation?) {
      final confirmed = await confirmAction(
        context,
        question: confirmation.question,
        detail: confirmation.detail,
        confirmLabel: confirmation.confirmLabel,
      );
      if (!confirmed || !mounted) return;
    }
    await save(
      () => widget.services.moderation.resolveReport(
        details.reports.first.id,
        decision,
      ),
    );
  }

  void _open(Widget screen) {
    if (isSaving) return;
    unawaited(
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
    );
  }

  @override
  Widget buildPage(_Details details) {
    final reports = details.reports;
    final isSettled = _isSettled(details);
    final decision = _decision;
    return PageScaffold(
      title: ReviewPage.title,
      onRefresh: reload,
      bottom: [
        if (isSettled)
          PrimaryButton(
            label: 'Şikâyeti kapat',
            loading: isSaving,
            onPressed: () => _decide(details, ReportDecision.close),
          )
        else
          PrimaryButton(
            label: 'Kararı kaydet',
            loading: isSaving,
            onPressed: decision == null
                ? null
                : () => _decide(details, decision),
          ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.lg,
        children: [
          ReviewTitle('${_type.label} şikâyeti'),
          if (details.content case final content?)
            _card(content)
          else
            const _Notice('Bu içerik artık yok.'),
          if (details.content != null && isSettled)
            const _Notice('Bu hesap zaten askıda.'),
          _ReportRows(reports, now: widget.now),
          if (!isSettled)
            OptionList<ReportDecision>(
              title: 'Karar',
              options: _options(details),
              value: decision,
              onChanged: (value) {
                if (!isSaving) setState(() => _decision = value);
              },
            ),
        ],
      ),
    );
  }

  Widget _card(ReportedContent content) => switch (content) {
    ReportedListing(:final listing) => _ContentCard(
      onTap: () => _open(
        ListingDetailScreen(
          services: widget.services,
          state: widget.state,
          listingId: listing.id,
        ),
      ),
      child: _ListingContent(listing),
    ),
    ReportedMessage(:final body, :final authorName) => _ContentCard(
      child: _TextContent(text: body, author: authorName),
    ),
    ReportedReview(:final review) => _ContentCard(
      child: _ReviewContent(review),
    ),
    ReportedUser(:final profile) => _ContentCard(
      onTap: () => _open(
        UserProfileScreen(
          services: widget.services,
          state: widget.state,
          userId: profile.id,
        ),
      ),
      child: ProfileHeader(profile: profile, photos: widget.services.photos),
    ),
  };
}

class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppText.body.copyWith(color: AppColors.text));
}

/// Şikâyetlerin nedenleri, yazanları ve ayrıntıları; her şikâyet ayrı satırdır.
class _ReportRows extends StatelessWidget {
  const _ReportRows(this.reports, {required this.now});

  final List<Report> reports;
  final Clock now;

  @override
  Widget build(BuildContext context) {
    final details = [
      for (final report in reports)
        if (report.details case final details?)
          '${report.reporterName}: $details',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoRow('Neden', [
          for (final report in reports)
            reports.length == 1
                ? report.reason.label
                : '${report.reporterName}: ${report.reason.label}',
        ]),
        InfoRow('Şikâyet eden', [
          for (final report in reports)
            '${report.reporterName} · ${inlineDate(report.createdAt, now: now)}',
        ]),
        if (details.isNotEmpty) InfoRow('Ayrıntı', details),
      ],
    );
  }
}

/// Şikâyet edilen içeriğin kartı.
class _ContentCard extends StatelessWidget {
  const _ContentCard({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(AppRadius.sm));
    return Semantics(
      container: true,
      button: onTap != null,
      child: Material(
        color: AppColors.surface,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: AppColors.divider, width: AppSize.line),
          borderRadius: radius,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: 10,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _ListingContent extends StatelessWidget {
  const _ListingContent(this.listing);

  final Listing listing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.sm,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            Expanded(
              child: Text(
                listing.title,
                style: AppText.item.copyWith(color: AppColors.primary),
              ),
            ),
            CreditCircle(listing.price),
          ],
        ),
        _TextContent(
          text: listing.description,
          author: '${listing.type.label} · ${listing.owner.fullName}',
        ),
      ],
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent(this.review);

  final Review review;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        RatingStars(review.rating),
        _TextContent(text: review.comment, author: review.reviewerName),
      ],
    );
  }
}

/// Metin ve altında yazanı.
class _TextContent extends StatelessWidget {
  const _TextContent({required this.text, required this.author});

  /// Yorumsuz değerlendirmede boştur.
  final String? text;
  final String author;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.xs,
      children: [
        if (text != null)
          Text(text!, style: AppText.body.copyWith(color: AppColors.text)),
        Text(
          author,
          style: AppText.secondary.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
