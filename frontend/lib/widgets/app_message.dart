import 'package:flutter/material.dart';

import '../services/app_exception.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// UX-007: her ekranda geçerli hata metinleri ve sık istek uyarısı.
String errorMessage(AppException error) => switch (error.code) {
  AppErrorCode.network => 'İnternet bağlantını kontrol edip tekrar dene.',
  AppErrorCode.stateChanged => 'Bu arada durum değişti. Ekran yenilendi.',
  AppErrorCode.creditLimitExceeded => 'Kredi tutarı desteklenen sınırı aşıyor.',
  AppErrorCode.tooManyRequests =>
    'Çok sık denedin. Biraz bekleyip tekrar dene.',
  _ => 'Bir şeyler ters gitti. Tekrar dene.',
};

/// CMP-MESSAGE: ekranın altında 4 saniye görünen kısa mesaj.
void showMessage(BuildContext context, String text) => _show(context, text);

/// Hata simgeli kısa mesaj; metni [errorMessage] verir. Askıda oturum kapanır
/// ve nedenini giriş ekranı yazar; ayrıca mesaj gösterilmez.
void showError(BuildContext context, AppException error) {
  if (error.code == AppErrorCode.accountSuspended) return;
  _show(context, errorMessage(error), isError: true);
}

void _show(BuildContext context, String text, {bool isError = false}) {
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.fixed,
        elevation: 0,
        backgroundColor: AppColors.primary,
        content: Row(
          spacing: AppSpace.sm,
          children: [
            if (isError)
              const Icon(Icons.error_outline, color: AppColors.onPrimary),
            Expanded(
              child: Text(
                text,
                style: AppText.body.copyWith(color: AppColors.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
}
