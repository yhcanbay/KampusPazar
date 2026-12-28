import 'auth_service.dart';
import 'economy_service.dart';
import 'photo_service.dart';
import 'profile_service.dart';
import 'wallet_service.dart';

/// Bütün servislerin tek örneğini taşır; `main.dart`'ta bir kez kurulur.
class AppServices {
  const AppServices({
    required this.auth,
    required this.wallet,
    required this.economy,
    required this.profiles,
    required this.photos,
  });

  final AuthService auth;
  final WalletService wallet;
  final EconomyService economy;
  final ProfileService profiles;
  final PhotoService photos;
}
