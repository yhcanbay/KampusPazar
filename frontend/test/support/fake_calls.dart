import 'dart:async';

import 'package:kampusmentor/services/app_exception.dart';

/// Sahte servislerin ortak bölümü: çağrıları yazar, isteneni bekletir ya da
/// hatayla bitirir.
mixin FakeCalls {
  final calls = <String>[];

  /// Adı verilen çağrının bir sonraki çalışmasında vereceği hata.
  final failures = <String, AppErrorCode>{};

  /// Adı verilen çağrının, silinene kadar her çalışmasında vereceği hata.
  final outages = <String, AppErrorCode>{};

  /// Adı verilen çağrı, buradaki işlem bitene kadar bekler.
  final pending = <String, Completer<void>>{};

  /// Adı [name] olan çağrılar.
  List<String> named(String name) =>
      calls.where((call) => call.split(' ').first == name).toList();

  void Function()? get onAccountSuspended => null;

  Future<void> record(String name, [String arguments = '']) async {
    calls.add(arguments.isEmpty ? name : '$name $arguments');
    await pending[name]?.future;
    final failure = failures.remove(name) ?? outages[name];
    if (failure == null) return;
    if (failure == AppErrorCode.accountSuspended) onAccountSuspended?.call();
    throw AppException(failure);
  }
}
