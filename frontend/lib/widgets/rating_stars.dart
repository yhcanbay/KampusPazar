import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'list_item.dart' show starSize;

/// Bir değerlendirmenin beş yıldızı.
class RatingStars extends StatelessWidget {
  const RatingStars(this.rating, {super.key});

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
