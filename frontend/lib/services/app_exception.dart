/// Ekranların tanıdığı hata kodları.
enum AppErrorCode {
  network,
  unexpected,
  stateChanged,
  forbidden,
  invalidInput,
  accountSuspended,
  insufficientBalance,
  priceChanged,
  capacityFull,
  puzzleExpired,
  alreadyExists,
  creditLimitExceeded,
  emailTaken,
  invalidCredentials,
  emailNotConfirmed,
  invalidCode,
  samePassword,
  tooManyRequests,
}

/// Servislerin ekranlara ilettiği tek hata türü.
class AppException implements Exception {
  const AppException(this.code);

  final AppErrorCode code;

  @override
  String toString() => 'AppException(${code.name})';
}
