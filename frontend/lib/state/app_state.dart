import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/listing.dart';
import '../models/pending_adjustment.dart';
import '../models/profile.dart';
import '../services/app_exception.dart';
import '../services/app_services.dart';
import '../services/auth_service.dart';
import '../services/pending_adjustment_store.dart';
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
      _photos = services.photos,
      _adjustmentStore = services.pendingAdjustments,
      _balance = _Remote(null, services.wallet.fetchBalance),
      _unreadMessages = _Remote(0, services.chat.fetchUnreadCount),
      _unreadNotifications = _Remote(
        0,
        services.notifications.fetchUnreadCount,
      ) {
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

  /// Sohbet sekmesinin sırası.
  static const chatTab = 3;

  final AuthService _auth;
  final WalletService _wallet;
  final PhotoService _photos;
  final PendingAdjustmentStore _adjustmentStore;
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

  /// Oturumdaki adminin sonucu belirsiz kredi düzeltmeleri; anahtar, kredisi
  /// düzeltilen kullanıcıdır. Telefondan okunana kadar `null`'dır.
  Map<String, PendingAdjustment>? _adjustments;

  final _Remote<int?> _balance;
  final _Remote<int> _unreadMessages;
  final _Remote<int> _unreadNotifications;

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
  int? get balance => _balance.value;

  /// Bütün sohbetlerdeki okunmamış mesajların sayısı.
  int get unreadMessages => _unreadMessages.value;

  /// Okunmamış bildirimlerin sayısı.
  int get unreadNotifications => _unreadNotifications.value;

  void selectTab(int index) {
    if (index == _selectedTab) return;
    _selectedTab = index;
    notifyListeners();
    unawaited(refreshCounters());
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
    await refreshCounters();
    if (!isAdmin) return;
    try {
      await _loadAdjustments();
    } on AppException {
      // Kredi düzeltme penceresi açılırken yeniden okunur.
    }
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

  /// Bakiyeyi yeniden okur; yalnız bakiyeyi değiştiren işlemden sonra çağrılır.
  /// Okunamazsa eski değer kalır ve hata döner; çoğu yerde gösterilmez.
  Future<AppException?> refreshBalance() => _refresh(_balance);

  /// Bakiyeyi, okunmamış mesaj ve bildirim sayılarını birlikte yeniden okur.
  /// Okunamayan eski değeriyle kalır; bakiyenin hatası döner.
  Future<AppException?> refreshCounters() async {
    final errors = await Future.wait([
      _refresh(_balance),
      _refresh(_unreadMessages),
      _refresh(_unreadNotifications),
    ]);
    return errors.first;
  }

  Future<AppException?> _refresh(_Remote<Object?> remote) async {
    if (_status != SessionStatus.signedIn) return null;
    try {
      await remote.refresh();
      notifyListeners();
      return null;
    } on AppException catch (error) {
      return error;
    }
  }

  /// Adminin [userId] için gönderdiği, sonucu belirsiz kredi düzeltmesi; yoksa
  /// `null`. Kayıtlar telefondan okunamazsa hata verir.
  Future<PendingAdjustment?> pendingAdjustment(String userId) async {
    await _loadAdjustments();
    return _adjustments?[userId];
  }

  Future<void> _loadAdjustments() async {
    final adminId = _profile?.id;
    if (adminId == null || _adjustments != null) return;
    final rows = await _adjustmentStore.load(adminId);
    if (_profile?.id != adminId) return;
    _adjustments ??= {for (final row in rows) row.userId: row};
  }

  /// Gönderilecek düzeltmeyi telefona yazar. Yazılamazsa hata verir; o zaman
  /// düzeltme gönderilmez.
  Future<void> savePendingAdjustment(PendingAdjustment adjustment) async {
    final adminId = _profile?.id;
    if (adminId == null) throw const AppException(AppErrorCode.unexpected);
    await _adjustmentStore.save(adminId, adjustment);
    if (_profile?.id == adminId) _adjustments?[adjustment.userId] = adjustment;
  }

  /// Sonucu kesinleşen düzeltmeyi siler. Aynı kullanıcı için yazılmış daha yeni
  /// bir düzeltmeye dokunmaz. Silinemezse kayıt kalır ve pencere yeniden
  /// açılınca sonucu bir daha sorulur.
  Future<void> removePendingAdjustment(PendingAdjustment adjustment) async {
    final adminId = _profile?.id;
    final current = _adjustments?[adjustment.userId];
    if (adminId == null || current?.requestId != adjustment.requestId) return;
    try {
      await _adjustmentStore.remove(adminId, adjustment.userId);
    } on AppException {
      return;
    }
    if (_profile?.id == adminId) _adjustments?.remove(adjustment.userId);
  }

  Future<void> _onResume() async {
    await _checkSession();
    await refreshCounters();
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
    _adjustments = null;
    _balance.reset();
    _unreadMessages.reset();
    _unreadNotifications.reset();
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

/// Sunucudan okunan bir değer.
class _Remote<T> {
  _Remote(this._initial, this._fetch) : value = _initial;

  final T _initial;
  final Future<T> Function() _fetch;

  T value;

  /// Gönderilen isteklerin sayısı ve [value]'yu veren isteğin sırası.
  int _requests = 0;
  int _answered = 0;

  Future<void> refresh() async {
    final request = ++_requests;
    final value = await _fetch();
    // Geç gelen eski yanıt, yeni değerin yerine geçmez.
    if (request < _answered) return;
    _answered = request;
    this.value = value;
  }

  /// Başlangıç değerine döner; yoldaki yanıtlar atılır.
  void reset() {
    value = _initial;
    _answered = ++_requests;
  }
}
