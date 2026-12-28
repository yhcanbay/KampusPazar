import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_exception.dart';
import 'auth_service.dart';
import 'supabase_call.dart';
import 'uuid.dart';

/// Telefondan seçilmiş, henüz kaydedilmemiş fotoğraf.
class PickedPhoto {
  const PickedPhoto({
    required this.path,
    required this.bytes,
    required this.mimeType,
  });

  /// Yükleneceği yol. Yeniden denenen kayıt aynı dosyayı kullansın diye
  /// fotoğraf seçilince belirlenir.
  final String path;
  final Uint8List bytes;
  final String mimeType;
}

/// Profil fotoğrafları.
class PhotoService {
  PhotoService(this._client, this._auth);

  static const _picker = MethodChannel('com.kampusmentor.app/photo');
  static const _uploadTimeout = Duration(seconds: 30);

  final SupabaseClient _client;
  final AuthService _auth;

  /// Oturum boyunca indirilen ve yüklenen fotoğraflar; anahtar dosya yoludur.
  final _photos = <String, Future<Uint8List?>>{};

  StorageFileApi get _files => _client.storage.from('avatars');

  /// Android'in dosya seçicisini açar. Kullanıcı vazgeçerse `null` döner;
  /// dosya JPG ya da PNG değilse ya da 2 MB'ı aşıyorsa `invalidInput` verir.
  Future<PickedPhoto?> pick() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AppException(AppErrorCode.unexpected);
    try {
      final image = await _picker.invokeMapMethod<String, Object>('pickImage');
      if (image == null) return null;
      final mimeType = image['mimeType']! as String;
      final extension = mimeType == 'image/png' ? 'png' : 'jpg';
      return PickedPhoto(
        path: '$userId/${newUuid()}.$extension',
        bytes: image['bytes']! as Uint8List,
        mimeType: mimeType,
      );
    } on PlatformException catch (error) {
      throw AppException(
        error.code == 'invalid_file'
            ? AppErrorCode.invalidInput
            : AppErrorCode.unexpected,
      );
    }
  }

  /// Dosya önceki bir denemede yüklendiyse yükleme tamamlanmış sayılır.
  Future<void> upload(PickedPhoto photo) async {
    try {
      await _guard(
        () => _files.uploadBinary(
          photo.path,
          photo.bytes,
          fileOptions: FileOptions(contentType: photo.mimeType),
        ),
        timeout: _uploadTimeout,
      );
    } on AppException catch (error) {
      if (error.code != AppErrorCode.alreadyExists) rethrow;
    }
    _photos[photo.path] = Future.value(photo.bytes);
  }

  /// Fotoğrafın baytları; aynı yol oturum boyunca bir kez indirilir.
  /// İndirilemezse `null` döner ve sonraki istekte yeniden denenir.
  Future<Uint8List?> load(String path) => _photos[path] ??= _download(path);

  Future<Uint8List?> _download(String path) async {
    try {
      return await _guard(() async {
        try {
          return await _files.download(path);
        } on StorageException catch (error) {
          throw _withServerCode(error);
        }
      });
    } on AppException {
      _photos.remove(path);
      return null;
    }
  }

  /// Storage hataları HTTP 400 ile döner, asıl kod yanıtın içindedir. SDK bu
  /// kodu yalnız indirmede okumaz ve yanıtı olduğu gibi mesaja yazar.
  static StorageException _withServerCode(StorageException error) {
    try {
      return StorageException.fromJson(
        jsonDecode(error.message) as Map<String, dynamic>,
        error.statusCode,
      );
    } on FormatException {
      return error;
    }
  }

  /// Dosyaları siler. Silinemeyen dosya hata sayılmaz.
  Future<void> remove(Iterable<String> paths) async {
    if (paths.isEmpty) return;
    paths.forEach(_photos.remove);
    try {
      await _guard(() => _files.remove(paths.toList()));
    } on AppException {
      // Geride kullanılmayan bir dosya kalır.
    }
  }

  /// Bellekteki fotoğrafları siler; oturum kapanınca çağrılır.
  void clear() => _photos.clear();

  Future<T> _guard<T>(
    Future<T> Function() call, {
    Duration timeout = requestTimeout,
  }) => guard(
    call,
    onStorageAccessDenied: _auth.checkSession,
    onAccountSuspended: _auth.onAccountSuspended,
    timeout: timeout,
  );
}
