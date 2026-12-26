import 'package:flutter/material.dart';

import 'screens/home/home_shell.dart';
import 'services/app_services.dart';
import 'state/app_state.dart';
import 'theme/turkish_localizations.dart';

/// Uygulamanın kökü: dil ayarı ve ilk ekran.
class KampusMentorApp extends StatelessWidget {
  const KampusMentorApp({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KampüsMentör',
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: turkishLocalizationsDelegates,
      home: HomeShell(services: services, state: state),
    );
  }
}
