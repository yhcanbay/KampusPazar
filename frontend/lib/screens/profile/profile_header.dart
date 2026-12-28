import 'package:flutter/material.dart';

import '../../models/profile.dart';
import '../../services/photo_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/class_year.dart';
import '../../widgets/format.dart';
import '../../widgets/user_avatar.dart';

/// Değerlendirme yıldızının boyutu.
const double starSize = 16;

/// Fotoğraf, ad, bölüm, üniversite, puan ve hakkında yazısı. Kullanıcının
/// kendi profilinde ve başkasının profilinde aynıdır.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile, required this.photos});

  final Profile profile;
  final PhotoService photos;

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.secondary.copyWith(
      color: AppColors.textSecondary,
    );
    final bio = profile.bio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.lg,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.md,
          children: [
            UserAvatar(
              photos: photos,
              name: profile.fullName,
              path: profile.avatarUrl,
              size: AppAvatar.large,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      profile.fullName,
                      style: AppText.title.copyWith(color: AppColors.primary),
                    ),
                  ),
                  Text(
                    '${profile.department.name}, '
                    '${classYearText(profile.classYear)}',
                    style: secondary,
                  ),
                  Text(profile.university.name, style: secondary),
                  if (profile.ratingCount == 0)
                    Text('Henüz değerlendirme yok', style: secondary)
                  else
                    _Rating(profile),
                ],
              ),
            ),
          ],
        ),
        if (bio != null)
          Text(bio, style: AppText.body.copyWith(color: AppColors.text)),
      ],
    );
  }
}

/// "★ 4,7 (9)"
class _Rating extends StatelessWidget {
  const _Rating(this.profile);

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: AppSpace.xs,
      children: [
        const Icon(Icons.star, size: starSize, color: AppColors.text),
        Flexible(
          child: Text(
            '${ratingText(profile.ratingAvg)} (${profile.ratingCount})',
            style: AppText.secondary.copyWith(color: AppColors.text),
          ),
        ),
      ],
    );
  }
}

/// "Yönetim" gibi bir bölümün başlığı.
class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.lg, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: AppText.section.copyWith(color: AppColors.text),
        ),
      ),
    );
  }
}
