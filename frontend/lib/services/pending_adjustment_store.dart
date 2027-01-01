import 'package:flutter/services.dart';

import '../models/pending_adjustment.dart';
import 'app_exception.dart';

/// Sonucu belirsiz kredi düzeltmeleri; yalnız bu telefonda, her adminin kendi
/// kaydında saklanır.
class PendingAdjustmentStore {
  const PendingAdjustmentStore();

  static const _channel = MethodChannel(
    'com.kampusmentor.app/pending_adjustment',
  );

  Future<List<PendingAdjustment>> load(String adminId) => _call(() async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'load',
      {'adminId': adminId},
    );
    return [
      for (final row in rows!)
        PendingAdjustment(
          userId: row['userId']! as String,
          requestId: row['requestId']! as String,
          amount: row['amount']! as int,
          note: row['note']! as String,
        ),
    ];
  });

  /// Kayıt dosyaya yazılmadan bitmez.
  Future<void> save(String adminId, PendingAdjustment adjustment) => _call(
    () => _channel.invokeMethod<void>('save', {
      'adminId': adminId,
      'userId': adjustment.userId,
      'requestId': adjustment.requestId,
      'amount': adjustment.amount,
      'note': adjustment.note,
    }),
  );

  Future<void> remove(String adminId, String userId) => _call(
    () => _channel.invokeMethod<void>('remove', {
      'adminId': adminId,
      'userId': userId,
    }),
  );

  Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException {
      throw const AppException(AppErrorCode.unexpected);
    }
  }
}
