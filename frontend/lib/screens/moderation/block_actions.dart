import 'package:flutter/material.dart';

import '../../services/app_exception.dart';
import '../../services/block_service.dart';
import '../../widgets/app_message.dart';
import '../../widgets/app_sheet.dart';

/// Onay sorup kişiyi engeller ve sonucu [context]'in ekranında bildirir.
/// Engellendiyse `true` döner.
Future<bool> blockUser(
  BuildContext context,
  BlockService blocks,
  String userId,
) async {
  final confirmed = await confirmAction(
    context,
    question: 'Bu kişi engellensin mi?',
    detail:
        'Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren '
        'işleriniz devam eder.',
    confirmLabel: 'Engelle',
  );
  if (!confirmed || !context.mounted) return false;
  return _run(context, () => blocks.block(userId), 'Kişi engellendi.');
}

/// Engeli onay sormadan kaldırır ve sonucu [context]'in ekranında bildirir.
/// Kaldırıldıysa `true` döner.
Future<bool> unblockUser(
  BuildContext context,
  BlockService blocks,
  String userId,
) => _run(context, () => blocks.unblock(userId), 'Engel kaldırıldı.');

Future<bool> _run(
  BuildContext context,
  Future<void> Function() action,
  String message,
) async {
  try {
    await action();
  } on AppException catch (error) {
    if (context.mounted) showError(context, error);
    return false;
  }
  if (context.mounted) showMessage(context, message);
  return true;
}
