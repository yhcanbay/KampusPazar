import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kampusmentor/services/app_exception.dart';
import 'package:kampusmentor/services/photo_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_auth_service.dart';
import '../support/fake_photo_service.dart';

const userId = '11111111-1111-4111-8111-111111111111';
const path = '$userId/0b7f2c1e-3d4a-4f5b-8c6d-9e0f1a2b3c4d.png';

Matcher throwsCode(AppErrorCode code) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code));

/// Sunucuya gelen bir istek.
typedef Received = ({String request, List<int> body});

void main() {
  late HttpServer server;
  late SupabaseClient client;
  late FakeAuthService auth;
  late PhotoService photos;
  final received = <Received>[];

  /// Sıradaki yanıtlar; bitince sunucu fotoğrafı verir.
  final answers = <(int, String)>[];

  /// Storage, hataları HTTP 400 ile döner; asıl kod yanıtın içindedir.
  void answerError(String code) => answers.add((
    400,
    jsonEncode({'statusCode': code, 'error': 'x', 'message': 'ham metin'}),
  ));

  List<String> requests() => [for (final item in received) item.request];

  setUp(() async {
    // flutter_test ağ isteklerini engeller; buradaki sunucu bilgisayardadır.
    HttpOverrides.global = null;
    received.clear();
    answers.clear();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      received.add((
        request: '${request.method} ${request.uri.path}',
        body: [for (final chunk in await request.toList()) ...chunk],
      ));
      final response = request.response;
      if (answers.isNotEmpty) {
        final (status, body) = answers.removeAt(0);
        response.statusCode = status;
        response.write(body);
      } else if (request.method == 'GET') {
        response.add(pngBytes);
      } else {
        response.write(request.method == 'POST' ? '{"Key":"x"}' : '[]');
      }
      await response.close();
    });

    client = SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'deneme',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
    );
    String part(Object value) =>
        base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token':
            '${part({'alg': 'HS256'})}.${part({'sub': userId, 'exp': 4102444800})}.x',
        'refresh_token': 'x',
        'token_type': 'bearer',
        'expires_in': 3600,
        'expires_at': 4102444800,
        'user': {
          'id': userId,
          'aud': 'authenticated',
          'app_metadata': <String, Object>{},
          'user_metadata': <String, Object>{},
          'created_at': '2026-12-20T00:00:00Z',
        },
      }),
    );
    auth = FakeAuthService(hasSession: true);
    photos = PhotoService(client, auth);
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  group('indirme', () {
    const download = 'GET /storage/v1/object/avatars/$path';

    test('aynı fotoğraf oturum boyunca bir kez indirilir', () async {
      final both = await Future.wait([photos.load(path), photos.load(path)]);
      expect(both, [pngBytes, pngBytes]);
      expect(await photos.load(path), pngBytes);
      expect(requests(), [download]);

      photos.clear();
      expect(await photos.load(path), pngBytes);
      expect(requests(), [download, download]);
    });

    for (final code in ['401', '403', '404']) {
      test('[SEC-101] $code yanıtında hesap bir kez denetlenir; fotoğraf '
          'saklanmaz', () async {
        answerError(code);
        expect(await photos.load(path), isNull);
        expect(auth.calls, ['checkSession']);

        expect(await photos.load(path), pngBytes);
        expect(auth.calls, ['checkSession']);
      });
    }

    test('[SEC-101] denetim askıyı bulursa oturum kapatılır', () async {
      var suspended = 0;
      auth
        ..onAccountSuspended = (() => suspended++)
        ..failures['checkSession'] = AppErrorCode.accountSuspended;
      answerError('404');

      expect(await photos.load(path), isNull);
      expect(suspended, 1);
    });

    test('sunucu hatasında hesap denetlenmez', () async {
      answers.add((502, '<html>Bad Gateway</html>'));
      expect(await photos.load(path), isNull);
      expect(auth.calls, isEmpty);
    });

    test('bağlantı yoksa baş harfler için null döner', () async {
      await server.close(force: true);
      expect(await photos.load(path), isNull);
      expect(auth.calls, isEmpty);
    });
  });

  group('yükleme', () {
    const upload = 'POST /storage/v1/object/avatars/$path';

    test('dosya türüyle gönderilir ve yeniden indirilmez', () async {
      await photos.upload(pickedPhoto(path));
      expect(requests(), [upload]);
      final body = latin1.decode(received.single.body);
      expect(body, contains('content-type: image/png'));
      expect(body, contains(latin1.decode(pngBytes)));

      expect(await photos.load(path), pngBytes);
      expect(requests(), [upload]);
    });

    test('[ARCH-010] önceki denemede yüklenen dosya başarı sayılır', () async {
      answerError('409');
      await photos.upload(pickedPhoto(path));
      expect(auth.calls, isEmpty);
    });

    test('[FR-007 AC4] büyük dosya ve yanlış tür invalidInput olur', () async {
      for (final code in ['413', '415']) {
        answerError(code);
        await expectLater(
          photos.upload(pickedPhoto(path)),
          throwsCode(AppErrorCode.invalidInput),
        );
      }
    });

    test('[SEC-101] yetki reddinde hesap denetlenir', () async {
      answerError('403');
      await expectLater(
        photos.upload(pickedPhoto(path)),
        throwsCode(AppErrorCode.unexpected),
      );
      expect(auth.calls, ['checkSession']);

      answerError('403');
      auth.failures['checkSession'] = AppErrorCode.accountSuspended;
      await expectLater(
        photos.upload(pickedPhoto(path)),
        throwsCode(AppErrorCode.accountSuspended),
      );
    });

    test('bağlantı yoksa network olur', () async {
      await server.close(force: true);
      await expectLater(
        photos.upload(pickedPhoto(path)),
        throwsCode(AppErrorCode.network),
      );
    });
  });

  test('silme hatası gösterilmez; silinen fotoğraf bellekte kalmaz', () async {
    await photos.load(path);
    answerError('500');
    await photos.remove([path, '$userId/b.jpg']);
    expect(requests().last, 'DELETE /storage/v1/object/avatars');
    expect(jsonDecode(utf8.decode(received.last.body)), {
      'prefixes': [path, '$userId/b.jpg'],
    });

    await photos.remove(const []);
    expect(received, hasLength(2));

    await photos.load(path);
    expect(received, hasLength(3));
  });

  group('seçici', () {
    void answerPicker(Object? Function() answer) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('com.kampusmentor.app/photo'),
              (call) async =>
                  call.method == 'pickImage' ? answer() : fail('$call'),
            );

    test('her fotoğraf, kullanıcının klasöründe yeni bir ad alır', () async {
      final paths = <String>{};
      for (final (type, extension) in [
        ('image/png', 'png'),
        ('image/jpeg', 'jpg'),
        ('image/jpeg', 'jpg'),
      ]) {
        answerPicker(() => {'bytes': pngBytes, 'mimeType': type});
        final photo = (await photos.pick())!;
        expect(photo.bytes, pngBytes);
        expect(photo.mimeType, type);
        // Veritabanındaki kısıtla aynı biçim; ayrıca UUID v4.
        expect(
          photo.path,
          matches(
            '^$userId/[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-'
            '[0-9a-f]{12}\\.$extension\$',
          ),
        );
        paths.add(photo.path);
      }
      expect(paths, hasLength(3));
    });

    test('vazgeçince null döner', () async {
      answerPicker(() => null);
      expect(await photos.pick(), isNull);
    });

    test('uygun olmayan ve okunamayan dosya ayrı kodlar verir', () async {
      answerPicker(() => throw PlatformException(code: 'invalid_file'));
      await expectLater(photos.pick(), throwsCode(AppErrorCode.invalidInput));
      answerPicker(() => throw PlatformException(code: 'read_failed'));
      await expectLater(photos.pick(), throwsCode(AppErrorCode.unexpected));
    });
  });
}
