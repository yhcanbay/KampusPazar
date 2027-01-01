import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/favorite_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_auth_service.dart';
import '../support/signed_in_client.dart';

const userId = '11111111-1111-4111-8111-111111111111';

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late FavoriteService favorites;

  /// Sunucuya gelen istekler.
  final requests = <String>[];

  /// Son okumanın adresindeki parametreler.
  late Map<String, String> query;

  /// Yazma isteğinin yanıtı; [answer] bitene kadar gönderilmez.
  late Completer<void> answer;
  late (int, String) written;

  setUp(() async {
    // flutter_test ağ isteklerini engeller; buradaki sunucu bilgisayardadır.
    HttpOverrides.global = null;
    requests.clear();
    answer = Completer();
    written = (201, '');
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await request.drain<void>();
      final isRead =
          request.method == 'GET' || request.uri.path.contains('/rpc/');
      requests.add(isRead ? 'okuma' : request.method);
      if (isRead) query = request.uri.queryParameters;
      final response = request.response;
      response.headers.contentType = ContentType.json;
      if (isRead) {
        response.write('[]');
      } else {
        await answer.future;
        response.statusCode = written.$1;
        response.write(written.$2);
      }
      await response.close();
    });
    client = await signedInClient(server.port, userId);
    favorites = FavoriteService(client, FakeAuthService(hasSession: true));
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  /// Yazma isteği sunucuya ulaşana, sonra da okuma ulaşabilecek kadar bekler.
  Future<void> waitForWrite() async {
    while (requests.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  // Fonksiyon sonucuna bağlanan tabloya süzgeç konursa sunucu 400 döner.
  test(
    'liste kullanıcının favorilerine bağlanır, ek süzgeç göndermez',
    () async {
      await favorites.fetch(20);
      expect(query['select'], endsWith('favorites!inner(user_id)'));
      expect(query['order'], 'created_at.desc.nullslast,id.desc.nullslast');
      expect(query['offset'], '20');
      expect(query['limit'], '20');
      expect(query.keys.toSet(), {'select', 'order', 'offset', 'limit'});
    },
  );

  for (final (name, read) in [
    ('liste', () => favorites.fetch(0)),
    ('"favorisi var mı"', () => favorites.hasAny()),
    ('kalbin durumu', () => favorites.isFavorite('a')),
  ]) {
    test('$name, süren değişikliğin sonucunu bekler', () async {
      final change = favorites.remove('a');
      final reading = read();
      await waitForWrite();
      expect(requests, ['DELETE']);

      answer.complete();
      await change;
      await reading;
      expect(requests, ['DELETE', 'okuma']);
    });
  }

  test('başarısız değişiklik hatasını verir, sonraki okumayı bozmaz', () async {
    written = (500, jsonEncode({'message': 'ham metin', 'code': 'XX000'}));
    final change = favorites.add('a');
    final reading = favorites.fetch(0);
    answer.complete();
    await expectLater(
      change,
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          AppErrorCode.unexpected,
        ),
      ),
    );
    expect(await reading, isEmpty);
  });

  test('[FR-071 AC2] zaten favorideki ilanı eklemek başarılıdır', () async {
    written = (409, jsonEncode({'message': 'ham metin', 'code': '23505'}));
    answer.complete();
    await favorites.add('a');
    expect(requests, ['POST']);
  });
}
