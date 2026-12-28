import 'dart:convert';
import 'dart:typed_data';

import 'package:kampusmentor/services/photo_service.dart';

import 'fake_calls.dart';

/// 1 × 1 birimlik geçerli bir PNG.
final pngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6'
  'kgAAAABJRU5ErkJggg==',
);

PickedPhoto pickedPhoto(String path) =>
    PickedPhoto(path: path, bytes: pngBytes, mimeType: 'image/png');

/// Ağa ve dosya seçicisine bağlanmayan [PhotoService].
class FakePhotoService with FakeCalls implements PhotoService {
  FakePhotoService({this.onAccountSuspended});

  @override
  final void Function()? onAccountSuspended;

  /// Seçicinin sırayla vereceği fotoğraflar; bitince kullanıcı vazgeçer.
  final picks = <PickedPhoto>[];

  /// İndirilebilen fotoğraflar.
  final stored = <String, Uint8List>{};

  @override
  Future<PickedPhoto?> pick() async {
    await record('pick');
    return picks.isEmpty ? null : picks.removeAt(0);
  }

  @override
  Future<void> upload(PickedPhoto photo) async {
    await record('upload', photo.path);
    stored[photo.path] = photo.bytes;
  }

  @override
  Future<Uint8List?> load(String path) async {
    calls.add('load $path');
    return stored[path];
  }

  @override
  Future<void> remove(Iterable<String> paths) async {
    if (paths.isEmpty) return;
    calls.add('remove ${paths.join(' ')}');
    paths.forEach(stored.remove);
  }

  @override
  void clear() => calls.add('clear');
}
