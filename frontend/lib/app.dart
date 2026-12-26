import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home/home_shell.dart';
import 'services/app_services.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/turkish_localizations.dart';
import 'widgets/reload_on_return.dart';

/// Sistem çubuklarının zemini beyaz kâğıttır; simgeleri, telefon karanlık
/// kipteyken de koyudur.
const _systemBars = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarColor: AppColors.surface,
  systemNavigationBarIconBrightness: Brightness.dark,
);

/// Uygulamanın kökü: tema, dil ayarı ve ilk ekran.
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
      color: AppColors.primary,
      theme: buildTheme(),
      navigatorObservers: [screenObserver],
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemBars,
        child: child!,
      ),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: turkishLocalizationsDelegates,
      home: HomeShell(services: services, state: state),
    );
  }
}
