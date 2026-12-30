import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// CMP-BADGE: sayı rozeti. Sayı 0 ise görünmez, 99'dan büyükse "99+" yazar.
class CountBadge extends StatelessWidget {
  /// Tek başına duran rozet.
  const CountBadge(this.count, {super.key, this.label}) : child = null;

  /// [child] simgesinin sağ üst köşesine binen rozet.
  const CountBadge.over(
    this.count, {
    super.key,
    this.label,
    required Widget this.child,
  });

  static const double size = 18;

  final int count;

  /// Ekran okuyucunun sayı yerine okuduğu metin.
  final String? label;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (child == null) return _badge();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child!,
        // Rozet simgenin ortasından sağa doğru uzar.
        Positioned(left: AppSize.icon / 2, top: -size / 3, child: _badge()),
      ],
    );
  }

  Widget _badge() {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      decoration: const ShapeDecoration(
        color: AppColors.primary,
        shape: StadiumBorder(),
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          count > 99 ? '99+' : '$count',
          semanticsLabel: label,
          maxLines: 1,
          softWrap: false,
          style: AppText.nav.copyWith(
            color: AppColors.onPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
