import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/ledger_entry.dart';
import 'package:kampusmentor/models/listing.dart';

void main() {
  Map<String, dynamic> person(String id, String name) => {
    'id': id,
    'full_name': name,
    'avatar_url': null,
    'rating_avg': 4.8,
    'rating_count': 12,
    'class_year': 4,
    'department': {'name': 'Matematik'},
  };

  Map<String, dynamic> row() => {
    'id': 'b1',
    'listing_id': 'l1',
    'price_snapshot': 30,
    'fee_percent_snapshot': 10,
    'status': 'completed',
    'note': 'Vizeden önce',
    'created_at': '2026-12-18T07:12:00+00:00',
    'status_changed_at': '2026-12-20T13:20:00+00:00',
    'accepted_at': '2026-12-18T09:40:00+00:00',
    'delivered_at': '2026-12-19T13:20:00+00:00',
    'completed_at': '2026-12-20T13:20:00+00:00',
    'cancelled_at': null,
    'dispute_reason': 'Eksik teslim',
    'listing': {
      'title': 'Calculus',
      'type': 'offer',
      'owner_id': 'selin',
      'capacity': 3,
    },
    'applicant': person('elif', 'Elif Aydın'),
    'buyer': person('elif', 'Elif Aydın'),
    'seller': person('selin', 'Selin Koç'),
    'escrow': {
      'amount': 30,
      'fee_amount': 3,
      'status': 'released',
      'resolution_note': 'İş yapılmış.',
    },
    'my_review': {
      'id': 'r1',
      'rating': 5,
      'comment': null,
      'created_at': '2026-12-20T14:00:00+00:00',
      'reviewer_id': 'elif',
      'reviewer': {'full_name': 'Elif Aydın'},
    },
  };

  test('rezervasyon satırının bütün alanları okunur', () {
    final booking = Booking.fromJson(row());
    expect(booking.id, 'b1');
    expect(booking.listingId, 'l1');
    expect(booking.listingTitle, 'Calculus');
    expect(booking.listingType, ListingType.offer);
    expect(booking.listingOwnerId, 'selin');
    expect(booking.listingCapacity, 3);
    expect(booking.applicant.fullName, 'Elif Aydın');
    expect(booking.buyer.id, 'elif');
    expect(booking.seller.id, 'selin');
    expect(booking.price, 30);
    expect(booking.feePercent, 10);
    expect(booking.status, BookingStatus.completed);
    expect(booking.note, 'Vizeden önce');
    expect(booking.createdAt, DateTime.utc(2026, 12, 18, 7, 12));
    expect(booking.statusChangedAt, DateTime.utc(2026, 12, 20, 13, 20));
    expect(booking.acceptedAt, DateTime.utc(2026, 12, 18, 9, 40));
    expect(booking.deliveredAt, DateTime.utc(2026, 12, 19, 13, 20));
    expect(booking.completedAt, DateTime.utc(2026, 12, 20, 13, 20));
    expect(booking.cancelledAt, isNull);
    expect(booking.disputeReason, 'Eksik teslim');
    expect(booking.escrow!.amount, 30);
    expect(booking.escrow!.feeAmount, 3);
    expect(booking.escrow!.status, EscrowStatus.released);
    expect(booking.escrow!.resolutionNote, 'İş yapılmış.');
    expect(booking.myReview!.rating, 5);
  });

  test('emaneti ve değerlendirmesi olmayan başvuru okunur', () {
    final booking = Booking.fromJson({
      ...row(),
      'status': 'requested',
      'note': null,
      'accepted_at': null,
      'delivered_at': null,
      'completed_at': null,
      'dispute_reason': null,
      'escrow': null,
      'my_review': null,
    });
    expect(booking.status, BookingStatus.requested);
    expect(booking.escrow, isNull);
    expect(booking.myReview, isNull);
    expect(booking.acceptedAt, isNull);
  });

  test('kredi hareketinin yalnız rezervasyon kimliği okunur', () {
    LedgerEntry entry(String? refType, String? refId) => LedgerEntry.fromJson({
      'id': 'e1',
      'type': 'escrow_hold',
      'amount': -30,
      'balance_after': 20,
      'created_at': '2026-12-18T07:12:00+00:00',
      'note': null,
      'ref_type': refType,
      'ref_id': refId,
    });
    expect(entry('booking', 'b1').bookingId, 'b1');
    expect(entry('game_play', 'p1').bookingId, isNull);
    expect(entry(null, null).bookingId, isNull);
  });
}
