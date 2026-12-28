import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/profile.dart';
import '../services/app_exception.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';

/// Uygulamanın oturum durumu.
enum SessionStatus {
  /// Kayıtlı oturum okunuyor.
  loading,
  signedOut,
  signedIn,

  /// Oturum var, ama bilgileri okunamadı.
  failed,
}

/// Ekranların paylaştığı durum. Uygulamadaki tek [ChangeNotifier]'dır.
class AppState extends ChangeNotifier {
  AppState(AppServices services) : _auth = services.auth {
    _auth.onAccountSuspended = _closeSuspended;
    _sessionLost = _auth.sessionLost.listen((_) => _reset(_lostNotice));
    _lifecycle = AppLifecycleListener(onResume: _checkSession);
  }

  static const _suspendedNotice = 'Hesabın askıya alındı. Giriş yapamazsın.';
  static const _lostNotice = 'Oturumun kapandı. Yeniden giriş yap.';

  final AuthService _auth;
  late final StreamSubscription<void> _sessionLost;
  late final AppLifecycleListener _lifecycle;

  SessionStatus _status = SessionStatus.loading;
  AppException? _sessionError;
  Profile? _profile;
  Set<String> _roles = const {};
  String? _loginNotice;
  int _selectedTab = 0;

  SessionStatus get status => _status;

  /// [SessionStatus.failed] durumunun nedeni.
  AppException? get sessionError => _sessionError;

  /// Oturumdaki kullanıcı.
  Profile? get profile => _profile;

  /// Oturumdaki kullanıcının rol kodları.
  Set<String> get roles => _roles;

  bool get isAdmin => _roles.contains('admin');

  /// Moderatör ya da admin.
  bool get isStaff => isAdmin || _roles.contains('moderator');

  /// Oturum kullanıcı istemeden kapandıysa giriş ekranında yazan neden.
  String? get loginNotice => _loginNotice;

  /// Alt menüde seçili sekmenin sırası; 0, Defter'dir.
  int get selectedTab => _selectedTab;

  void selectTab(int index) {
    if (index == _selectedTab) return;
    _selectedTab = index;
    notifyListeners();
  }

  void clearLoginNotice() {
    if (_loginNotice == null) return;
    _loginNotice = null;
    notifyListeners();
  }

  /// Oturumdaki kullanıcının bilgilerini okur ve kabuğu açar. Girişten,
  /// doğrulamadan ve uygulama açılışında çağrılır.
  Future<void> openSession() async {
    if (!_auth.hasSession) return _reset(_loginNotice);
    if (_status == SessionStatus.failed) {
      _status = SessionStatus.loading;
      notifyListeners();
    }
    try {
      final profile = await _auth.fetchProfile();
      final roles = await _auth.fetchRoles();
      if (!_auth.hasSession) return;
      _profile = profile;
      _roles = roles.toSet();
      _loginNotice = null;
      _selectedTab = 0;
      _status = SessionStatus.signedIn;
    } on AppException catch (error) {
      // Askıyı geri çağrı, geçersiz oturumu olay akışı işler.
      if (!_auth.hasSession) return;
      _sessionError = error;
      _status = SessionStatus.failed;
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    // Telefondaki oturum hemen silinir; sunucunun yanıtı beklenmeden çıkılır.
    final closing = _auth.signOut();
    _reset(null);
    await closing;
  }

  /// Profili yeniden okur. Okunamazsa eski bilgiler kalır.
  Future<void> refreshProfile() async {
    final profile = await _auth.fetchProfile();
    if (_status != SessionStatus.signedIn) return;
    _profile = profile;
    notifyListeners();
  }

  /// Uygulama öne gelince askıyı denetler.
  Future<void> _checkSession() async {
    if (_status != SessionStatus.signedIn) return;
    try {
      await _auth.checkSession();
    } on AppException {
      // Askıyı geri çağrı işler; başka bir hata oturumu kapatmaz.
    }
  }

  void _closeSuspended() {
    // Aynı anda süren birkaç istek askıyı ayrı ayrı bildirebilir.
    if (!_auth.hasSession) return;
    unawaited(_auth.signOut());
    _reset(_suspendedNotice);
  }

  void _reset(String? notice) {
    _status = SessionStatus.signedOut;
    _sessionError = null;
    _profile = null;
    _roles = const {};
    _selectedTab = 0;
    _loginNotice = notice;
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.onAccountSuspended = null;
    unawaited(_sessionLost.cancel());
    _lifecycle.dispose();
    super.dispose();
  }
}
