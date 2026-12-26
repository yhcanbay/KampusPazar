import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

/// CMP-PAPER: kareli kâğıt zemini. İçerik kayarken yerinde kalır.
class PaperBackground extends StatelessWidget {
  const PaperBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: const PaperPainter(), child: child);
  }
}

/// Beyaz zemine [cell] aralıklı kareli çizgiler çizer.
class PaperPainter extends CustomPainter {
  const PaperPainter({this.cell = AppSize.grid, this.line = AppSize.line});

  final double cell;
  final double line;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.surface);
    final paint = Paint()..color = AppColors.grid;
    for (var x = 0.0; x < size.width; x += cell) {
      canvas.drawRect(Rect.fromLTWH(x, 0, line, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += cell) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, line), paint);
    }
  }

  @override
  bool shouldRepaint(PaperPainter oldDelegate) =>
      cell != oldDelegate.cell || line != oldDelegate.line;
}
