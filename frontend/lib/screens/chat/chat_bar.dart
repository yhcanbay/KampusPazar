import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';

/// Yazma çubuğunun üst ve alt iç boşluğu.
const double chatBarPadding = 10;

/// Sohbetin altındaki sabit çubuk.
class ChatBar extends StatelessWidget {
  const ChatBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.navBorder, width: AppSize.line),
        ),
      ),
      child: SafeArea(top: false, child: child),
    );
  }
}

/// Yazma alanının yerinde, mesajın neden yazılamadığı ve varsa [action]
/// düğmesi.
class ChatNoticeBar extends StatelessWidget {
  const ChatNoticeBar(this.text, {super.key, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ChatBar(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: AppSpace.xl,
          // Düğmeli çubuk, yazma çubuğuyla aynı yüksekliktedir.
          vertical: action == null ? AppSpace.xl : chatBarPadding,
        ),
        child: Row(
          spacing: AppSpace.sm,
          children: [
            Expanded(
              child: Text(
                text,
                style: AppText.body.copyWith(color: AppColors.text),
              ),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
