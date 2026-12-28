import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text.dart';

/// CMP-AVATAR: profil görseli. Fotoğraf yoksa, yüklenirken ve hata olursa ad
/// ve soyadın baş harfleri görünür.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.name,
    this.photo,
    this.size = small,
  });

  static const double small = 44;

  /// Profil ekranlarında.
  static const double large = 72;

  final String name;

  /// Fotoğrafın baytları; çağıran ekran verir.
  final Future<Uint8List?>? photo;
  final double size;

  @override
  Widget build(BuildContext context) {
    // Ad her yerde görselin yanında yazar; ekran okuyucu ikinci kez okumaz.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: SizedBox.square(
          dimension: size,
          child: FutureBuilder<Uint8List?>(
            // Fotoğraf değişince ya da kalkınca öncekinin görüntüsü kalmaz.
            key: ObjectKey(photo),
            future: photo,
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) return _initials();
              return Image.memory(
                bytes,
                // Büyük fotoğraf bellekte ekrandaki boyuna yakın tutulur; iki
                // katı, yatay fotoğrafın kırpılınca bulanıklaşmasını önler.
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context) * 2)
                    .round(),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _initials(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _initials() {
    return ColoredBox(
      color: AppColors.navBorder,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initialsOf(name),
            style: AppText.button.copyWith(
              color: AppColors.primary,
              fontSize: size >= large ? 24 : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// Ad ve soyadın ilk harfleri, en çok iki: "Selin Koç" → "SK".
String initialsOf(String name) {
  final words = name.split(' ').where((word) => word.isNotEmpty).toList();
  if (words.isEmpty) return '';
  String first(String word) =>
      String.fromCharCode(word.runes.first)
          .replaceAll('i', 'İ')
          .replaceAll('ı', 'I')
          .toUpperCase();
  return words.length == 1
      ? first(words.first)
      : first(words.first) + first(words.last);
}
