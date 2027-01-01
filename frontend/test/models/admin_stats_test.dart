import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/admin_stats.dart';

import '../support/fake_admin_service.dart';

void main() {
  test('sekiz değer kendi alanına okunur', () {
    final stats = AdminStats.fromJson(const {
      'user_count': 1,
      'active_listing_count': 2,
      'completed_booking_count': 3,
      'open_report_count': 4,
      'circulating': 50,
      'held': 6,
      'minted': 70,
      'burned': 8,
    });
    expect(
      (
        stats.userCount,
        stats.activeListingCount,
        stats.completedBookingCount,
        stats.openReportCount,
      ),
      (1, 2, 3, 4),
    );
    expect(
      (stats.circulating, stats.held, stats.minted, stats.burned),
      (50, 6, 70, 8),
    );
    expect((stats.existing, stats.expected, stats.difference), (56, 62, -6));
  });

  test('[FR-024] fark, var olan kredi ile var olması gereken arasındadır', () {
    expect(adminStats().difference, 0);
    expect(adminStats(circulating: 9424).difference, 12);
    expect(adminStats(held: 603).difference, -12);
    expect(adminStats(minted: 10246).difference, 12);
    expect(adminStats(burned: 243).difference, 12);
  });
}
