import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/listing.dart';
import '../models/profile.dart';
import '../services/app_exception.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../services/photo_service.dart';
import '../services/wallet_service.dart';

/// Uygulamanın oturum durumu.
enum SessionStatus {
  /// Kayıtlı oturum okunuyor.
  loading,
  signedOut,
  signedIn,

  /// Oturum var, ama bilgileri okunamadı.
  failed,
}

/// İlanlar ekranını belirli bir türle açma isteği. Aynı tür iki kez istenirse
/// iki ayrı istektir.
class ListingsRequest {
  ListingsRequest(this.type);

  /// Boşsa iki tür de listelenir.
  final ListingType? type;
}

/// Ekranların paylaştığı durum. Uygulamadaki tek [ChangeNotifier]'dır.
class AppState extends ChangeNotifier {
  AppState(AppServices services)
    : _auth = services.auth,
      _wallet = services.wallet,
      _photos = services.photos {
    _auth.onAccountSuspended = _closeSuspended;
    _sessionLost = _auth.sessionLost.listen((_) => _reset(_lostNotice));
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  static const _suspendedNotice = 'Hesabın askıya alındı. Giriş yapamazsın.';
  static const _lostNotice = 'Oturumun kapandı. Yeniden giriş yap.';

  /// İlanlar sekmesinin sırası.
  static const listingsTab = 1;

  /// Rezervasyon sekmesinin sırası.
  static const bookingsTab = 2;

  final AuthService _auth;
  final WalletService _wallet;
  final PhotoService _photos;
  late final StreamSubscription<void> _sessionLost;
  late final AppLifecycleListener _lifecycle;

  SessionStatus _status = SessionStatus.loading;
  AppException? _sessionError;
  Profile? _profile;
  Set<String> _roles = const {};
  String? _loginNotice;
  int _selectedTab = 0;
  ListingsRequest? _listingsRequest;
  int _signupBonus = 0;
  int? _balance;

  /// Gönderilen bakiye isteklerinin sayısı ve [balance]'ı veren isteğin sırası.
  int _balanceRequests = 0;
  int _balanceRequest = 0;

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

  /// [openListings]'in son isteği; yapılmadıysa `null`.
  ListingsRequest? get listingsRequest => _listingsRequest;

  /// Oturum açılırken yüklenen başlangıç bonusu; yüklenmediyse 0.
  int get signupBonus => _signupBonus;

  /// Oturumdaki kullanıcının kredisi. Hiç okunamadıysa `null`'dır.
  int? get balance => _balance;

  void selectTab(int index) {
    if (index == _selectedTab) return;
    _selectedTab = index;
    notifyListeners();
    unawaited(refreshBalance());
  }

  /// İlanlar sekmesini açar; oradaki arama ve filtreler temizlenir, tür
  /// seçimi [type] olur.
  void openListings({ListingType? type}) {
    _listingsRequest = ListingsRequest(type);
    if (_selectedTab == listingsTab) {
      notifyListeners();
    } else {
      selectTab(listingsTab);
    }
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
      final signupBonus = await _claimSignupBonus(profile);
      if (!_auth.hasSession) return;
      _profile = profile;
      _roles = roles.toSet();
      _signupBonus = signupBonus;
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
    await refreshBalance();
  }

  /// Verilmemiş başlangıç bonusunu yükler. Yüklenemezse oturum yine açılır;
  /// sonraki açılışta yeniden denenir.
  Future<int> _claimSignupBonus(Profile profile) async {
    if (profile.signupBonusGiven) return 0;
    try {
      return await _wallet.claimSignupBonus();
    } on AppException {
      return 0;
    }
  }

  Future<void> signOut() async {
    // Telefondaki oturum hemen silinir; sunucunun yanıtı beklenmeden çıkılır.
    final closing = _auth.signOut();
    _reset(null);
    await closing;
  }

  /// Profili yeniden okur. Okunamazsa eski bilgiler kalır.
  Future<void> refreshProfile() async => setProfile(await _auth.fetchProfile());

  /// Kullanıcının düzenlediği profili ekranlara yayar.
  void setProfile(Profile profile) {
    if (_status != SessionStatus.signedIn) return;
    _profile = profile;
    notifyListeners();
  }

  /// Bakiyeyi yeniden okur; bakiyeyi değiştiren her işlemden sonra çağrılır.
  /// Okunamazsa eski değer kalır ve hata döner; çoğu yerde gösterilmez.
  Future<AppException?> refreshBalance() async {
    if (_status != SessionStatus.signedIn) return null;
    final request = ++_balanceRequests;
    try {
      final balance = await _wallet.fetchBalance();
      // Geç gelen eski yanıt, yeni bakiyenin yerine geçmez.
      if (request < _balanceRequest) return null;
      _balanceRequest = request;
      _balance = balance;
      notifyListeners();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  Future<void> _onResume() async {
    await _checkSession();
    await refreshBalance();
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
    _listingsRequest = null;
    _signupBonus = 0;
    _balance = null;
    // Kapanan oturumun yoldaki yanıtları atılır.
    _balanceRequest = ++_balanceRequests;
    _photos.clear();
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
