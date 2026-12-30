import 'package:kampusmentor/services/booking_service.dart';

import 'fake_calls.dart';

/// Ağa bağlanmayan [BookingService].
class FakeBookingService with FakeCalls implements BookingService {
  @override
  Future<String> apply(String listingId, int price, String note) async {
    await record('apply', '$listingId|$price|$note');
    return 'booking';
  }
}
