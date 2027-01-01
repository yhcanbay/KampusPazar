import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/models/pending_adjustment.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/pending_adjustment_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.kampusmentor.app/pending_adjustment');
  const store = PendingAdjustmentStore();
  const adjustment = PendingAdjustment(
    userId: 'can',
    requestId: 'anahtar',
    amount: -25,
    note: 'Yanlış ödül',
  );

  final calls = <MethodCall>[];

  void answer(Object? Function() answer) => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return answer();
      });

  setUp(calls.clear);

  test('adminin kayıtları okunur', () async {
    answer(
      () => [
        {
          'userId': 'can',
          'requestId': 'anahtar',
          'amount': -25,
          'note': 'Yanlış ödül',
        },
      ],
    );

    final row = (await store.load('elif')).single;

    expect(calls.single.method, 'load');
    expect(calls.single.arguments, {'adminId': 'elif'});
    expect(
      (row.userId, row.requestId, row.amount, row.note),
      ('can', 'anahtar', -25, 'Yanlış ödül'),
    );
  });

  test('kayıt bütün alanlarıyla yazılır ve kimliğiyle silinir', () async {
    answer(() => null);

    await store.save('elif', adjustment);
    await store.remove('elif', 'can');

    expect(calls.map((call) => call.method), ['save', 'remove']);
    expect(calls.first.arguments, {
      'adminId': 'elif',
      'userId': 'can',
      'requestId': 'anahtar',
      'amount': -25,
      'note': 'Yanlış ödül',
    });
    expect(calls.last.arguments, {'adminId': 'elif', 'userId': 'can'});
  });

  test('dosya hatası uygulama hatasına çevrilir', () async {
    answer(() => throw PlatformException(code: 'storage_failed'));
    final throwsUnexpected = throwsA(
      isA<AppException>().having(
        (error) => error.code,
        'code',
        AppErrorCode.unexpected,
      ),
    );

    await expectLater(store.load('elif'), throwsUnexpected);
    await expectLater(store.save('elif', adjustment), throwsUnexpected);
    await expectLater(store.remove('elif', 'can'), throwsUnexpected);
  });
}
