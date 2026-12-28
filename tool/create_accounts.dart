import 'dart:convert';
import 'dart:io';

/// Admin, moderatör ve iki test hesabını ekler; yeniden çalıştırılabilir.
///
/// Depo kökünden: `dart tool/create_accounts.dart`. Değerleri `tool/.env`
/// dosyasından okur; örneği `tool/.env.example`'dır.
Future<void> main() async {
  final api = Api();
  try {
    final settings = readSettings();
    api.connect(settings['SUPABASE_URL']!, settings['SUPABASE_SECRET_KEY']!);
    final directory = await Directory.load(api);
    for (final account in accounts) {
      final added = await createAccount(
        api,
        directory,
        account,
        settings[account.passwordKey]!,
      );
      print('${account.email}: ${added ? 'eklendi' : 'zaten var'}');
    }
  } on SetupException catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  } on IOException {
    stderr.writeln('Supabase\'e bağlanılamadı. SUPABASE_URL değerine bak.');
    exitCode = 1;
  } finally {
    api.close();
  }
}

const emailDomain = 'ogr.ornekuni.edu.tr';

/// Eklenecek hesap.
typedef Account = ({
  String email,
  String fullName,
  String department,
  int classYear,
  List<String> roles,
  String passwordKey,
});

const List<Account> accounts = [
  (
    email: 'admin@$emailDomain',
    fullName: 'Deniz Arslan',
    department: 'Bilgisayar Mühendisliği',
    classYear: 4,
    roles: ['student', 'admin'],
    passwordKey: 'ADMIN_PASSWORD',
  ),
  (
    email: 'moderator@$emailDomain',
    fullName: 'Can Demir',
    department: 'Fizik',
    classYear: 2,
    roles: ['student', 'moderator'],
    passwordKey: 'MODERATOR_PASSWORD',
  ),
  (
    email: 'selin@$emailDomain',
    fullName: 'Selin Koç',
    department: 'Matematik',
    classYear: 4,
    roles: ['student'],
    passwordKey: 'SELIN_PASSWORD',
  ),
  (
    email: 'kerem@$emailDomain',
    fullName: 'Kerem Tunç',
    department: 'Matematik',
    classYear: 2,
    roles: ['student'],
    passwordKey: 'KEREM_PASSWORD',
  ),
];

/// Kullanıcıya gösterilen, betiği durduran hata.
class SetupException implements Exception {
  const SetupException(this.message);

  final String message;
}

/// `tool/.env` dosyasını okur; eksik ya da boş değer varsa adını yazıp durur.
Map<String, String> readSettings() {
  final file = File.fromUri(Platform.script.resolve('.env'));
  if (!file.existsSync()) {
    throw const SetupException(
      'tool/.env dosyası yok. tool/.env.example dosyasını bu adla kopyala.',
    );
  }
  final settings = <String, String>{};
  for (final line in file.readAsLinesSync()) {
    final separator = line.indexOf('=');
    if (line.trimLeft().startsWith('#') || separator < 0) continue;
    settings[line.substring(0, separator).trim()] = line
        .substring(separator + 1)
        .trim();
  }
  final missing = [
    'SUPABASE_URL',
    'SUPABASE_SECRET_KEY',
    for (final account in accounts) account.passwordKey,
  ].where((key) => settings[key]?.isEmpty ?? true);
  if (missing.isNotEmpty) {
    throw SetupException('tool/.env içinde eksik: ${missing.join(', ')}');
  }
  return settings;
}

/// Hesabı ve rollerini ekler. Hesap zaten varsa `false` döner; eksik rolü yine
/// tamamlanır.
Future<bool> createAccount(
  Api api,
  Directory directory,
  Account account,
  String password,
) async {
  var userId = directory.userIds[account.email];
  final added = userId == null;
  if (userId == null) {
    // Profili, student rolünü ve cüzdanı veritabanındaki trigger oluşturur.
    final user = await api.send('POST', '/auth/v1/admin/users', {
      'email': account.email,
      'password': password,
      'email_confirm': true,
      'user_metadata': {
        'full_name': account.fullName,
        'university_id': directory.universityId,
        'department_id': directory.departmentId(account.department),
        'class_year': account.classYear,
      },
    });
    userId = (user as Map<String, dynamic>)['id'] as String;
  }
  await api.send(
    'POST',
    '/rest/v1/user_roles',
    [
      for (final role in account.roles)
        {'user_id': userId, 'role_id': directory.roleId(role)},
    ],
    // Var olan rol yeniden eklenmez.
    'resolution=ignore-duplicates',
  );
  return added;
}

/// Hesapları eklerken gereken kimlikler.
class Directory {
  Directory._(
    this.universityId,
    this._departmentIds,
    this._roleIds,
    this.userIds,
  );

  final String universityId;
  final Map<String, String> _departmentIds;
  final Map<String, String> _roleIds;

  /// Var olan hesaplar: e-posta → kimlik.
  final Map<String, String> userIds;

  String departmentId(String name) =>
      _departmentIds[name] ?? (throw SetupException('Bölüm yok: $name'));

  String roleId(String code) =>
      _roleIds[code] ?? (throw SetupException('Rol yok: $code'));

  static Future<Directory> load(Api api) async {
    final universities = await api.rows(
      '/rest/v1/universities?select=id&email_domain=eq.$emailDomain',
    );
    if (universities.isEmpty) {
      throw const SetupException(
        'Örnek Üniversitesi yok. Önce migration\'ları gönder.',
      );
    }
    final universityId = universities.single['id'] as String;
    final departments = await api.rows(
      '/rest/v1/departments?select=id,name&university_id=eq.$universityId',
    );
    final roles = await api.rows('/rest/v1/roles?select=id,code');
    return Directory._(
      universityId,
      {
        for (final row in departments)
          row['name'] as String: row['id'] as String,
      },
      {for (final row in roles) row['code'] as String: row['id'] as String},
      await _loadUsers(api),
    );
  }

  static Future<Map<String, String>> _loadUsers(Api api) async {
    const pageSize = 1000;
    final ids = <String, String>{};
    for (var page = 1; ; page++) {
      final response = await api.send(
        'GET',
        '/auth/v1/admin/users?page=$page&per_page=$pageSize',
      );
      final users = (response as Map<String, dynamic>)['users'] as List;
      for (final user in users.cast<Map<String, dynamic>>()) {
        ids[user['email'] as String] = user['id'] as String;
      }
      if (users.length < pageSize) return ids;
    }
  }
}

/// Supabase'in HTTP arayüzü.
class Api {
  static const _timeout = Duration(seconds: 10);

  final _client = HttpClient()..connectionTimeout = _timeout;
  late final String _url;
  late final String _secretKey;

  void connect(String url, String secretKey) {
    _url = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    _secretKey = secretKey;
  }

  void close() => _client.close(force: true);

  Future<List<Map<String, dynamic>>> rows(String path) async =>
      (await send('GET', path) as List).cast<Map<String, dynamic>>();

  Future<Object?> send(
    String method,
    String path, [
    Object? body,
    String? prefer,
  ]) async {
    final request = await _client.openUrl(method, Uri.parse('$_url$path'));
    // Gizli anahtar yalnız bu başlıkla gider.
    request.headers.set('apikey', _secretKey);
    if (prefer != null) request.headers.set('Prefer', prefer);
    if (body != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(body));
    }
    final response = await request.close().timeout(
      _timeout,
      onTimeout: () => throw const SetupException('Supabase yanıt vermedi.'),
    );
    final text = await utf8.decodeStream(response);
    if (response.statusCode >= 300) {
      throw SetupException(
        'Supabase isteği reddetti: $method ${path.split('?').first} '
        '(${response.statusCode}${_errorCode(text)})',
      );
    }
    return text.isEmpty ? null : jsonDecode(text);
  }

  /// Yalnız hatanın kodu yazılır; yanıtın kalanı kişisel bilgi taşıyabilir.
  static String _errorCode(String text) {
    try {
      final error = jsonDecode(text) as Map<String, dynamic>;
      final code = error['error_code'] ?? error['code'];
      return code == null ? '' : ', $code';
    } on Object {
      return '';
    }
  }
}
