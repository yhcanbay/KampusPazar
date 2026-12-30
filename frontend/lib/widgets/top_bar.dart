import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// CMP-TOP-BAR: başlık ve eylemler. Geri dönülecek ekran varsa geri simgesi
/// kendiliğinden gelir.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.title,
    this.onTitleTap,
    this.actions = const [],
  });

  static const double height = 56;

  final String title;

  /// Verilirse başlık dokunulabilir; ör. sohbette karşı tarafın profili.
  final VoidCallback? onTitleTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final canGoBack = ModalRoute.canPopOf(context) ?? false;
    final size = AppText.item.fontSize!;
    final enlarged = MediaQuery.textScalerOf(context).scale(size) > size;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.navBorder, width: AppSize.line),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SafeArea(
          bottom: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: height),
            child: Padding(
              padding: EdgeInsets.only(
                left: canGoBack ? AppSpace.xs : AppSpace.xl,
                right: actions.isEmpty ? AppSpace.lg : AppSpace.sm,
              ),
              child: Row(
                spacing: AppSpace.xs,
                children: [
                  if (canGoBack)
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      tooltip: MaterialLocalizations.of(context)
                          .backButtonTooltip,
                      icon: const Icon(Icons.arrow_back),
                    ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      namesRoute: true,
                      button: onTitleTap != null,
                      child: InkWell(
                        onTap: onTitleTap,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: onTitleTap == null ? 0 : height,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            heightFactor: 1,
                            child: Text(
                              title,
                              maxLines: enlarged ? null : 1,
                              overflow: enlarged ? null : TextOverflow.ellipsis,
                              style: AppText.item.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
