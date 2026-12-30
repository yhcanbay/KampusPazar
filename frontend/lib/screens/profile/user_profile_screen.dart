import 'package:flutter/material.dart';

import '../../models/profile.dart';
import '../../models/review.dart';
import '../../services/app_services.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/format.dart';
import '../../widgets/list_item.dart' show starSize;
import '../../widgets/page_scaffold.dart';
import '../../widgets/paged_list.dart';
import 'profile_header.dart';

/// SCR-018: bir kullanıcının herkese görünen profili ve değerlendirmeleri.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({
    super.key,
    required this.services,
    required this.userId,
    this.now = DateTime.now,
  });

  final AppServices services;
  final String userId;
  final Clock now;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  static const _sidePadding = EdgeInsets.symmetric(horizontal: AppSpace.lg);

  /// Okunana kadar `null`.
  Profile? _profile;

  /// İlk sayfayla birlikte profili de okur; böylece "Tekrar dene" ve aşağı
  /// çekme ikisini birden yeniler.
  Future<List<Review>> _load(int offset) async {
    final profiles = widget.services.profiles;
    if (offset > 0) return profiles.fetchReviews(widget.userId, offset);

    late List<Review> reviews;
    await Future.wait([
      profiles.fetchProfile(widget.userId).then((profile) {
        if (mounted) setState(() => _profile = profile);
      }),
      profiles.fetchReviews(widget.userId, 0).then((page) => reviews = page),
    ]);
    return reviews;
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    return PageScaffold.list(
      title: 'Profil',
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
          child: _ReviewRow(review: review, now: widget.now),
        ),
      ),
    );
  }
}

/// Yıldızlar, yorum ve değerlendirenin adıyla tarih.
class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.review, required this.now});

  static const double _verticalPadding = 10;

  final Review review;
  final Clock now;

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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 2,
          children: [
            _Stars(review.rating),
            if (comment != null)
              Text(
                comment,
                style: AppText.body.copyWith(color: AppColors.text),
              ),
            Text(
              '${review.reviewerName} · ${dayText(review.createdAt, now: now)}',
              style: AppText.secondary.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars(this.rating);

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '5 üzerinden $rating yıldız',
      child: Row(
        children: [
          for (var star = 1; star <= 5; star++)
            star <= rating
                ? const Icon(
                    Icons.star,
                    size: starSize,
                    color: AppColors.primary,
                  )
                : const Icon(
                    Icons.star_border,
                    size: starSize,
                    color: AppColors.textSecondary,
                  ),
        ],
      ),
    );
  }
}
