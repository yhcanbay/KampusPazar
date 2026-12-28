import 'auth_service.dart';

/// Bütün servislerin tek örneğini taşır; `main.dart`'ta bir kez kurulur.
class AppServices {
  const AppServices({required this.auth});

  final AuthService auth;
}
