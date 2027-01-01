import 'package:flutter/material.dart';

/// Queensguard'ın tacı. Hazır simgelerde bulunmadığı için burada çizilir.
class CrownIcon extends StatelessWidget {
  const CrownIcon({
    super.key,
    required this.size,
    required this.color,
    this.isUnderlined = false,
  });

  /// Tacın içinde durduğu karenin kenarı.
  final double size;
  final Color color;

  /// Altında, taç genişliğinde bir çizgi vardır.
  final bool isUnderlined;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _CrownPainter(color, isUnderlined: isUnderlined),
  );
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color, {required this.isUnderlined});

  /// Noktaların bulunduğu çizim alanının kenarı.
  static const double _grid = 24;
  static const _points = [
    Offset(3, 7),
    Offset(8, 12),
    Offset(12, 4),
    Offset(16, 12),
    Offset(21, 7),
    Offset(19, 18),
    Offset(5, 18),
  ];
  static const double _left = 3;
  static const double _right = 21;
  static const double _bottom = 18;

  /// Alt çizginin kalınlığı ve tacın altındaki boşluk.
  static const double _line = 2;

  final Color color;
  final bool isUnderlined;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _grid;
    final paint = Paint()..color = color;
    canvas.drawPath(
      Path()..addPolygon([for (final point in _points) point * scale], true),
      paint,
    );
    if (!isUnderlined) return;
    canvas.drawRect(
      Rect.fromLTRB(
        _left * scale,
        _bottom * scale + _line,
        _right * scale,
        _bottom * scale + 2 * _line,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CrownPainter old) =>
      old.color != color || old.isUnderlined != isUnderlined;
}
