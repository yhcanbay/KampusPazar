import 'listing.dart';
import 'review.dart';

/// Rezervasyonun durumu. Adlar veritabanındakiyle aynıdır.
enum BookingStatus {
  /// Başvuruldu, ilan sahibinin yanıtı bekleniyor.
  requested,
  accepted,

  /// Yardım eden işi tamamladığını bildirdi.
  delivered,

  /// İtiraz edildi, moderatörün kararı bekleniyor.
  disputed,
  completed,
  rejected,
  cancelled,

  /// Moderatör krediyi yardım alana geri verdi.
  refunded;

  /// Süren işlerin durumları.
  static const open = [requested, accepted, delivered, disputed];

  /// Biten işlerin durumları.
  static const closed = [completed, rejected, cancelled, refunded];
}

/// Emanetteki kredinin durumu. Adlar veritabanındakiyle aynıdır.
enum EscrowStatus { held, released, refunded }

/// Rezervasyon bitene kadar bekletilen kredi.
class Escrow {
  const Escrow({
    required this.amount,
    required this.feeAmount,
    required this.status,
    required this.resolutionNote,
  });

  factory Escrow.fromJson(Map<String, dynamic> json) => Escrow(
    amount: json['amount'] as int,
    feeAmount: json['fee_amount'] as int?,
    status: EscrowStatus.values.byName(json['status'] as String),
    resolutionNote: json['resolution_note'] as String?,
  );

  final int amount;

  /// Yakılan kesinti; yalnız kredi yardım edene geçtiyse doludur.
  final int? feeAmount;
  final EscrowStatus status;

  /// İtirazı çözen moderatörün gerekçesi.
  final String? resolutionNote;
}

/// Bir ilana yapılan başvuru ve ondan doğan iş.
class Booking {
  const Booking({
    required this.id,
    required this.listingId,
    required this.listingTitle,
    required this.listingType,
    required this.listingOwnerId,
    required this.listingCapacity,
    required this.applicant,
    required this.buyer,
    required this.seller,
    required this.price,
    required this.feePercent,
    required this.status,
    required this.note,
    required this.createdAt,
    required this.statusChangedAt,
    required this.acceptedAt,
    required this.deliveredAt,
    required this.completedAt,
    required this.cancelledAt,
    required this.disputeReason,
    required this.escrow,
    required this.myReview,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    final listing = json['listing'] as Map<String, dynamic>;
    final escrow = json['escrow'] as Map<String, dynamic>?;
    final myReview = json['my_review'] as Map<String, dynamic>?;
    return Booking(
      id: json['id'] as String,
      listingId: json['listing_id'] as String,
      listingTitle: listing['title'] as String,
      listingType: ListingType.values.byName(listing['type'] as String),
      listingOwnerId: listing['owner_id'] as String,
      listingCapacity: listing['capacity'] as int,
      applicant: _person(json['applicant']),
      buyer: _person(json['buyer']),
      seller: _person(json['seller']),
      price: json['price_snapshot'] as int,
      feePercent: json['fee_percent_snapshot'] as int,
      status: BookingStatus.values.byName(json['status'] as String),
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      statusChangedAt: DateTime.parse(json['status_changed_at'] as String),
      acceptedAt: _date(json['accepted_at']),
      deliveredAt: _date(json['delivered_at']),
      completedAt: _date(json['completed_at']),
      cancelledAt: _date(json['cancelled_at']),
      disputeReason: json['dispute_reason'] as String?,
      escrow: escrow == null ? null : Escrow.fromJson(escrow),
      myReview: myReview == null ? null : Review.fromJson(myReview),
    );
  }

  /// [Booking.fromJson]'ın beklediği sütunlar; `my_review` ayrıca istenir.
  static const columns =
      'id, listing_id, price_snapshot, fee_percent_snapshot, status, note, '
      'created_at, status_changed_at, accepted_at, delivered_at, '
      'completed_at, cancelled_at, dispute_reason, '
      'listing:listings(title, type, owner_id, capacity), '
      'applicant:profiles!applicant_id(${ListingOwner.columns}), '
      'buyer:profiles!buyer_id(${ListingOwner.columns}), '
      'seller:profiles!seller_id(${ListingOwner.columns}), '
      'escrow:escrows(amount, fee_amount, status, resolution_note)';

  static ListingOwner _person(Object? json) =>
      ListingOwner.fromJson(json! as Map<String, dynamic>);

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  final String id;
  final String listingId;
  final String listingTitle;
  final ListingType listingType;
  final String listingOwnerId;

  /// Teklif ilanında aynı anda yardım edilebilen kişi sayısı.
  final int listingCapacity;

  /// Başvuran; [buyer] ya da [seller]'dır.
  final ListingOwner applicant;

  /// Yardım alan; krediyi öder.
  final ListingOwner buyer;

  /// Yardım eden; krediyi kazanır.
  final ListingOwner seller;

  /// Başvuru anındaki fiyat; ilanınki sonradan değişse de aynı kalır.
  final int price;

  /// Başvuru anındaki kesinti yüzdesi.
  final int feePercent;
  final BookingStatus status;

  /// Başvuranın notu.
  final String? note;
  final DateTime createdAt;
  final DateTime statusChangedAt;
  final DateTime? acceptedAt;
  final DateTime? deliveredAt;
  final DateTime? completedAt;
  final DateTime? cancelledAt;
  final String? disputeReason;

  /// Talep ilanında kabule kadar boştur.
  final Escrow? escrow;

  /// Oturumdaki kullanıcının bu iş için yazdığı değerlendirme.
  final Review? myReview;

  /// İş tamamlanınca yakılacak kredi.
  int get fee => price * feePercent ~/ 100;

  /// İş tamamlanınca yardım edene geçecek kredi.
  int get net => price - fee;
}
