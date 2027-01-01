import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';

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

/// Yazma alanının yerinde, mesajın neden yazılamadığı.
class ChatNoticeBar extends StatelessWidget {
  const ChatNoticeBar(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return ChatBar(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xl),
        child: Text(text, style: AppText.body.copyWith(color: AppColors.text)),
      ),
    );
  }
}
