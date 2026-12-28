import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/photo_service.dart';
import 'app_avatar.dart';

/// Kullanıcının fotoğrafını indirip gösteren profil görseli.
class UserAvatar extends StatefulWidget {
  const UserAvatar({
    super.key,
    required this.photos,
    required this.name,
    required this.path,
    this.size = AppAvatar.small,
  });

  final PhotoService photos;
  final String name;

  /// Fotoğrafın dosya yolu; fotoğraf yoksa boştur.
  final String? path;
  final double size;

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path) _load();
  }

  void _load() {
    final path = widget.path;
    _photo = path == null ? null : widget.photos.load(path);
  }

  @override
  Widget build(BuildContext context) =>
      AppAvatar(name: widget.name, photo: _photo, size: widget.size);
}
