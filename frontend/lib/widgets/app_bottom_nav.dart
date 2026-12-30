import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';
import 'count_badge.dart';
import 'format.dart';

/// CMP-BOTTOM-NAV: beş sekmeli alt menü.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.index,
    required this.onSelected,
    this.unreadMessages = 0,
  });

  static const double height = 64;

  static const tabs = [
    (label: 'Defter', icon: Icons.menu_book_outlined),
    (label: 'İlanlar', icon: Icons.search),
    (label: 'Rezervasyon', icon: Icons.handshake_outlined),
    (label: 'Sohbet', icon: Icons.chat_bubble_outline),
    (label: 'Profil', icon: Icons.person_outline),
  ];
  static const _chatTab = 3;
  static const _transparent = Color(0x00000000);

  final int index;
  final ValueChanged<int> onSelected;

  /// Sohbet simgesindeki rozetin sayısı.
  final int unreadMessages;

  @override
  Widget build(BuildContext context) {
    Color colorOf(Set<WidgetState> states) =>
        states.contains(WidgetState.selected)
        ? AppColors.primary
        : AppColors.textSecondary;

    return LayoutBuilder(
      builder: (context, constraints) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: _largestScale(constraints.maxWidth / tabs.length),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: AppColors.navBorder, width: AppSize.line),
            ),
          ),
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              iconTheme: WidgetStateProperty.resolveWith(
                (states) => IconThemeData(
                  color: colorOf(states),
                  size: AppSize.navIcon,
                ),
              ),
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => AppText.nav.copyWith(color: colorOf(states)),
              ),
            ),
            child: NavigationBar(
              height: height,
              backgroundColor: AppColors.surface,
              surfaceTintColor: _transparent,
              shadowColor: _transparent,
              indicatorColor: _transparent,
              overlayColor: const WidgetStatePropertyAll(AppColors.grid),
              elevation: 0,
              // Simge ile ad arasındaki 4 birim, NavigationBar'ın kendi payıdır.
              labelPadding: EdgeInsets.zero,
              selectedIndex: index,
              onDestinationSelected: onSelected,
              destinations: [
                for (final (tabIndex, tab) in tabs.indexed)
                  NavigationDestination(
                    label: tab.label,
                    icon: tabIndex == _chatTab
                        ? CountBadge.over(
                            unreadMessages,
                            label: unreadMessagesText(unreadMessages),
                            child: Icon(tab.icon),
                          )
                        : Icon(tab.icon),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// En uzun adın [cellWidth] genişliğindeki hücreye tek satırda sığdığı en
  /// büyük yazı ölçeği.
  static double _largestScale(double cellWidth) {
    var widest = 0.0;
    for (final tab in tabs) {
      final painter = TextPainter(
        text: TextSpan(text: tab.label, style: AppText.nav),
        textDirection: TextDirection.ltr,
      )..layout();
      widest = max(widest, painter.width);
      painter.dispose();
    }
    // Bir birimlik pay, ölçek uygulanırken oluşan yuvarlama içindir.
    return max(0, cellWidth - 1) / widest;
  }
}
