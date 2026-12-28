import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';
import 'services/app_services.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/turkish_localizations.dart';
import 'widgets/error_view.dart';
import 'widgets/loading_view.dart';
import 'widgets/page_scaffold.dart';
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

/// Uygulamanın kökü: tema, dil ayarı ve oturum durumuna göre ilk ekran.
class KampusMentorApp extends StatefulWidget {
  const KampusMentorApp({
    super.key,
    required this.services,
    required this.state,
  });

  final AppServices services;
  final AppState state;

  @override
  State<KampusMentorApp> createState() => _KampusMentorAppState();
}

class _KampusMentorAppState extends State<KampusMentorApp> {
  late SessionStatus _status = widget.state.status;

  /// Oturum durumu değişince yenilenir; böylece eski durumun açık ekranları ve
  /// pencereleri geride kalmaz.
  var _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    widget.state.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.state.status == _status) return;
    setState(() {
      _status = widget.state.status;
      _navigator = GlobalKey<NavigatorState>();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KampüsMentör',
      color: AppColors.primary,
      theme: buildTheme(),
      navigatorKey: _navigator,
      navigatorObservers: [screenObserver],
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemBars,
        child: child!,
      ),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: turkishLocalizationsDelegates,
      home: switch (_status) {
        SessionStatus.loading => const PageScaffold.list(body: LoadingView()),
        SessionStatus.signedOut => LoginScreen(
          services: widget.services,
          state: widget.state,
        ),
        SessionStatus.signedIn => HomeShell(
          services: widget.services,
          state: widget.state,
        ),
        SessionStatus.failed => PageScaffold.list(
          body: ErrorView(
            error: widget.state.sessionError!,
            onRetry: widget.state.openSession,
          ),
        ),
      },
    );
  }
}
