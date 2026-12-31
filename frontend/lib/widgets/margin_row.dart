import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'format.dart';

/// Not, liste öğesinin başlığıyla aynı hizada dursun diye satırın üst
/// boşluğundan (`space.md`) 2 birim aşağıda başlar.
const _noteTop = AppSpace.md + 2;
const _noteRight = 6.0;

/// CMP-MARGIN-ROW: solda kenar notu, kenar çizgisi, sağda içerik.
class MarginRow extends StatelessWidget {
  /// Notu [date] olan satır.
  const MarginRow({
    super.key,
    required DateTime this.date,
    required this.child,
    this.now = DateTime.now,
  }) : icon = null,
       color = null,
       _isToday = false,
       _right = AppSpace.xl;

  /// Notu bugünün tarihi olan satır: "20 Ara". Üst çubuğu olmayan ekranın ilk
  /// satırıdır; sağındaki simge düğmesi üst çubuktakilerle aynı hizada durur.
  const MarginRow.today({
    super.key,
    required this.child,
    this.now = DateTime.now,
  }) : date = null,
       icon = null,
       color = null,
       _isToday = true,
       _right = AppSpace.sm;

  /// Notu simge olan satır.
  const MarginRow.icon({
    super.key,
    required IconData this.icon,
    required Color this.color,
    required this.child,
  }) : date = null,
       now = DateTime.now,
       _isToday = false,
       _right = AppSpace.xl;

  /// Notu olmayan satır.
  const MarginRow.empty({super.key, required this.child})
    : date = null,
      icon = null,
      color = null,
      now = DateTime.now,
      _isToday = false,
      _right = AppSpace.xl;

  final DateTime? date;
  final IconData? icon;
  final Color? color;
  final Widget child;
  final Clock now;
  final bool _isToday;
  final double _right;

  @override
  Widget build(BuildContext context) {
    final note = _note();
    return CustomPaint(
      painter: _MarginLinePainter(
        // Liste kısa olsa da çizgi ekranın altına iner; PageScaffold taşan
        // bölümü içerik alanında keser.
        overflow: MediaQuery.sizeOf(context).height,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: AppSize.marginColumn,
            // Notu olmayan satır, içeriği kadar yüksektir.
            child: note == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(
                      left: AppSpace.md,
                      top: _noteTop,
                      right: _noteRight,
                    ),
                    child: note,
                  ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(left: AppSpace.lg, right: _right),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget? _note() {
    if (icon != null) {
      return Align(
        alignment: Alignment.topLeft,
        child: Icon(icon, color: color),
      );
    }
    if (_isToday) {
      return Text(
        todayText(now: now),
        style: AppText.note.copyWith(color: AppColors.note),
      );
    }
    if (date == null) return null;
    // Metin ve renk aynı ana göre seçilsin diye saat bir kez okunur.
    final current = now();
    return Text(
      marginDate(date!, now: () => current),
      style: AppText.note.copyWith(
        color: isToday(date!, now: () => current)
            ? AppColors.note
            : AppColors.textSecondary,
      ),
    );
  }
}

class _MarginLinePainter extends CustomPainter {
  const _MarginLinePainter({required this.overflow});

  final double overflow;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTWH(
        AppSize.marginColumn - AppSize.marginLine,
        0,
        AppSize.marginLine,
        size.height + overflow,
      ),
      Paint()..color = AppColors.margin,
    );
  }

  @override
  bool shouldRepaint(_MarginLinePainter oldDelegate) =>
      overflow != oldDelegate.overflow;
}
