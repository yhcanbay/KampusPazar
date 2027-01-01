import 'package:flutter/material.dart';

import '../../models/profile.dart';
import '../../models/report_group.dart';
import '../../models/review.dart';
import '../../services/app_services.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/more_menu.dart';
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import '../../widgets/rating_stars.dart';
import '../moderation/block_actions.dart';
import '../moderation/report_sheet.dart';
import 'profile_header.dart';

/// SCR-018: bir kullanıcının herkese görünen profili ve değerlendirmeleri.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    super.key,
    required this.services,
    required this.state,
    required this.userId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final AppState state;
  final String userId;
  final Clock now;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  static const _sidePadding = EdgeInsets.symmetric(horizontal: AppSpace.lg);

  /// Oturumdaki kullanıcı.
  late final String _myId;

  /// Okunana kadar `null`.
  Profile? _profile;

  /// Oturumdaki kullanıcı bu kişiyi engelledi mi? Okunana kadar `null`.
  bool? _isBlocked;

  @override
  void initState() {
    super.initState();
    _myId = widget.state.profile!.id;
  }

  /// İlk sayfayla birlikte profili ve engeli de okur; böylece "Tekrar dene" ve
  /// aşağı çekme hepsini birden yeniler.
  Future<List<Review>> _load(int offset) async {
    final profiles = widget.services.profiles;
    if (offset > 0) return profiles.fetchReviews(widget.userId, offset);

    late List<Review> reviews;
    await Future.wait([
      profiles.fetchProfile(widget.userId).then((profile) {
        if (mounted) setState(() => _profile = profile);
      }),
      profiles.fetchReviews(widget.userId, 0).then((page) => reviews = page),
      if (widget.userId != _myId)
        widget.services.blocks.isBlockedByMe(widget.userId).then(_setBlocked),
    ]);
    return reviews;
  }

  void _setBlocked(bool isBlocked) {
    if (mounted) setState(() => _isBlocked = isBlocked);
  }

  Future<void> _block() async {
    final blocks = widget.services.blocks;
    if (await blockUser(context, blocks, widget.userId)) _setBlocked(true);
  }

  Future<void> _unblock() async {
    final blocks = widget.services.blocks;
    if (await unblockUser(context, blocks, widget.userId)) _setBlocked(false);
  }

  void _report(ReportTarget targetType, String targetId) => showReportSheet(
    context,
    widget.services.moderation,
    targetType,
    targetId,
  );

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return PageScaffold.list(
      title: 'Profil',
      actions: [
        if (profile != null && profile.id != _myId)
          MoreMenu({
            'Şikâyet et': () => _report(ReportTarget.user, profile.id),
            if (_isBlocked case final isBlocked?)
              if (isBlocked) 'Engeli kaldır': _unblock else 'Engelle': _block,
          }),
      ],
      body: PagedList<Review>(
        load: _load,
        idOf: (review) => review.id,
        header: profile == null
            ? null
            : Padding(
                padding: _sidePadding.copyWith(top: AppSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProfileHeader(
                      profile: profile,
                      photos: widget.services.photos,
                    ),
                    if (profile.ratingCount > 0)
                      ProfileSectionTitle(
                        'Değerlendirmeler (${profile.ratingCount})',
                      ),
                  ],
                ),
              ),
        empty: const Padding(
          padding: _sidePadding,
          child: EmptyView(
            icon: Icons.star_border,
            text: 'Henüz değerlendirme yok.',
          ),
        ),
        itemBuilder: (context, review, _) => Padding(
          padding: _sidePadding,
          child: _ReviewRow(
            review: review,
            now: widget.now,
            onReport: review.reviewerId == _myId
                ? null
                : () => _report(ReportTarget.review, review.id),
          ),
        ),
      ),
    );
  }
}

/// Yıldızlar, yorum ve değerlendirenin adıyla tarih.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.review,
    required this.now,
    required this.onReport,
  });

  static const double _verticalPadding = 10;

  final Review review;
  final Clock now;

  /// Kullanıcının kendi yazdığı değerlendirmede `null`.
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final comment = review.comment;
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.divider, width: AppSize.line),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 2,
                children: [
                  RatingStars(review.rating),
                  if (comment != null)
                    Text(
                      comment,
                      style: AppText.body.copyWith(color: AppColors.text),
                    ),
                  Text(
                    '${review.reviewerName} · '
                    '${dayText(review.createdAt, now: now)}',
                    style: AppText.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (onReport case final onReport?)
              MoreMenu({'Şikâyet et': onReport}),
          ],
        ),
      ),
    );
  }
}
