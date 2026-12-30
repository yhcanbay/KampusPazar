import 'package:flutter/material.dart';

import '../models/listing.dart';
import '../services/photo_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'class_year.dart';
import 'format.dart';
import 'list_item.dart';
import 'user_avatar.dart';

/// Kişinin fotoğrafı, adı, puanı ve bölümü; dokununca profili açılır. İlan
/// sahibi ve rezervasyonun karşı tarafı için kullanılır.
class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.person,
    required this.photos,
    required this.onTap,
  });

  final ListingOwner person;
  final PhotoService photos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: AppColors.divider, width: AppSize.line);
    final rating = person.ratingCount == 0
        ? 'Henüz değerlendirme yok'
        : '★ ${ratingText(person.ratingAvg)} (${person.ratingCount})';
    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        shape: const Border(top: line, bottom: line),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
            child: Row(
              spacing: AppSpace.md,
              children: [
                UserAvatar(
                  photos: photos,
                  name: person.fullName,
                  path: person.avatarUrl,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.fullName,
                        style: AppText.item.copyWith(color: AppColors.primary),
                      ),
                      StarText(
                        '$rating · ${person.departmentName}, '
                        '${classYearText(person.classYear)}',
                        style: AppText.secondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
