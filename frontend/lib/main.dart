import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config.dart';
import 'services/admin_service.dart';
import 'services/app_services.dart';
import 'services/auth_service.dart';
import 'services/auth_session_storage.dart';
import 'services/block_service.dart';
import 'services/booking_service.dart';
import 'services/chat_service.dart';
import 'services/economy_service.dart';
import 'services/favorite_service.dart';
import 'services/game_service.dart';
import 'services/home_service.dart';
import 'services/listing_service.dart';
import 'services/moderation_service.dart';
import 'services/notification_service.dart';
import 'services/photo_service.dart';
import 'services/profile_service.dart';
import 'services/wallet_service.dart';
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
  final auth = AuthService(supabase.client, sessionStorage);
  final services = AppServices(
    auth: auth,
    wallet: WalletService(supabase.client, auth),
    economy: EconomyService(supabase.client, auth),
    profiles: ProfileService(supabase.client, auth),
    photos: PhotoService(supabase.client, auth),
    listings: ListingService(supabase.client, auth),
    favorites: FavoriteService(supabase.client, auth),
    bookings: BookingService(supabase.client, auth),
    chat: ChatService(supabase.client, auth),
    games: GameService(supabase.client, auth),
    notifications: NotificationService(supabase.client, auth),
    home: HomeService(supabase.client, auth),
    moderation: ModerationService(supabase.client, auth),
    blocks: BlockService(supabase.client, auth),
    admin: AdminService(supabase.client, auth),
  );
  final state = AppState(services);
  unawaited(state.openSession());
  runApp(KampusMentorApp(services: services, state: state));
}
