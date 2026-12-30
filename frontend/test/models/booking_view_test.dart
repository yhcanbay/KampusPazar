import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/booking.dart';
import 'package:kampusmentor/models/booking_view.dart';
import 'package:kampusmentor/models/listing.dart';

import '../support/fake_booking_service.dart';

const offer = ListingType.offer;
const request = ListingType.request;

void main() {
  /// İki ilanda da sahip Selin, başvuran Elif'tir. Teklifte yardım eden Selin,
  /// istekte Elif'tir.
  BookingView view(
    ListingType type,
    BookingStatus status,
    String userId, {
    int price = 30,
    int feePercent = 10,
    int capacity = 1,
    bool reviewed = false,
    DateTime? acceptedAt,
    DateTime? deliveredAt,
  }) => BookingView(
    booking(
      type: type,
      status: status,
      price: price,
      feePercent: feePercent,
      capacity: capacity,
      acceptedAt: acceptedAt,
      deliveredAt: deliveredAt ?? DateTime(2026, 12, 20, 16, 20),
      myReview: reviewed ? myReview : null,
    ),
    userId,
  );

  const seller = {offer: 'selin', request: 'elif'};
  const buyer = {offer: 'elif', request: 'selin'};

  group('kabul 1: durum ve rol tablosu', () {
    void check(
      BookingView view,
      String statusText,
      bool isMyTurn,
      List<String> actions,
    ) {
      expect(view.statusText, statusText);
      expect(view.isMyTurn, isMyTurn);
      expect(view.actions.map((action) => action.label), actions);
    }

    for (final type in ListingType.values) {
      test('${type.label}: süren işin durumları', () {
        check(
          view(type, BookingStatus.requested, 'selin'),
          'Yeni başvuru', //
          true,
          ['Reddet', 'Kabul et'],
        );
        check(
          view(type, BookingStatus.requested, 'elif'),
          'Yanıt bekleniyor',
          false,
          ['Başvurudan vazgeç'],
        );
        check(
          view(type, BookingStatus.accepted, seller[type]!),
          'Sürüyor',
          true,
          ['İşi iptal et', 'Tamamlandı'],
        );
        // [FR-041 AC2] Yardım alan iptal edemez.
        check(
          view(type, BookingStatus.accepted, buyer[type]!),
          'Sürüyor',
          false,
          ['İtiraz et'],
        );
        check(
          view(type, BookingStatus.delivered, buyer[type]!),
          'Onayını bekliyor',
          true,
          ['İtiraz et', 'Yardımı aldım'],
        );
        check(
          view(type, BookingStatus.delivered, seller[type]!),
          'Onay bekleniyor',
          false,
          [],
        );
        for (final userId in ['selin', 'elif']) {
          check(
            view(type, BookingStatus.disputed, userId),
            'İtiraz inceleniyor',
            false,
            [],
          );
        }
      });

      test('${type.label}: biten işin durumları', () {
        for (final userId in ['selin', 'elif']) {
          check(
            view(type, BookingStatus.completed, userId),
            'Tamamlandı',
            false,
            ['Değerlendir'],
          );
          for (final (status, text) in [
            (BookingStatus.rejected, 'Reddedildi'),
            (BookingStatus.cancelled, 'İptal edildi'),
            (BookingStatus.refunded, 'İade edildi'),
          ]) {
            check(view(type, status, userId), text, false, []);
          }
        }
      });
    }

    test('değerlendirilmiş işte düğme yoktur', () {
      final reviewed = view(
        offer,
        BookingStatus.completed,
        'elif',
        reviewed: true,
      );
      check(reviewed, 'Tamamlandı', false, []);
      expect(reviewed.canReview, isFalse);
    });

    test('yalnız ilk dört durum sürendir', () {
      for (final status in BookingStatus.values) {
        expect(
          view(offer, status, 'elif').isOpen,
          status.index < 4,
          reason: status.name,
        );
      }
      expect([
        ...BookingStatus.open,
        ...BookingStatus.closed,
      ], BookingStatus.values);
    });

    test('rol ve karşı taraf', () {
      for (final (type, userId, role, other) in [
        (offer, 'elif', 'Yardım alıyorsun', 'Selin Koç'),
        (offer, 'selin', 'Yardım ediyorsun', 'Elif Aydın'),
        (request, 'elif', 'Yardım ediyorsun', 'Selin Koç'),
        (request, 'selin', 'Yardım alıyorsun', 'Elif Aydın'),
      ]) {
        final current = view(type, BookingStatus.accepted, userId);
        expect(current.roleText, role);
        expect(current.other.fullName, other);
      }
    });
  });

  group('açıklama', () {
    const earning = 'Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti).';
    List<String> texts(ListingType type, BookingStatus status, String userId) =>
        view(type, status, userId).descriptions(autoCompleteHours: 48);

    test('yeni başvuru', () {
      expect(texts(request, BookingStatus.requested, 'selin'), [
        'Elif Aydın yardım etmek istiyor. Kabul edersen bakiyenden 30 kredi '
            'ayrılır ve diğer başvurular reddedilir.',
      ]);
      expect(texts(offer, BookingStatus.requested, 'selin'), [
        'Elif Aydın senden yardım istiyor. 30 kredisi emanette bekliyor.',
        earning,
      ]);
    });

    test('yanıt bekleyen başvuruda kazancı yalnız yardım eden görür', () {
      expect(texts(request, BookingStatus.requested, 'elif'), [earning]);
      expect(texts(offer, BookingStatus.requested, 'elif'), isEmpty);
    });

    test(
      'teslim edilen işte alıcı son tarihi, yardım eden kazancını görür',
      () {
        for (final type in ListingType.values) {
          final name = type == offer ? 'Selin Koç' : 'Elif Aydın';
          expect(texts(type, BookingStatus.delivered, buyer[type]!), [
            '$name işi tamamladığını bildirdi. 22 Ara 16.20 tarihine kadar '
                'yanıt vermezsen iş kendiliğinden tamamlanır.',
          ]);
          expect(texts(type, BookingStatus.delivered, seller[type]!), [
            earning,
          ]);
        }
      },
    );

    test('son tarih ayardaki süreyle bulunur', () {
      expect(
        view(
          offer,
          BookingStatus.delivered,
          'elif',
        ).descriptions(autoCompleteHours: 24).single,
        contains(' 21 Ara 16.20 '),
      );
    });

    test('süren işte kazanç; itirazda ve biten işte açıklama yoktur', () {
      for (final type in ListingType.values) {
        expect(texts(type, BookingStatus.accepted, seller[type]!), [earning]);
        expect(texts(type, BookingStatus.accepted, buyer[type]!), isEmpty);
        for (final status in [
          BookingStatus.disputed,
          ...BookingStatus.closed,
        ]) {
          expect(texts(type, status, 'selin'), isEmpty, reason: status.name);
          expect(texts(type, status, 'elif'), isEmpty, reason: status.name);
        }
      }
    });
  });

  test('[FR-042] kesinti aşağı yuvarlanır', () {
    for (final (price, percent, fee, net) in [
      (30, 10, 3, 27),
      (19, 10, 1, 18),
      (9, 10, 0, 9),
      (30, 0, 0, 30),
      (2147483647, 50, 1073741823, 1073741824),
    ]) {
      final current = view(
        offer,
        BookingStatus.delivered,
        'elif',
        price: price,
        feePercent: percent,
      );
      expect((current.fee, current.net), (fee, net));
    }
  });

  group('ilan satırı', () {
    String text(
      ListingType type,
      BookingStatus status,
      String userId,
      int? balance,
    ) => view(type, status, userId).listingText(balance);

    test('emanetteki kredi', () {
      expect(
        text(offer, BookingStatus.requested, 'elif', 5),
        'Teklif · 30 kredi emanette',
      );
      expect(
        text(request, BookingStatus.disputed, 'selin', 5),
        'İstek · 30 kredi emanette',
      );
      expect(text(offer, BookingStatus.completed, 'elif', 5), 'Teklif');
      expect(text(request, BookingStatus.cancelled, 'elif', 5), 'İstek');
      expect(text(request, BookingStatus.rejected, 'selin', 50), 'İstek');
    });

    test('kabulden sonraki bakiyeyi yalnız istek sahibi görür', () {
      const requested = BookingStatus.requested;
      expect(
        text(request, requested, 'selin', 240),
        'Kabulden sonra bakiyen 210 kredi',
      );
      expect(
        text(request, requested, 'selin', 30),
        'Kabulden sonra bakiyen 0 kredi',
      );
      expect(text(request, requested, 'selin', 29), 'İstek');
      expect(text(request, requested, 'selin', null), 'İstek');
      expect(text(request, requested, 'elif', 240), 'İstek');
    });
  });

  group('[Kabul et] engeli', () {
    String? blocker(
      BookingView view, {
      int? balance = 240,
      int activeCount = 0,
    }) => view.acceptBlocker(balance: balance, activeCount: activeCount);

    test('istekte bakiye', () {
      final current = view(request, BookingStatus.requested, 'selin');
      expect(
        blocker(current, balance: 29),
        'Bakiyen yetmiyor. 29 kredin var, 30 kredi gerekiyor.',
      );
      expect(blocker(current, balance: 30), isNull);
      expect(blocker(current, balance: null), isNull);
    });

    test('teklifte kontenjan', () {
      final current = view(
        offer,
        BookingStatus.requested,
        'selin',
        capacity: 2,
      );
      const full = 'Kontenjanın dolu. Önce süren işlerden biri bitmeli.';
      expect(blocker(current, activeCount: 2, balance: 0), full);
      expect(blocker(current, activeCount: 3), full);
      expect(blocker(current, activeCount: 1, balance: 0), isNull);
    });

    test('kabul düğmesi olmayana engel yazılmaz', () {
      expect(
        blocker(
          view(offer, BookingStatus.requested, 'elif'),
          balance: 0,
          activeCount: 9,
        ),
        isNull,
      );
      expect(
        blocker(view(request, BookingStatus.accepted, 'selin'), balance: 0),
        isNull,
      );
    });
  });

  group('adımlar', () {
    final createdAt = DateTime(2026, 12, 18, 10, 12);
    final acceptedAt = DateTime(2026, 12, 19, 12, 40);
    final deliveredAt = DateTime(2026, 12, 20, 9);
    final statusChangedAt = DateTime(2026, 12, 20, 16, 20);

    List<BookingStep> steps(
      BookingStatus status, {
      DateTime? acceptedAt,
      DateTime? deliveredAt,
    }) => BookingView(
      booking(status: status, acceptedAt: acceptedAt, deliveredAt: deliveredAt),
      'elif',
    ).steps;

    test('süren işte dört adım vardır', () {
      expect(steps(BookingStatus.requested), [
        (label: 'Başvuru', date: createdAt),
        (label: 'Kabul', date: null),
        (label: 'İş tamamlandı', date: null),
        (label: 'Sonuç', date: null),
      ]);
      expect(steps(BookingStatus.disputed, acceptedAt: acceptedAt), [
        (label: 'Başvuru', date: createdAt),
        (label: 'Kabul', date: acceptedAt),
        (label: 'İş tamamlandı', date: null),
        (label: 'Sonuç', date: null),
      ]);
    });

    test('biten işte gerçekleşmeyen adım yoktur, sonuncusu durumdur', () {
      expect(
        steps(
          BookingStatus.completed,
          acceptedAt: acceptedAt,
          deliveredAt: deliveredAt,
        ),
        [
          (label: 'Başvuru', date: createdAt),
          (label: 'Kabul', date: acceptedAt),
          (label: 'İş tamamlandı', date: deliveredAt),
          (label: 'Tamamlandı', date: statusChangedAt),
        ],
      );
      expect(steps(BookingStatus.rejected), [
        (label: 'Başvuru', date: createdAt),
        (label: 'Reddedildi', date: statusChangedAt),
      ]);
      expect(steps(BookingStatus.cancelled, acceptedAt: acceptedAt), [
        (label: 'Başvuru', date: createdAt),
        (label: 'Kabul', date: acceptedAt),
        (label: 'İptal edildi', date: statusChangedAt),
      ]);
      expect(steps(BookingStatus.refunded).last.label, 'İade edildi');
    });
  });

  test('onay soruları ve mesajlar', () {
    final offerView = view(offer, BookingStatus.requested, 'selin');
    final requestView = view(request, BookingStatus.requested, 'selin');
    for (final (current, action, confirmation) in [
      (
        requestView,
        BookingAction.accept,
        (
          question: 'Başvuru kabul edilsin mi?',
          detail: 'Bakiyenden 30 kredi ayrılır ve diğer başvurular reddedilir.',
          confirmLabel: 'Kabul et',
          success: 'Başvuru kabul edildi.',
        ),
      ),
      (
        offerView,
        BookingAction.accept,
        (
          question: 'Başvuru kabul edilsin mi?',
          detail: '30 kredi iş bitene kadar emanette kalır.',
          confirmLabel: 'Kabul et',
          success: 'Başvuru kabul edildi.',
        ),
      ),
      (
        offerView,
        BookingAction.reject,
        (
          question: 'Başvuru reddedilsin mi?',
          detail: null,
          confirmLabel: 'Reddet',
          success: 'Başvuru reddedildi.',
        ),
      ),
      (
        offerView,
        BookingAction.withdraw,
        (
          question: 'Başvurudan vazgeçilsin mi?',
          detail: null,
          confirmLabel: 'Vazgeç',
          success: 'Başvurundan vazgeçtin.',
        ),
      ),
      (
        offerView,
        BookingAction.cancel,
        (
          question: 'İş iptal edilsin mi?',
          detail: 'Kredi karşı tarafa geri döner.',
          confirmLabel: 'İşi iptal et',
          success: 'İş iptal edildi.',
        ),
      ),
      (
        offerView,
        BookingAction.markDelivered,
        (
          question: 'İşi tamamladığını bildiriyor musun?',
          detail:
              'Bundan sonra işi iptal edemezsin; kredi, karşı taraf '
              'onaylayınca hesabına geçer.',
          confirmLabel: 'Tamamlandı',
          success: 'Karşı tarafın onayı bekleniyor.',
        ),
      ),
      (
        offerView,
        BookingAction.confirmReceived,
        (
          question: 'Yardımı aldığını onaylıyor musun?',
          detail:
              'Yardım edene 27 kredi geçer, 3 kredi kesilir. İşlem geri '
              'alınamaz.',
          confirmLabel: 'Yardımı aldım',
          success: 'Kredi aktarıldı.',
        ),
      ),
      (offerView, BookingAction.dispute, null),
      (offerView, BookingAction.review, null),
    ]) {
      expect(current.confirmation(action), confirmation, reason: action.label);
    }
    expect(
      view(
        offer,
        BookingStatus.delivered,
        'elif',
        feePercent: 0,
      ).confirmation(BookingAction.confirmReceived)!.detail,
      'Yardım edene 30 kredi geçer, 0 kredi kesilir. İşlem geri alınamaz.',
    );
  });
}
