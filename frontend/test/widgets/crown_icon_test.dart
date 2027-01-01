import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/theme/app_colors.dart';
import 'package:kampusmentor/widgets/crown_icon.dart';

void main() {
  Future<void> pump(WidgetTester tester, CrownIcon icon) =>
      tester.pumpWidget(Center(child: icon));

  /// 24 × 24 alanda yolun noktaları, kenarlarının ortaları ve dışında kalanlar.
  const inside = [
    Offset(3.2, 7.4),
    Offset(12, 4.2),
    Offset(20.8, 7.4),
    Offset(8, 12.2),
    Offset(16, 12.2),
    Offset(5.2, 17.8),
    Offset(18.8, 17.8),
    Offset(12, 11),
  ];
  const outside = [
    Offset(3, 6),
    Offset(8, 11),
    Offset(16, 11),
    Offset(12, 3.5),
    Offset(21.5, 7),
    Offset(3.4, 12),
    Offset(20.6, 12),
    Offset(12, 18.5),
  ];

  for (final size in [24.0, 15.6]) {
    testWidgets('$size birimde taç yolu orantılı çizilir', (tester) async {
      await pump(tester, CrownIcon(size: size, color: AppColors.primary));
      expect(tester.getSize(find.byType(CrownIcon)), Size.square(size));
      expect(
        find.byType(CrownIcon),
        paints..path(
          color: AppColors.primary,
          style: PaintingStyle.fill,
          includes: [for (final point in inside) point * (size / 24)],
          excludes: [for (final point in outside) point * (size / 24)],
        ),
      );
      expect(find.byType(CrownIcon), isNot(paints..rect()));
    });
  }

  testWidgets(
    'alt çizgi taç genişliğinde, 2 birim altında ve 2 birim kalındır',
    (tester) async {
      await pump(
        tester,
        const CrownIcon(size: 48, color: AppColors.note, isUnderlined: true),
      );
      expect(
        find.byType(CrownIcon),
        paints
          ..path(color: AppColors.note)
          ..rect(
            rect: const Rect.fromLTRB(6, 38, 42, 40),
            color: AppColors.note,
          ),
      );
    },
  );
}
