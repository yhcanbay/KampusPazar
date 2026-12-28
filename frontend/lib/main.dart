import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'services/auth_session_storage.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final sessionStorage = AuthSessionStorage(
    SharedPreferencesLocalStorage(
      // SDK'nın kendi adıyla aynıdır; her Supabase projesinin kaydı ayrıdır.
      persistSessionKey:
          'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token',
    ),
  );
  final supabase = await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    authOptions: FlutterAuthClientOptions(localStorage: sessionStorage),
    postgrestOptions: const PostgrestClientOptions(
      retryEnabled: false,
      requestTimeout: Duration(seconds: 10),
    ),
  );
  final services = AppServices(
    auth: AuthService(supabase.client, sessionStorage),
  );
  final state = AppState(services);
  unawaited(state.openSession());
  runApp(KampusMentorApp(services: services, state: state));
}
