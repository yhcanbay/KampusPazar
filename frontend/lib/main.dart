import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config.dart';
import 'services/app_services.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
    postgrestOptions: const PostgrestClientOptions(
      retryEnabled: false,
      requestTimeout: Duration(seconds: 10),
    ),
  );
  runApp(KampusMentorApp(services: const AppServices(), state: AppState()));
}
