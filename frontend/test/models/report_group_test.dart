import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/message.dart';
import 'package:kampusmentor/models/report_group.dart';

void main() {
  test('açık şikâyet satırı okunur; nedenlerin sırası korunur', () {
    final group = ReportGroup.fromJson({
      'report_id': 'r1',
      'target_type': 'review',
      'target_id': 'v1',
      'title': 'Elif Aydın',
      'reasons': ['other', 'academic_dishonesty'],
      'report_count': 3,
      'first_reported_at': '2026-12-20T09:10:00+00:00',
    });
    expect(group.targetType, ReportTarget.review);
    expect(group.targetId, 'v1');
    expect(group.title, 'Elif Aydın');
    expect(group.reasons, [
      ReportReason.other,
      ReportReason.academicDishonesty,
    ]);
    expect(group.count, 3);
    expect(group.firstReportedAt, DateTime.utc(2026, 12, 20, 9, 10));
  });

  test('nedenlerin ve kararların veritabanındaki adları', () {
    expect(
      [for (final reason in ReportReason.values) reason.code],
      ['spam', 'abuse', 'fraud', 'academic_dishonesty', 'other'],
    );
    expect(
      [for (final decision in ReportDecision.values) decision.code],
      ['remove_content', 'remove_and_suspend', 'suspend', 'dismiss', 'close'],
    );
  });

  test('hesabın durumu ve rolleri okunur', () {
    ReportedAccount account(String status) => ReportedAccount.fromJson({
      'status': status,
      'user_roles': [
        {
          'role': {'code': 'student'},
        },
        {
          'role': {'code': 'moderator'},
        },
      ],
    });
    expect(account('active').isSuspended, isFalse);
    expect(account('suspended').isSuspended, isTrue);
    expect(account('active').roles, {'student', 'moderator'});
  });

  test('şikâyet edilen mesaj: silinmiş mesaj kalkmış sayılmaz', () {
    ReportedMessage message({String? deletedAt, String? removedAt}) =>
        ReportedMessage.fromJson({
          'sender_id': 'onur',
          'sender_name': 'Onur Tekin',
          'body': 'Paranı peşin gönder.',
          'created_at': '2026-12-20T09:10:00+00:00',
          'deleted_at': deletedAt,
          'removed_at': removedAt,
        });
    const at = '2026-12-20T10:00:00+00:00';
    expect(message(deletedAt: at).isRemoved, isFalse);
    expect(message(deletedAt: at).body, 'Paranı peşin gönder.');
    expect(message(removedAt: at).isRemoved, isTrue);
  });

  test('itiraz incelemesinde silinen mesajın metni ve yazanı da okunur', () {
    final message = Message.fromDispute({
      'id': 'm1',
      'sender_id': 'selin',
      'sender_name': 'Selin Koç',
      'kind': 'text',
      'body': 'Gelemem.',
      'listing_title': null,
      'created_at': '2026-12-20T09:10:00+00:00',
      'deleted_at': '2026-12-20T09:20:00+00:00',
      'removed_at': null,
    });
    expect((message.senderId, message.senderName), ('selin', 'Selin Koç'));
    expect(message.body, 'Gelemem.');
    expect(message.deletedAt, isNotNull);
    expect(message.removedAt, isNull);
  });
}
