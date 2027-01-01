import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Bilgisayardaki [port]'a bağlanan, [userId] ile oturum açmış istemci.
Future<SupabaseClient> signedInClient(int port, String userId) async {
  final client = SupabaseClient(
    'http://127.0.0.1:$port',
    'deneme',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  String part(Object value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  await client.auth.setInitialSession(
    jsonEncode({
      'access_token':
          '${part({'alg': 'HS256'})}.${part({'sub': userId, 'exp': 4102444800})}.x',
      'refresh_token': 'x',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': 4102444800,
      'user': {
        'id': userId,
        'aud': 'authenticated',
        'app_metadata': <String, Object>{},
        'user_metadata': <String, Object>{},
        'created_at': '2026-12-20T00:00:00Z',
      },
    }),
  );
  return client;
}
