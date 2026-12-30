import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'supabase_call.dart';

/// Rezervasyonlar.
class BookingService {
  BookingService(this._client, this._auth);

  final SupabaseClient _client;
  final AuthService _auth;

  /// İlana başvurur ve rezervasyonun kimliğini döner. [price], başvuranın
  /// ekranda gördüğü kredidir; ilanınki değiştiyse `priceChanged` hatası verir.
  /// [note] boş olabilir.
  Future<String> apply(String listingId, int price, String note) => guard(
    () => _client.rpc<String>(
      'apply_booking',
      params: {'p_listing_id': listingId, 'p_price': price, 'p_note': note},
    ),
    onAccountSuspended: _auth.onAccountSuspended,
  );
}
