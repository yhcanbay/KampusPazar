import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/listing.dart';
import 'package:kampusmentor/models/review.dart';
import 'package:kampusmentor/services/booking_service.dart';

import 'fake_calls.dart';
import 'fake_listing_service.dart';

const keremPerson = ListingOwner(
  id: 'kerem',
  fullName: 'Kerem Tunç',
  avatarUrl: null,
  ratingAvg: 0,
  ratingCount: 0,
  departmentName: 'Fizik',
  classYear: 2,
);

/// [applicant]'ın [owner]'ın ilanına yaptığı başvuru. Taraflar ve emanet,
/// ilanın türünden ve durumdan çıkarılır.
Booking booking({
  String id = 'a',
  ListingType type = ListingType.offer,
  ListingOwner owner = selinOwner,
  ListingOwner applicant = elifOwner,
  BookingStatus status = BookingStatus.requested,
  String title = 'Calculus 1-2 eğitimi veriyorum',
  int capacity = 1,
  int price = 30,
  int feePercent = 10,
  String? note,
  DateTime? statusChangedAt,
  DateTime? acceptedAt,
  DateTime? deliveredAt,
  String? disputeReason,
  String? resolutionNote,
  Review? myReview,
}) {
  final isOffer = type == ListingType.offer;
  final escrowStatus = switch (status) {
    BookingStatus.requested => isOffer ? EscrowStatus.held : null,
    BookingStatus.rejected => isOffer ? EscrowStatus.refunded : null,
    BookingStatus.accepted ||
    BookingStatus.delivered ||
    BookingStatus.disputed => EscrowStatus.held,
    BookingStatus.completed => EscrowStatus.released,
    BookingStatus.cancelled || BookingStatus.refunded => EscrowStatus.refunded,
  };
  return Booking(
    id: id,
    listingId: 'listing-$id',
    listingTitle: title,
    listingType: type,
    listingOwnerId: owner.id,
    listingCapacity: capacity,
    applicant: applicant,
    buyer: isOffer ? applicant : owner,
    seller: isOffer ? owner : applicant,
    price: price,
    feePercent: feePercent,
    status: status,
    note: note,
    createdAt: DateTime(2026, 12, 18, 10, 12),
    statusChangedAt: statusChangedAt ?? DateTime(2026, 12, 20, 16, 20),
    acceptedAt: acceptedAt,
    deliveredAt: deliveredAt,
    completedAt: null,
    cancelledAt: null,
    disputeReason: disputeReason,
    escrow: escrowStatus == null
        ? null
        : Escrow(
            amount: price,
            feeAmount: escrowStatus == EscrowStatus.released
                ? price * feePercent ~/ 100
                : null,
            status: escrowStatus,
            resolutionNote: resolutionNote,
          ),
    myReview: myReview,
  );
}

final myReview = Review(
  id: 'review',
  rating: 5,
  comment: null,
  reviewerId: 'elif',
  reviewerName: 'Elif Aydın',
  createdAt: DateTime(2026, 12, 20, 17),
);

/// Ağa bağlanmayan [BookingService].
class FakeBookingService with FakeCalls implements BookingService {
  void Function()? onSuspended;

  @override
  void Function()? get onAccountSuspended => onSuspended;

  /// Durumu en son değişen başta.
  List<Booking> bookings = [];

  /// Adı verilen işlem başarılı olunca [bookings]'in yerine geçenler.
  final results = <String, List<Booking>>{};

  List<Booking> _in(List<BookingStatus> statuses) => [
    for (final booking in bookings)
      if (statuses.contains(booking.status)) booking,
  ];

  @override
  Future<List<Booking>> fetchOngoing() async {
    await record('fetchOngoing');
    return _in(BookingStatus.open);
  }

  @override
  Future<List<Booking>> fetchPast(int offset) async {
    await record('fetchPast', '$offset');
    return _in(BookingStatus.closed).skip(offset).take(20).toList();
  }

  @override
  Future<Booking?> fetchBooking(String id) async {
    // Yanıt, isteğin gönderildiği andaki rezervasyondur.
    final booking = bookings.where((booking) => booking.id == id).firstOrNull;
    await record('fetchBooking', id);
    return booking;
  }

  Future<void> _change(String name, String arguments) async {
    await record(name, arguments);
    bookings = results[name] ?? bookings;
  }

  @override
  Future<String> apply(String listingId, int price, String note) async {
    await record('apply', '$listingId|$price|$note');
    return 'booking';
  }

  @override
  Future<void> accept(String id) => _change('accept', id);

  @override
  Future<void> reject(String id) => _change('reject', id);

  @override
  Future<void> cancel(String id) => _change('cancel', id);

  @override
  Future<void> markDelivered(String id) => _change('markDelivered', id);

  @override
  Future<void> confirmReceived(String id) => _change('confirmReceived', id);

  @override
  Future<void> openDispute(String id, String reason) =>
      _change('openDispute', '$id|$reason');

  @override
  Future<void> addReview(
    String bookingId,
    String revieweeId,
    int rating,
    String comment,
  ) => _change('addReview', '$bookingId|$revieweeId|$rating|$comment');
}
