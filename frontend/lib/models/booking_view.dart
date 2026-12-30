import '../widgets/format.dart';
import 'booking.dart';
import 'listing.dart';

/// Rezervasyon detayındaki düğmeler.
enum BookingAction {
  accept('Kabul et'),
  reject('Reddet'),

  /// Başvuran, kabulden önce vazgeçer.
  withdraw('Başvurudan vazgeç'),

  /// Yardım eden, kabulden sonra işi iptal eder.
  cancel('İşi iptal et'),
  markDelivered('Tamamlandı'),
  confirmReceived('Yardımı aldım'),
  dispute('İtiraz et'),
  review('Değerlendir');

  const BookingAction(this.label);

  /// Düğmenin adı.
  final String label;
}

/// Bir işlemin onay sorusu ve başarı mesajı.
typedef BookingConfirmation = ({
  String question,
  String? detail,
  String confirmLabel,
  String success,
});

/// Zaman çizelgesinin bir adımı; gerçekleşmediyse [date] boştur.
typedef BookingStep = ({String label, DateTime? date});

/// Rezervasyonun, taraflardan birinin ekranında nasıl göründüğü: durum adı,
/// sıranın kimde olduğu, düğmeler ve metinler.
///
/// Yalnız gösterimi belirler; yetkiyi ve durum geçişini Postgres fonksiyonları
/// denetler.
class BookingView {
  const BookingView(this.booking, this.userId);

  final Booking booking;

  /// Ekrana bakan taraf.
  final String userId;

  BookingStatus get _status => booking.status;

  bool get isListingOwner => booking.listingOwnerId == userId;

  /// Yardım alan mı? Değilse yardım edendir.
  bool get isBuyer => booking.buyer.id == userId;

  bool get isOpen => BookingStatus.open.contains(_status);

  /// Karşı taraf.
  ListingOwner get other => isBuyer ? booking.seller : booking.buyer;

  String get roleText => isBuyer ? 'Yardım alıyorsun' : 'Yardım ediyorsun';

  String get statusText => switch (_status) {
    BookingStatus.requested =>
      isListingOwner ? 'Yeni başvuru' : 'Yanıt bekleniyor',
    BookingStatus.accepted => 'Sürüyor',
    BookingStatus.delivered => isBuyer ? 'Onayını bekliyor' : 'Onay bekleniyor',
    BookingStatus.disputed => 'İtiraz inceleniyor',
    BookingStatus.completed => 'Tamamlandı',
    BookingStatus.rejected => 'Reddedildi',
    BookingStatus.cancelled => 'İptal edildi',
    BookingStatus.refunded => 'İade edildi',
  };

  /// Sıradaki adımı bu kullanıcı mı atacak?
  bool get isMyTurn => switch (_status) {
    BookingStatus.requested => isListingOwner,
    BookingStatus.accepted => !isBuyer,
    BookingStatus.delivered => isBuyer,
    _ => false,
  };

  /// Kullanıcı biten işi değerlendirebilir mi? Her taraf bir kez değerlendirir.
  bool get canReview =>
      _status == BookingStatus.completed && booking.myReview == null;

  /// Ekranın altındaki düğmeler. İki tanesi yan yana durur: soldaki ikincil,
  /// sağdaki birincildir.
  List<BookingAction> get actions => switch (_status) {
    BookingStatus.requested =>
      isListingOwner
          ? const [BookingAction.reject, BookingAction.accept]
          : const [BookingAction.withdraw],
    BookingStatus.accepted =>
      isBuyer
          ? const [BookingAction.dispute]
          : const [BookingAction.cancel, BookingAction.markDelivered],
    BookingStatus.delivered =>
      isBuyer
          ? const [BookingAction.dispute, BookingAction.confirmReceived]
          : const [],
    BookingStatus.completed =>
      canReview ? const [BookingAction.review] : const [],
    _ => const [],
  };

  /// İş tamamlanınca yakılacak kredi.
  int get fee => booking.price * booking.feePercent ~/ 100;

  /// İş tamamlanınca yardım edene geçecek kredi.
  int get net => booking.price - fee;

  /// Kabul edilince istek sahibinin bakiyesinden kredi ayrılır mı?
  bool get _paysOnAccept =>
      _status == BookingStatus.requested &&
      isListingOwner &&
      booking.listingType == ListingType.request;

  /// Durum adının altındaki açıklamalar; her biri ayrı satırdır.
  List<String> descriptions({required int autoCompleteHours}) => [
    ...switch (_status) {
      BookingStatus.requested when _paysOnAccept => [
        '${booking.applicant.fullName} yardım etmek istiyor. Kabul edersen '
            'bakiyenden ${creditText(booking.price)} ayrılır ve diğer '
            'başvurular reddedilir.',
      ],
      BookingStatus.requested when isListingOwner => [
        '${booking.applicant.fullName} senden yardım istiyor. '
            '${creditText(booking.price)}si emanette bekliyor.',
      ],
      BookingStatus.delivered when isBuyer => [
        '${booking.seller.fullName} işi tamamladığını bildirdi. '
            '${dateTimeText(_deadline(autoCompleteHours))} tarihine kadar '
            'yanıt vermezsen iş kendiliğinden tamamlanır.',
      ],
      _ => const <String>[],
    },
    if (!isBuyer && isOpen && _status != BookingStatus.disputed)
      'Tamamlanınca ${creditText(net)} alırsın '
          '(${creditText(booking.price)}, %${booking.feePercent} kesinti).',
  ];

  /// Yanıt verilmezse işin kendiliğinden tamamlanacağı an.
  DateTime _deadline(int autoCompleteHours) =>
      booking.deliveredAt!.add(Duration(hours: autoCompleteHours));

  /// İlan satırının ikincil metni. [balance] hiç okunamadıysa boştur.
  String listingText(int? balance) {
    final type = booking.listingType.label;
    if (booking.escrow case Escrow(status: EscrowStatus.held, :final amount)) {
      return '$type · ${creditText(amount)} emanette';
    }
    if (_paysOnAccept && balance != null && balance >= booking.price) {
      return 'Kabulden sonra bakiyen ${creditText(balance - booking.price)}';
    }
    return type;
  }

  /// [Kabul et] düğmesinin pasif olma nedeni; engel yoksa `null`.
  /// [activeCount], ilanın dolu yer sayısıdır.
  String? acceptBlocker({required int? balance, required int activeCount}) {
    if (!actions.contains(BookingAction.accept)) return null;
    if (_paysOnAccept) {
      return balance == null || balance >= booking.price
          ? null
          : 'Bakiyen yetmiyor. ${creditText(balance)}n var, '
                '${creditText(booking.price)} gerekiyor.';
    }
    return activeCount < booking.listingCapacity
        ? null
        : 'Kontenjanın dolu. Önce süren işlerden biri bitmeli.';
  }

  /// Süren işte dört adım, biten işte yalnız gerçekleşenler.
  List<BookingStep> get steps {
    final steps = <BookingStep>[
      (label: 'Başvuru', date: booking.createdAt),
      (label: 'Kabul', date: booking.acceptedAt),
      (label: 'İş tamamlandı', date: booking.deliveredAt),
    ];
    if (isOpen) return [...steps, (label: 'Sonuç', date: null)];
    return [
      for (final step in steps)
        if (step.date != null) step,
      (label: statusText, date: booking.statusChangedAt),
    ];
  }

  /// İşlemin onay sorusu; kendi penceresi olan işlemlerde `null`.
  BookingConfirmation? confirmation(BookingAction action) => switch (action) {
    BookingAction.accept => (
      question: 'Başvuru kabul edilsin mi?',
      detail: _paysOnAccept
          ? 'Bakiyenden ${creditText(booking.price)} ayrılır ve diğer '
                'başvurular reddedilir.'
          : '${creditText(booking.price)} iş bitene kadar emanette kalır.',
      confirmLabel: action.label,
      success: 'Başvuru kabul edildi.',
    ),
    BookingAction.reject => (
      question: 'Başvuru reddedilsin mi?',
      detail: null,
      confirmLabel: action.label,
      success: 'Başvuru reddedildi.',
    ),
    BookingAction.withdraw => (
      question: 'Başvurudan vazgeçilsin mi?',
      detail: null,
      confirmLabel: 'Vazgeç',
      success: 'Başvurundan vazgeçtin.',
    ),
    BookingAction.cancel => (
      question: 'İş iptal edilsin mi?',
      detail: 'Kredi karşı tarafa geri döner.',
      confirmLabel: action.label,
      success: 'İş iptal edildi.',
    ),
    BookingAction.markDelivered => (
      question: 'İşi tamamladığını bildiriyor musun?',
      detail:
          'Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca '
          'hesabına geçer.',
      confirmLabel: action.label,
      success: 'Karşı tarafın onayı bekleniyor.',
    ),
    BookingAction.confirmReceived => (
      question: 'Yardımı aldığını onaylıyor musun?',
      detail:
          'Yardım edene ${creditText(net)} geçer, ${creditText(fee)} kesilir. '
          'İşlem geri alınamaz.',
      confirmLabel: action.label,
      success: 'Kredi aktarıldı.',
    ),
    BookingAction.dispute || BookingAction.review => null,
  };
}
