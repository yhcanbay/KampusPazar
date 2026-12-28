import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exception.dart';

const _requestTimeout = Duration(seconds: 10);

/// Postgres fonksiyonlarının döndürdüğü sabit kodlar.
const _databaseCodes = {
  'insufficient_balance': AppErrorCode.insufficientBalance,
  'price_changed': AppErrorCode.priceChanged,
  'capacity_full': AppErrorCode.capacityFull,
  'state_changed': AppErrorCode.stateChanged,
  'puzzle_expired': AppErrorCode.puzzleExpired,
  'account_suspended': AppErrorCode.accountSuspended,
  'forbidden': AppErrorCode.forbidden,
  'invalid_input': AppErrorCode.invalidInput,
  'credit_limit_exceeded': AppErrorCode.creditLimitExceeded,
};

/// Postgres'in kendi hata kodları (SQLSTATE).
const _sqlStates = {
  '42501': AppErrorCode.forbidden,
  '23514': AppErrorCode.invalidInput,
  '23502': AppErrorCode.invalidInput,
  '22P02': AppErrorCode.invalidInput,
  '23505': AppErrorCode.alreadyExists,
  '22003': AppErrorCode.creditLimitExceeded,
};

/// Bir Supabase çağrısını 10 saniyeyle sınırlar ve hatasını [AppException]'a
/// çevirir. Çağrı yeniden denenmez.
///
/// [onAccountSuspended], askı hatası bu çağrıda ortaya çıktıysa çalışır. Hazır
/// gelen [AppException], onu üreten çağrıda bildirildiği için aynen yayılır.
Future<T> guard<T>(
  Future<T> Function() call, {
  AppErrorCode? Function(AuthException)? onAuthError,
  Future<void> Function()? onStorageAccessDenied,
  void Function()? onAccountSuspended,
}) async {
  try {
    return await call().timeout(_requestTimeout);
  } on AppException {
    rethrow;
  } catch (error) {
    if (_isStorageAccessDenied(error) && onStorageAccessDenied != null) {
      await _checkSession(onStorageAccessDenied);
    }
    final code = _codeOf(error, onAuthError);
    _log(error, code);
    if (code == AppErrorCode.accountSuspended) onAccountSuspended?.call();
    throw AppException(code);
  }
}

AppErrorCode _codeOf(
  Object error,
  AppErrorCode? Function(AuthException)? onAuthError,
) {
  return switch (error) {
    TimeoutException() ||
    SocketException() ||
    // Durum kodu varsa sunucuya ulaşılmıştır; hata sunucudadır.
    AuthRetryableFetchException(statusCode: null) => AppErrorCode.network,
    AuthException() => onAuthError?.call(error) ?? AppErrorCode.unexpected,
    StorageException(statusCode: '413' || '415') => AppErrorCode.invalidInput,
    PostgrestException(:final message, :final code) =>
      _databaseCodes[message] ?? _sqlStates[code] ?? AppErrorCode.unexpected,
    _ => AppErrorCode.unexpected,
  };
}

bool _isStorageAccessDenied(Object error) =>
    error is StorageException &&
    (error.statusCode == '401' || error.statusCode == '403');

/// Dosya reddinin askıdan kaynaklanıp kaynaklanmadığını sorar. Yalnız askı
/// hatası yayılır; denetimin başka bir hatası ilk reddin sonucunu değiştirmez.
Future<void> _checkSession(Future<void> Function() check) async {
  try {
    await check().timeout(_requestTimeout);
  } on AppException catch (error) {
    if (error.code == AppErrorCode.accountSuspended) rethrow;
  } catch (error) {
    _log(error, AppErrorCode.unexpected);
  }
}

/// Yalnız geliştirme sürümünde, hatanın türünü ve kodunu yazar. Hata metni
/// e-posta gibi kişisel bilgi taşıyabildiği için yazılmaz.
void _log(Object error, AppErrorCode code) {
  if (!kDebugMode) return;
  final sourceCode = switch (error) {
    AuthException(:final code) => code,
    StorageException(:final statusCode) => statusCode,
    PostgrestException(:final code) => code,
    _ => null,
  };
  debugPrint('Supabase: ${error.runtimeType} ($sourceCode) -> ${code.name}');
}
