---
tur: dokuman
durum: onayli
rev: 27
son_karar: D-131
guncelleme: 2027-01-02
---

# Teknik Mimari ve Kodlama Standartları

> Bütün modüllerin aynı mimariye ve aynı kurallara göre üretilmesini sağlayan doküman. `P-00` temel promptu buradan derlenir.

## 1. Teknoloji yığını

| Katman | Seçim | Not |
|---|---|---|
| İstemci | Flutter / Dart | Yalnız Android; Android'e özel kod Java ile yazılır |
| Veri tabanı | Supabase Postgres | İş kuralları Postgres fonksiyonlarında |
| Kimlik doğrulama | Supabase Auth | E-posta ve şifre |
| Canlı veri | Supabase Realtime (Postgres Changes) | Sohbet mesajları; RLS'ye tabidir |
| Dosya | Supabase Storage | Profil fotoğrafı |
| Zamanlanmış işler | Supabase Edge Function ve zamanlanmış veritabanı görevi | Günlük bulmaca çekme, otomatik tamamlama |
| E-posta | Gmail SMTP | Proje için açılan hesap ve uygulama şifresi; doğrulama ve şifre kodları |
| Durum yönetimi | `setState` ve `ChangeNotifier` | Flutter'ın kendi araçları; paket yok (ARCH-005) |
| Sayfa geçişi | `Navigator` ve `NavigationBar` | Flutter'ın kendi araçları; paket yok |

**Sürüm:** Flutter 3.47.5, Dart 3.13.4 (`sdk: ^3.13.4`).

**Ortak başlangıç.** Flutter `3.47.5` (framework revizyonu `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`), Dart `3.13.4`, JetBrains Runtime JDK `25.0.3`, Gradle Wrapper `9.3.1`, Android Gradle Plugin `9.1.0`, Android compile ve target SDK `36`, Android Build Tools `36.0.0`, min SDK `24`, Node.js `24.21.0`, Supabase CLI `2.122.1`, yerel Postgres ana sürümü `17` ve Deno ana sürümü `2`. Android yerel kaynak dili Java'dır. Gradle Wrapper ve AGP Flutter komutunun sabit şablonundan gelir. Başlangıç kontrolünde `flutter doctor -v` çıktısındaki derleme JDK’sı doğrulanır. Docker çalışır durumda olmalıdır. Deponun tam yolunda Türkçe ya da başka ASCII dışı karakter bulunmaz (ör. `C:\Projeler\KampusPazar`); böyle bir karakter varsa Windows'ta kurulum dosyası derlenmez. CLI komutlarında sabit `npx --yes supabase@2.122.1` çağrılır. `supabase/config.toml`, bu CLI ile oluşturulur; `project_id = "kampusmentor"`, `[db] major_version = 17`, `[edge_runtime] deno_version = 2`. Oturum ve e-posta ayarları ilgili Auth şartnamesindeki değerlerle eklenir. Bulut projesine komut göndermeden önce proje sahibinin verdiği bağlantıda PostgreSQL ana sürümü 17 doğrulanır.

**Paket kilidi.** P-01 ile birlikte verilen `P-01-pubspec.lock` girdi dosyasının SHA-256 özeti `7b66620bed915aa5434ace9f04c7aa510af747d19108c9230aca7c20643342a4`. İçerik değiştirilmeden `frontend/pubspec.lock` dosyasına kopyalanır. `flutter pub get --enforce-lockfile` başarıyla bitmeli ve kilit özeti aynı olmalıdır. Doğrudan çözüm `supabase_flutter 2.18.6`, `shared_preferences 2.5.6` ve `flutter_lints 6.0.0`. İki uygulama aynı kilidi kullanır. Ayrı çözümleme, sürüm yükseltme veya ek bağımlılık kullanılmaz.

**Paketler**

| Paket | Ne için |
|---|---|
| `supabase_flutter` | Supabase'e bağlanma: oturum, sorgu, fonksiyon çağrısı, canlı mesaj, dosya |
| `shared_preferences` | Yarım kalan bulmacayı telefonda saklama (FR-062) |
| `flutter_test`, `flutter_lints` | Test ve kod denetimi; yalnız geliştirmede |

Bağımlılık aralıkları `supabase_flutter ^2.18.5`, `shared_preferences ^2.5.6` ve `flutter_lints ^6.0.0`. `flutter_test` SDK ile gelir. P-01, ortak paket kilidini ve APK derlemesini doğrular. Sürümler [Supabase Flutter 2.18.5](https://pub.dev/packages/supabase_flutter/versions/2.18.5), [Shared Preferences 2.5.6](https://pub.dev/packages/shared_preferences/versions/2.5.6) ve [Flutter Lints 6.0.0](https://pub.dev/packages/flutter_lints/versions/6.0.0) olarak yayımlanmıştır.

Paket kullanılmayan işler: tarihler uygulamanın kendi fonksiyonuyla yazılır (CMP-MARGIN-ROW). Profil fotoğrafı, `MethodChannel` üzerinden Java koduyla açılan Android'in kendi dosya seçicisinden seçilir. Projede Kotlin kodu yoktur.

## 2. Mimari

Ayrı bir uygulama sunucusu yoktur. İstemci Supabase ile konuşur; kredi ve rezervasyon durumu değiştiren her işlem bir Postgres fonksiyonu çağrısıdır.

```
Flutter istemci
   ├── okuma ─────────────► Postgres tabloları (RLS)
   ├── durum değiştirme ──► Postgres fonksiyonları (RPC)
   ├── canlı mesajlar ────► Realtime (RLS)
   └── kayıt / giriş ─────► Supabase Auth

Zamanlanmış görevler
   ├── günlük bulmaca ────► Edge Function ──► Coronet API
   └── otomatik tamamlama ► Postgres fonksiyonu
```

**Klasörler**

Kök `.gitignore` kurulumda, kök `README.md` teslimde ilgili promptun çıktısıdır.

```
frontend/                  Flutter uygulaması
├── lib/
│   ├── main.dart          başlangıç ve Supabase bağlantısı
│   ├── app.dart           tema ve ilk ekran
│   ├── config.dart        Supabase adresi ve herkese açık anahtar
│   ├── models/            veri sınıfları (fromJson)
│   ├── services/          Supabase çağrıları
│   ├── state/             ekranların paylaştığı durum (ChangeNotifier)
│   ├── screens/<modül>/   ekranlar; modül başına bir klasör
│   ├── widgets/           ortak bileşenler (CMP-…)
│   └── theme/             tasarım tokenları
├── android/               Android projesi; özel kod Java
├── assets/                yazı tipi
└── test/                  testler; lib ile aynı düzende
supabase/
├── migrations/            tablolar, yetki kuralları, fonksiyonlar, trigger'lar, ilk veriler
├── functions/             Edge Function (günlük bulmaca)
└── tests/                 pgTAP testleri
tool/                      ilk admin ve test hesaplarını ekleyen kurulum betiği (Dart, paketsiz)
```

## 3. Mimari kurallar

### ARCH-001 — İş kuralları veritabanında

Kredi, emanet ve rezervasyon durumunu değiştiren bütün kurallar Postgres fonksiyonlarında uygulanır. İstemci bu kuralları yalnız kullanıcıya erken uyarı göstermek için tekrarlayabilir; sonucu belirleyen fonksiyondur.

### ARCH-002 — Tek işlem, tek transaction

Bir rezervasyon geçişinin bütün sonuçları (durum, bakiye, emanet, defter) aynı Postgres fonksiyonunda, tek transaction içinde yazılır. Biri başarısız olursa hiçbiri yazılmaz.

### ARCH-003 — Dış API yalnız sunucudan

Bulmaca kaynağına yalnız zamanlanmış Edge Function bağlanır. İstemci dış API çağırmaz.

### ARCH-004 — Paket ekleme

Her paket, hangi iş için kullanıldığıyla birlikte ilgili promptta yazar. Promptta yazmayan paket eklenmez.

### ARCH-005 — Durum yönetimi

- Yalnız bir ekranı ilgilendiren durum (form alanları, yükleniyor, hata, liste) o ekranın `State` nesnesinde `setState` ile tutulur.
- Birden çok ekranın gösterdiği bilgi (oturumdaki kullanıcı ve rolleri, bakiye, okunmamış bildirim ve mesaj sayıları) tek bir `ChangeNotifier` sahibinde tutulur. Ekranlar onu `ListenableBuilder` ile dinler; kendi kopyalarını tutmaz.

### ARCH-006 — Veritabanı değişiklikleri

Tablolar, yetki kuralları, fonksiyonlar ve trigger'lar depodaki migration dosyalarıyla oluşturulur; Supabase panelinden elle değiştirilmez.

### ARCH-007 — Katmanlar

**Metin ölçüsü.** Kullanıcı metninde Unicode kod noktaları sayılır. Uzunluk denetimi ve gönderimden önce yalnız baştaki ve sondaki U+0020 boşlukları silinir. Metin yeniden normalleştirilmez. Parolada boşluk silme veya normalleştirme yapılmaz. Flutter sayaç ve giriş sınırı `trimAsciiSpace(value).runes.length`, Postgres `char_length(btrim(value, ' '))` ölçüsünü kullanır. Flutter’ın grafem sayan hazır `maxLength` kısıtlaması veya UTF-16 `String.length` ile sınır koyulmaz. Düzenleme ve yapıştırmada aday değer sınırı aşıyorsa son geçerli `TextEditingValue` korunur; IME bileşimi tamamlanınca aynı kural uygulanır. Ek bağımlılık eklenmez.

| Kabul girdisi | Beklenen |
|---|---|
| `"  İ "` | `"İ"`, 1 kod noktası |
| `"İ"` | Aynı dizi, 2 kod noktası |
| `"👨‍👩‍👧‍👦"` | Aynı dizi, 7 kod noktası |
| `"   "` | Boş, 0 kod noktası |
| 79 adet `a` üzerine `"İ"` yapıştırma, sınır 80 | Aday reddedilir, önceki 79 karakter ve seçim korunur |
| Parola `" Abc1234 "` | Her iki boşluk korunur, 9 kod noktası |

- Çağrı yönü: `screens` ve `state` → `services` → Supabase. Ekranlar, bileşenler ve ortak durum Supabase'i doğrudan çağırmaz.
- Servis, onu kullanan ekrana ya da sınıfa kurucudan verilir. Testlerde yerine sahtesi verilir; testler ağa bağlanmaz.

## 4. Kodlama standartları

### ARCH-008 — Adlandırma ve dil

- Sınıf, değişken, fonksiyon, dosya, tablo ve alan adları İngilizcedir. Ekran metinleri ve kod yorumları Türkçedir.
- Dart ve SQL dosyaları `snake_case`, sınıflar `PascalCase`, değişken ve fonksiyonlar `camelCase` yazılır. Veritabanı adları `snake_case`'tir.

### ARCH-009 — Hata yönetimi

**Hata dönüşüm sırası.** Her çağrıda `guard<T>(call, onAuthError: ..., onStorageAccessDenied: ..., onAccountSuspended: ...)` süre sınırını uygular: 10 saniye, profil fotoğrafının yüklenmesinde 30 saniye. Hazır `AppException` korunur. Taşıma hatası olarak yalnız `TimeoutException`, `SocketException` ve durum kodu taşımayan `AuthRetryableFetchException` ağ koduna çevrilir. Durum kodu varsa sunucuya ulaşılmıştır; bu hata öteki Auth hataları gibi ele alınır. Ardından sıra `AuthException.code`, `StorageException.statusCode` ve `PostgrestException.message/code` şeklindedir. Auth eşleyicisi çağrıya özgü ve eşzamanlıdır. Storage `401`, `403` ve `404` yanıtlarında verilen oturum denetimi bir kez beklenir; Storage, okuma izni olmayan dosyaya `404` döner. Askı hatası aynı `AppException` ile yayılır; etkin veya belirsiz oturum durumunda ilk Storage reddi `unexpected` olur. Storage `409` yanıtı `alreadyExists`, `413` ve `415` yanıtları `invalidInput` verir. PostgREST’te bilinen sabit mesaj önce, SQLSTATE eşlemesi sonra uygulanır. `22003` → `creditLimitExceeded`. Sonuç bilinmiyorsa `unexpected`. Uygulama hata kodu ekrana döner, ham SDK metni döndürülmez.

- Postgres fonksiyonları, beklenen her ret için `04` → 4. bölümdeki sabit hata kodlarından birini döner.
- Servis, Supabase'den gelen hatayı uygulamanın kendi hata sınıfına çevirir. Ekran bu sınıftaki koda göre `05`'teki metni gösterir; karşılığı olmayan hata UX-007'deki beklenmeyen hatadır.
- Aynı kaydın ikinci kez eklenmesi (benzersizlik hatası, `23505`) hata sınıfında `alreadyExists` kodudur. Mesaj, favori ve engelleme eklerken başarı sayılır; ilanda formdaki son içerik aynı ilana güncelleme olarak gönderilir (ARCH-010); değerlendirmede UX-007'deki değişen kayıttır; şikâyette "Bunu zaten şikâyet ettin." yazar.
- Ham hata metni kullanıcıya gösterilmez.

### ARCH-010 — Zaman aşımı ve yeniden deneme

- Her istek 10 saniye içinde yanıt almazsa bağlantı hatası sayılır (UX-007). Profil fotoğrafının yüklenmesinde sınır 30 saniyedir. Uygulama kendiliğinden yeniden denemez.
- Zaman aşımına uğrayan işlem sunucuda yapılmış olabilir. Bu yüzden ilan, mesaj ve kredi düzeltme benzersiz bir işlem anahtarıyla (UUID) gönderilir; aynı anahtarla ikinci kayıt oluşmaz.
- İlan formunda ve bekleyen kaydı olmayan kredi düzeltme penceresinde anahtar açılışta üretilir. Mesaj anahtarı göndermede üretilir. Yeniden denemede ilk işlem anahtarı korunur.
- İlanda ve mesajda anahtar, kaydın `id` değeridir. Kredi düzeltmede `request_id` parametresidir.
- **İlan:** `alreadyExists` dönerse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa ilan yayınlanmış sayılır.
- **Profil fotoğrafı:** Dosyanın adı, fotoğraf seçilince bir kez üretilir. Aynı ad yeniden yüklenince Storage `409` döner; yükleme tamamlanmış sayılır. Profil güncellemesi bağlantı hatasıyla ya da beklenmeyen hatayla biterse kayıt sunucuda yapılmış olabilir: yüklenen dosya silinmez, yeniden [Kaydet] aynı dosyayı gönderir. Kesin rette dosya silinir.
- **Kredi düzeltme:** aynı `request_id` aynı kullanıcı, tutar ve gerekçeyle gelirse güncel bakiye döner. Biri farklıysa `state_changed` döner ve hiçbir şey yazılmaz; ekran güncel bakiyeyi gösterir ve pencere için yeni bir anahtar üretir. Gönderim bağlantı hatasıyla ya da beklenmeyen hatayla biterse düzeltme yapılmış olabilir: sonuç belirsizdir ve bekleyen kayıt silinmez. Kesin rette kayıt silinir.
- Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz. Eşzamanlı çağrılar işlem anahtarına göre tek sırada yürür. Durum sorgusu salt okunurdur ve defterde kaydı varsa hedefin güncel bakiyesini döner. Bekleyen kayıtlar Android'in uygulamaya özel dosya alanında, Java `android.util.AtomicFile` ile tutulur. Yalnız aktif admin kimliğine ait kayıtlar yüklenir. Saklama anahtarı admin ve hedef kimliği çiftidir. Yazma işlemi tamamlanmadan RPC gönderilmez, yazma reddedilirse genel hata gösterilir. Kayıt ve gerekçesi loglanmaz.

### ARCH-011 — Log

Log yalnız geliştirme sürümünde yazılır. Şifre, doğrulama kodu, e-posta ve mesaj metni loglanmaz.

### ARCH-012 — Uygulama kimliği ve bağlantı bilgisi

- Android uygulama kimliği `com.kampusmentor.app`, telefonda görünen ad "KampüsMentör", ilk sürüm 1.0.0'dır.
- Supabase proje adresi ve herkese açık anahtar `frontend/lib/config.dart` dosyasında iki sabit olarak durur ve depoya yazılır. Gizli anahtar bu dosyaya girmez (SEC-102).

**Ortak arayüz sözleşmesi.** Modüller arası sınıflar, servisler ve test çıktıları kendi promptunun tam dosya yolunda bulunur. `frontend/lib/models` model ve enum, `frontend/lib/services` servis, `frontend/lib/state` ortak durum, `frontend/lib/screens` ekran, `frontend/lib/widgets` ortak bileşen, `frontend/lib/theme` tasarım, `frontend/test` Flutter testleri, `supabase/tests` pgTAP testleri içindir. Her çağrı `Future<T>` ile döner; eşzamanlı tarih, biçimlendirme ve olay kaydını iptal eden fonksiyonlar kendi açık imzalarını kullanır.

| Postgres/API | JSON | Dart |
|---|---|---|
| `uuid` | küçük harfli UUID string | `String` |
| `timestamptz` | UTC’ye çevrilebilir ISO 8601 offset’li string | UTC `DateTime` |
| `date` | ISO `YYYY-MM-DD` string | `String` |
| `int`, `bigint` | JSON tam sayısı | `int` |
| `numeric`, puan | JSON sayısı | `double` |
| `bool` | JSON boolean | `bool` |
| `text`, enum | JSON string, enum veritabanındaki adıyla | `String` veya ilgili Dart enum |
| `jsonb` nesne ve dizi | JSON nesne veya dizi | `Map<String, Object?>` ya da ilgili tipte liste |

Anahtarlar backend’de `snake_case`, Dart’ta `camelCase`. İlişki tekse açık alias ile nesne veya null, çoğulsa dizi ve kayıtsızsa boş dizi. Gerekli alan eksikse, tür uymuyorsa veya enum bilinmiyorsa servis `AppException(unexpected)` döndürür ve kısmi sonuç ekrana kabul edilmez. İsteğe bağlı alanlar nullable’dır; boş metin ve null ayrımı modül kuralına uyar. Bilinmeyen fazladan anahtarlar yok sayılır. Boş liste ile sorgu hatası birbirinden ayrıdır. Düzenlenmiş bir veri modelinde yalnız bu sözleşmeye uygun, açık tipli alanlar kullanılır. Sayfalı zamansal listelerde ana tarihin yanına benzersiz `id` aynı yönde eklenir. Birleşik anahtarlı satırda o listeye özgü kimlik `listing_id` veya `blocked_id` olur. Birleştirme kimlikle yapılır, yenileme ilk sayfayı baştan alır.

**Model ve servis sınırı.** Modüller aşağıdaki alan ve çağrı sözleşmelerini kullanır.

| Model | Tam yol | Türler |
|---|---|---|
| `University` | `frontend/lib/models/university.dart` | `String id, name, emailDomain` |
| `Department` | `frontend/lib/models/department.dart` | `String id, name` |
| `Profile` | `frontend/lib/models/profile.dart` | `String id, fullName`; `University university`; `Department department`; `int classYear, ratingCount, currentStreak`; `String? bio, avatarUrl, lastPlayDate`; `double ratingAvg`; `bool signupBonusGiven` |
| `Listing` | `frontend/lib/models/listing.dart` | `String id, ownerId, categoryId, title, description`; `int price, capacity`; `String? locationText`; `DateTime createdAt`; `ListingType type`; `DeliveryMode deliveryMode`; `ListingStatus status`; `ListingOwner owner` |
| `ListingOwner` | `frontend/lib/models/listing.dart` | `String id, fullName, departmentName`; `String? avatarUrl`; `double ratingAvg`; `int ratingCount, classYear` |
| `Category` | `frontend/lib/models/category.dart` | `String id, name`; `String? parentId`; `int sortOrder` |
| `ListingFilter` | `frontend/lib/models/listing.dart` | `String? categoryId, universityId`; `DeliveryMode? deliveryMode`; `int? minPrice, maxPrice` |
| `Booking` | `frontend/lib/models/booking.dart` | `String id, listingId, listingTitle, listingOwnerId`; `ListingType listingType`; `ListingOwner applicant, buyer, seller`; `int price, feePercent`; `BookingStatus status`; `String? note, disputeReason`; `DateTime createdAt, statusChangedAt`; `DateTime? acceptedAt, deliveredAt, completedAt, cancelledAt`; `Escrow? escrow`; `Review? myReview` |
| `Escrow` | `frontend/lib/models/booking.dart` | `int amount`; `int? feeAmount`; `EscrowStatus status`; `String? resolutionNote` |
| `ConversationSummary` | `frontend/lib/models/conversation_summary.dart` | `String id, otherUserId, otherName`; `DateTime? lastMessageAt`; `MessageKind? lastMessageKind`; `String? lastMessageBody, lastMessageState`; `bool lastMessageMine`; `int unreadCount` |
| `Message` | `frontend/lib/models/message.dart` | `String id, conversationId`; `String? senderId, body, bookingId, listingTitle`; `MessageKind kind`; `DateTime createdAt`; `DateTime? deletedAt, removedAt`; `MessageSendState sendState` |
| `AppNotification` | `frontend/lib/models/app_notification.dart` | `String id, type`; `Map<String, Object?> payload`; `DateTime? readAt`; `DateTime createdAt`; `String? subtitle` |
| `ManagedUser` | `frontend/lib/models/managed_user.dart` | `String id, fullName, departmentName, universityName`; `String? email, avatarUrl`; `int classYear`; `int? balance`; `bool suspended`; `List<String> roles` |
| `AdminStats` | `frontend/lib/models/admin_stats.dart` | `int userCount, activeListingCount, completedBookingCount, openReportCount, circulating, held, minted, burned, difference` |

| Modül | Paylaşılan çağrı |
|---|---|
| P-05 | `fetchProfile() → Future<Profile>`; `fetchRoles() → Future<List<String>>`; `fetchUniversities() → Future<List<University>>`; `fetchDepartments(String universityId) → Future<List<Department>>`; `checkSession() → Future<void>`. Profil sorgusunda `university:universities` ve `department:departments` tekil nesnedir. |
| P-06 | `WalletService.fetchBalance() → Future<int>`; `EconomyService.fetchSettings() → Future<Map<String, int>>`. Anahtarlar veritabanı ayar kodudur. Gerekli ayar eksikse `unexpected`. |
| P-09 | `ListingService.fetchListing(String id) → Future<Listing?>`; `fetchCategories() → Future<List<Category>>`. İlanda `owner:profiles!owner_id` tekil nesnedir. |
| P-10 | `BookingService.fetchBooking(String id) → Future<Booking?>`; `fetchOngoing() → Future<List<Booking>>`; `fetchPast(int offset) → Future<List<Booking>>`. Taraf ilişkileri `applicant`, `buyer`, `seller` tekil nesneleridir. `escrow` ve `my_review` nesne veya null. Fiyat ve kesinti anahtarları `price_snapshot` ve `fee_percent_snapshot`. |
| P-11 | `fetchConversations(DateTime? before, String? beforeId) → Future<List<ConversationSummary>>`; `fetchMessages(String conversationId, DateTime? before, String? beforeId) → Future<List<Message>>`; `findConversation(String userId) → Future<String?>`; `fetchUnreadCount() → Future<int>`. Sunucudan gelen mesaj istemcide `sent` durumundadır. |
| P-13 | `NotificationService.fetch(int offset) → Future<List<AppNotification>>`; `fetchUnreadCount() → Future<int>`; `markRead(String id) → Future<void>`; `markAllRead(DateTime through) → Future<void>`. `HomeService.fetchDepartmentRequests(String departmentId) → Future<List<Listing>>`; `fetchHelpedThisWeek() → Future<int>`. |
| P-15 | `searchUsers(String query, String filter, int page) → Future<List<ManagedUser>>`. SQL sonuç anahtarları `id, full_name, department_name, class_year, university_name, avatar_url, suspended, roles, email, balance`. Son ikisi moderatör için null, `roles` metin dizisidir. |
| P-17 | `AdminService.fetchStats() → Future<AdminStats>`. Sekiz RPC anahtarı tam sayıdır. `difference` istemcide hesaplanır. |

**Ortak widget çıktıları.** `frontend/lib/widgets/` dosya adları: `paper_background.dart`, `page_scaffold.dart`, `margin_row.dart`, `list_item.dart`, `credit_circle.dart`, `primary_button.dart`, `secondary_button.dart`, `app_bottom_nav.dart`, `count_badge.dart`, `top_bar.dart`, `app_input.dart`, `app_select.dart`, `app_segment.dart`, `option_list.dart`, `app_avatar.dart`, `app_sheet.dart`, `app_message.dart`, `loading_view.dart`, `empty_view.dart`, `error_view.dart`, `paged_list.dart`, `reload_on_return.dart`, `format.dart`, `text_validation.dart`.

**Ekran test çıktıları.**

- P-05 `frontend/test/screens/auth/login_screen_test.dart`, `frontend/test/screens/auth/register_screen_test.dart`, `frontend/test/screens/auth/verify_email_screen_test.dart`, `frontend/test/screens/auth/forgot_password_screen_test.dart`, `frontend/test/screens/auth/new_password_screen_test.dart`.
- P-06 `frontend/test/screens/economy/ledger_screen_test.dart`, `frontend/test/screens/economy/economy_settings_screen_test.dart`.
- P-07 `frontend/test/screens/profile/profile_screen_test.dart`, `frontend/test/screens/profile/user_profile_screen_test.dart`, `frontend/test/screens/profile/edit_profile_screen_test.dart`.
- P-09 `frontend/test/screens/listings/listings_screen_test.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`, `frontend/test/screens/listings/listing_form_screen_test.dart`, `frontend/test/screens/listings/my_listings_screen_test.dart`.
- P-10 `frontend/test/screens/bookings/bookings_screen_test.dart`, `frontend/test/screens/bookings/booking_detail_screen_test.dart`.
- P-11 `frontend/test/screens/chat/conversations_screen_test.dart`, `frontend/test/screens/chat/chat_screen_test.dart`.
- P-12 `frontend/test/screens/games/games_screen_test.dart`, `frontend/test/screens/games/sudoku_screen_test.dart`.
- P-13 `frontend/test/screens/home/home_screen_test.dart`, `frontend/test/screens/notifications/notifications_screen_test.dart`.
- P-14 `frontend/test/screens/moderation/moderation_screen_test.dart`, `frontend/test/screens/moderation/report_review_screen_test.dart`, `frontend/test/screens/moderation/dispute_review_screen_test.dart`, `frontend/test/screens/chat/dispute_chat_screen_test.dart`.
- P-15 `frontend/test/screens/admin/users_screen_test.dart`, `frontend/test/screens/admin/adjust_balance_sheet_test.dart`.

## 5. İşlevsel olmayan gereksinimler

### NFR-001 — Dil, yön ve sürüm

Uygulama yalnız Türkçe ve yalnız dikey çalışır. En düşük sürüm Android 7.0'dır (API 24).

### NFR-002 — Erişilebilirlik

**Ortak kabul saati ve test verisi.** Sabit Flutter doğrulama anı `2026-12-20T11:30:00Z` (Türkiye’de 14.30), 360 × 800 mantıksal birim, DPR 1, `tr_TR`, açık tema. Sistem çubukları hariç görünümü kıyasla. %100 ölçek ekranda metin, öğe sırası, konum, ölçü ve renkler aynı olmalıdır. %130 ölçekte metinler kırpılmaz ve kaydırma ile düğmeler erişilebilir. Saat, ağ, Auth ve Storage yanıtları widget testinde sahte servis ve `DateTime Function() now` ile sağlanır. Gerçekte `DateTime.now` kullanılır. Tarih biçimleyicileri testlerde aynı saati alır.

PgTAP’ta saat kullanan gün ve teslim kuralları `private.clock_now() RETURNS timestamptz` üzerinden ortak bir saat alır. Uygulama, bu fonksiyonu yerel veritabanının `transaction_timestamp()` sonucuyla uygular. Test migration içindeki fonksiyonun gövdesi, yalnız pgTAP testinin başlattığı ve geri aldığı yerel transaction içinde veritabanı sahibi tarafından sabit UTC değerle değiştirilir. Test verileri bu anlara göre yazılır ve istemci rollerine saat belirleme yetkisi verilmez. Oyun gece yarısı `2026-12-20T20:59:59Z` ve `2026-12-20T21:00:00Z` ile sınanır. Rezervasyon teslimi `2026-12-20T11:30:00Z`, 47 saat sonrası `2026-12-22T10:30:00Z`, 49 saat sonrası `2026-12-22T12:30:00Z`. Dış servisler test sırasında çağrılmaz.

- Yalnız simgeden oluşan her düğmenin ekran okuyucu için, yaptığı işi söyleyen bir adı vardır (ör. "Bildirimler").
- Telefonun yazı boyutu %130 yapıldığında metinler kesilmez ve düzen taşmaz.
- Görsel kabulde aynı ekran ölçüsü, yazı ölçeği, yerel ayar, saat ve örnek veri kullanılır. Ürün için sabit örnek düzen ve ölçüler ekran tanımlarındadır.

### NFR-003 — Bağlantısız kullanım

Uygulama çevrimdışı çalışmaz; bağlantı yoksa UX-007 uygulanır. Tek istisna, açılmış bulmacanın bağlantısız çözülebilmesidir (FR-062).

Ayrı bir performans şartı yoktur. Uzun listeler 20'şer, sohbet mesajları 30'ar yüklenir.

## 6. Ortamlar ve komutlar

| Amaç | Komut |
|---|---|
| Çalıştır | `flutter run` |
| Statik analiz | `flutter analyze` |
| Test | `flutter test` |
| Yerel Supabase'i başlat | `npx --yes supabase@2.122.1 start -x postgrest` |
| Veritabanı testi | `npx --yes supabase@2.122.1 test db` |
| Kurulum dosyası (APK) | `flutter build apk --release` |
| Test hesaplarını ekleme | `dart tool/create_accounts.dart` |

- **Uygulama:** Supabase'in ücretsiz bulut projesine bağlanır. Proje bir hafta az kullanılırsa duraklatılır; gösterimden önce panelden kontrol edilir.
- **Veritabanı testleri:** pgTAP ile yazılır ve bilgisayardaki yerel Supabase'de çalışır; PostgREST kullanmaz. Docker'ın açık olması gerekir. Ortak yardımcılar `supabase/tests/000_setup.sql` dosyasındadır; bu dosya onları `tests` şemasında, yerel veritabanında kalıcı oluşturur. Öteki test dosyaları bütün verilerini geri alır.
- **E-posta:** Gmail uygulama şifresi yalnız Supabase paneline girilir; depoya yazılmaz (SEC-102). Kendi SMTP'si açılınca Supabase'in gönderme sınırı saatte 30 e-postadır; gerekirse panelden yükseltilir.

### ARCH-013 — Geliştiricinin yapacakları

Geliştirici, promptu çalıştıran kişidir. Bulut projesi, Supabase paneli, gizli değerler ve telefonla ilgili elle yapılan adımlar onundur.

- Elle adımı olan her promptun "Çıktı" bölümünde **Geliştiricinin yapacakları** başlığı bulunur; adımlar **Başlamadan önce** ve **Bitince** diye ikiye ayrılır. Başlık yoksa o promptta geliştirici adımı yoktur.
- Ajan bu adımları kendisi yapmaz. "Başlamadan önce" adımları tamam değilse durup sorar; iş bitince "Bitince" adımlarını raporunda hatırlatır.
- `db push` komutunu ajan yalnız geliştirici isterse çalıştırır.

| Prompt | Başlamadan önce | Bitince |
|---|---|---|
| P-01 | Depo, yolunda Türkçe karakter olmayan bir klasöre alınır; Supabase bulut projesi açılır, Postgres ana sürümünün 17 olduğu doğrulanır; proje adresi ve herkese açık anahtar hazırlanır; Docker çalışır; test telefonu hazırdır | `npx --yes supabase@2.122.1 login`, ardından `npx --yes supabase@2.122.1 link --project-ref` ve proje kimliği |
| Migration ekleyen her prompt: P-03…P-09, P-11, P-12, P-14, P-15, P-17, P-19 | — | Yerelde `db reset` ve `test db` hatasız bittikten sonra `npx --yes supabase@2.122.1 db push` |
| P-05 | Kodları gönderecek Gmail hesabı açılır, uygulama şifresi alınır | `db push`'tan sonra: panele SMTP bilgileri, oturum ayarları ve iki e-posta şablonu girilir; `tool/.env` doldurulur, test hesapları eklenir |
| P-12 | — | `db push`'tan sonra: `CRON_SECRET` Edge Function ortamına, `project_url` ve `cron_secret` Vault'a girilir; `npx --yes supabase@2.122.1 functions deploy fetch-daily-puzzles`; ilk günün bulmacası istenir |
| P-19 | — | `db push`'tan sonra bugünün Queensguard bulmacası istenir |
| P-20 | Bütün migration'lar bulut projesine gönderilmiştir; bir telefon ve bir Android öykünücüsü (Pixel 7) hazırdır; geliştirici iki cihazda Selin ve Kerem hesaplarına giriş yapar | APK iki cihaza kurulur, elle denemeler yapılır (kayıt adımı P-05'te denendiği için tekrarlanmaz); ekran karşılaştırmasının sonucu P-20'nin raporunda verilir ve `docs/calisma-gunlugu.md`'ye yazılır, görüntüler depoya eklenmez; ardından panelde kredi farkının 0 olduğu sorgulanır; test hesaplarının şifreleri hocaya ayrıca verilir |

## Açık sorular

Açık soru kalmadı.
