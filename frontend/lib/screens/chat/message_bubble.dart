import 'package:flutter/material.dart';

import '../../models/message.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_text.dart';
import '../../widgets/app_input.dart';
import '../../widgets/format.dart';

const _shape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(AppRadius.sm)),
);

/// Bir kullanıcının mesajı: kendisininki sağda, karşı tarafınki solda.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.author,
    this.showsAuthor = false,
    this.text,
    this.onLongPress,
    this.onRetry,
  });

  static const double maxWidth = 264;
  static const _retry = 'Tekrar dene';

  final Message message;
  final bool isMine;

  /// Yazanın adını ekran okuyucu söyler; [showsAuthor] ise balonun üstünde de
  /// yazar.
  final String author;
  final bool showsAuthor;

  /// Verilirse balonda mesajın metni yerine bu yazar; silinen ve kaldırılan
  /// mesaj da öteki mesajlar gibi görünür.
  final String? text;
  final VoidCallback? onLongPress;

  /// Gönderilemeyen mesajı yeniden gönderir.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failed = message.sendState == MessageSendState.failed;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment: isMine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          spacing: AppSpace.xs,
          children: [
            if (showsAuthor)
              ExcludeSemantics(
                child: Text(
                  author,
                  style: AppText.note.copyWith(color: AppColors.textSecondary),
                ),
              ),
            Semantics(container: true, label: author, child: _bubble()),
            if (failed)
              IntrinsicWidth(
                child: ErrorText(
                  'Gönderilemedi. $_retry',
                  link: (text: _retry, onTap: onRetry!),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bubble() {
    final hasText = text != null || message.hasText;
    final filled = isMine && hasText;
    final time = switch (message.sendState) {
      MessageSendState.sending => 'Gönderiliyor',
      MessageSendState.sent => timeText(message.createdAt),
      MessageSendState.failed => null,
    };
    return Material(
      color: filled ? AppColors.primary : AppColors.surface,
      shape: _shape.copyWith(
        side: BorderSide(
          color: filled ? AppColors.primary : AppColors.divider,
          width: AppSize.line,
        ),
      ),
      child: InkWell(
        customBorder: _shape,
        onTap: onRetry,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.md,
            vertical: AppSpace.sm,
          ),
          // Kısa metin solda, saat balonun sağ altında kalır.
          child: IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _text,
                  style: AppText.body.copyWith(
                    color: filled
                        ? AppColors.onPrimary
                        : hasText
                        ? AppColors.text
                        : AppColors.textSecondary,
                  ),
                ),
                if (time != null)
                  Text(
                    time,
                    textAlign: TextAlign.end,
                    style: AppText.nav.copyWith(
                      color: filled
                          ? AppColors.onPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _text {
    if (text != null) return text!;
    if (message.removedAt != null) return removedMessageText;
    if (message.deletedAt != null) return deletedMessageText;
    return message.body!;
  }
}

/// Moderatörün kaldırdığı ve yazanın sildiği mesajın yerinde görünen metinler.
const removedMessageText = 'Bu mesaj kaldırıldı';
const deletedMessageText = 'Bu mesaj silindi';
