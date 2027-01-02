---
id: P-00
baslik: Temel bağlam ve kodlama kuralları
durum: aktif
rev: 17
kod_uretir: hayir
kod_rev: 0
son_karar: D-130
kaynaklar:
  - docs/01-project-overview.md@5
  - docs/03-technical-architecture.md@26
  - docs/05-ui-ux-guidelines.md@85
  - docs/06-authentication-authorization.md@9
kapsar: [ARCH-001, ARCH-002, ARCH-003, ARCH-004, ARCH-005, ARCH-006, ARCH-007, ARCH-008, ARCH-009, ARCH-010, ARCH-011, ARCH-012, NFR-001, NFR-002, NFR-003, UX-001, UX-002, UX-003, UX-004, UX-005, UX-006, UX-007, UX-008, UX-009, UX-010, CMP-PAPER, CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-CREDIT, CMP-BUTTON-PRIMARY, CMP-BUTTON-SECONDARY, CMP-BOTTOM-NAV, CMP-BADGE, CMP-TOP-BAR, CMP-INPUT, CMP-SELECT, CMP-SEGMENT, CMP-OPTION-LIST, CMP-AVATAR, CMP-SHEET, CMP-MESSAGE, ROLE-ADMIN, ROLE-MODERATOR, ROLE-STUDENT, SEC-100, SEC-102, CMP-PAGE-SCAFFOLD, SEC-101, ARCH-013]
onkosul: []
cikti_dosyalari: []
---

# P-00 — Temel bağlam ve kodlama kuralları

<!-- PROMPT:BASLANGIC -->

## Proje

KampüsMentör, üniversite öğrencilerinin ders, ödev ve benzeri konularda birbirine yardım ederek **kredi** kazandığı, bu krediyle başkalarından yardım aldığı bir Android uygulamasıdır. Okul projesidir.

- **Kimler girer:** yalnız okul e-postası doğrulanmış öğrenciler.
- **Akış:** Öğrenci bir teklif ilanı ("yardım ediyorum") ya da talep ilanı ("yardım istiyorum") açar. Başka biri başvurur, ilan sahibi kabul eder. Kredi iş bitene kadar emanette bekler; yardımı alan onaylayınca kesintiyle yardım edene geçer.
- **Yan akışlar:** rezervasyona bağlı birebir sohbet, günlük bulmacalarla küçük kredi kazancı ve seri bonusu, bildirimler, favoriler, engelleme, şikâyet, itiraz ve moderasyon, admin ekranları.
- **Kapsam dışı:** gerçek para ve ödeme, kredinin paraya çevrilmesi, iOS ve web, grup sohbeti, dosya ve görsel gönderme, telefona anlık bildirim, Google ile giriş, hesap silme.

**Sözlük**

| Terim | Anlamı | Kodda adı |
|---|---|---|
| Kredi | Uygulama içi puan; parasal karşılığı yoktur | `balance`, `amount` |
| Cüzdan | Kullanıcının harcanabilir kredi bakiyesi | `wallets` |
| Defter | Bütün kredi hareketlerinin değişmez kaydı | `point_ledger` |
| Defter ekranı | Uygulamanın ana ekranı (SCR-028); kredi defteri değildir | `HomeScreen` |
| Emanet | Yardım tamamlanana kadar alıcıdan ayrılıp bekletilen kredi | `escrows` |
| Kesinti | Tamamlanan işlemden yakılan oran | `platform_fee_percent` |
| Teklif | "Yardım ediyorum" ilanı | `offer` |
| Talep | "Yardım istiyorum" ilanı; ekranda "İstek" | `request` |
| Rezervasyon | Bir ilana yapılan başvuru ve sonrasındaki iş | `bookings` |
| Başvuran | Rezervasyonu açan kişi | `applicant_id` |
| Alıcı | Yardımı alan, krediyi ödeyen kişi. Teklif ilanında başvuran, talep ilanında ilan sahibidir | `buyer_id` |
| Satıcı | Yardımı veren, krediyi kazanan kişi. Teklif ilanında ilan sahibi, talep ilanında başvurandır | `seller_id` |
| Seri | En az bir bulmaca kazanılan ardışık günler | `current_streak` |

**Ekranda kullanılan adlar:** ilan türü "İstek" (`request`), "Teklif" (`offer`) · yapılış şekli "Uzaktan" (`online`), "Yüz yüze" (`in_person`), "İkisi de" (`both`) · ilan durumu "Yayında" (`active`), "Duraklatıldı" (`paused`), "Kapalı" (`closed`), "Kaldırıldı" (`removed`) · sınıf "1. sınıf" … "5. sınıf", "Yüksek lisans / diğer" (6).

## Teknoloji yığını

| Katman | Seçim |
|---|---|
| İstemci | Flutter 3.47.5, Dart 3.13.4 (`sdk: ^3.13.4`); yalnız Android |
| Android'e özel kod | Java. Kotlin kodu yazılmaz (Flutter'ın ürettiği `.gradle.kts` derleme betikleri kalır) |
| Veri tabanı | Supabase Postgres; iş kuralları Postgres fonksiyonlarında |
| Kimlik doğrulama | Supabase Auth; e-posta ve şifre |
| Canlı veri | Supabase Realtime (Postgres Changes) |
| Dosya | Supabase Storage |
| Zamanlanmış işler | `pg_cron`, `pg_net` ve bir Supabase Edge Function (TypeScript) |
| E-posta | Gmail SMTP; Supabase paneline girilir |
| Durum yönetimi | `setState` ve `ChangeNotifier`; paket yok |
| Sayfa geçişi | `Navigator` ve `NavigationBar`; paket yok |

**Paketler.** Bunların dışında paket eklenmez; gerekiyorsa durulup kullanıcıya sorulur. Başka bir paketin içinden gelen (dolaylı) paket de doğrudan kullanılmaz.

| Paket | Sürüm | Ne için |
|---|---|---|
| `supabase_flutter` | ^2.18.5 | Oturum, sorgu, fonksiyon çağrısı, canlı mesaj, dosya |
| `shared_preferences` | ^2.5.6 | Yarım kalan bulmacayı telefonda saklama |
| `flutter_test` | SDK | Testler; yalnız geliştirmede |
| `flutter_lints` | ^6.0.0 | Kod denetimi; yalnız geliştirmede |

Paket kullanılmayan işler: tarihler uygulamanın kendi fonksiyonuyla yazılır; işlem anahtarı (UUID v4) `Random.secure()` ile üretilir; profil fotoğrafı `MethodChannel` üzerinden Java koduyla açılan Android dosya seçicisinden alınır; simgeler Flutter'ın `Icons` sınıfındandır.

**Ortak başlangıç.** Flutter `3.47.5` (framework revizyonu `6a19cca56475dbfba1478ee68d7bd0c2ef891da1`), Dart `3.13.4`, JetBrains Runtime JDK `25.0.3`, Gradle Wrapper `9.3.1`, Android Gradle Plugin `9.1.0`, Android compile ve target SDK `36`, Android Build Tools `36.0.0`, min SDK `24`, Node.js `24.21.0`, Supabase CLI `2.122.1`, yerel Postgres ana sürümü `17` ve Deno ana sürümü `2`. Android yerel kaynak dili Java'dır. Gradle Wrapper ve AGP Flutter komutunun sabit şablonundan gelir. Başlangıç kontrolünde `flutter doctor -v` çıktısındaki derleme JDK’sı doğrulanır. Docker çalışır durumda olmalıdır. Deponun tam yolunda Türkçe ya da başka ASCII dışı karakter bulunmaz (ör. `C:\Projeler\KampusPazar`); böyle bir karakter varsa Windows'ta kurulum dosyası derlenmez. CLI komutlarında sabit `npx --yes supabase@2.122.1` çağrılır. `supabase/config.toml`, bu CLI ile oluşturulur; `project_id = "kampusmentor"`, `[db] major_version = 17`, `[edge_runtime] deno_version = 2`. Oturum ve e-posta ayarları ilgili Auth şartnamesindeki değerlerle eklenir. Bulut projesine komut göndermeden önce proje sahibinin verdiği bağlantıda PostgreSQL ana sürümü 17 doğrulanır.

**Paket kilidi.** P-01 ile birlikte verilen `P-01-pubspec.lock` girdi dosyasının SHA-256 özeti `7b66620bed915aa5434ace9f04c7aa510af747d19108c9230aca7c20643342a4`. İçerik değiştirilmeden `frontend/pubspec.lock` dosyasına kopyalanır. `flutter pub get --enforce-lockfile` başarıyla bitmeli ve kilit özeti aynı olmalıdır. Doğrudan çözüm `supabase_flutter 2.18.6`, `shared_preferences 2.5.6` ve `flutter_lints 6.0.0`. İki uygulama aynı kilidi kullanır. Ayrı çözümleme, sürüm yükseltme veya ek bağımlılık kullanılmaz.

## Klasör yapısı ve katmanlar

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

- Ayrı bir uygulama sunucusu yoktur. Kredi ve rezervasyon durumu değiştiren her işlem bir Postgres fonksiyonu çağrısıdır.
- `screens/` altındaki klasörler: `auth`, `home`, `listings`, `bookings`, `chat`, `games`, `notifications`, `moderation`, `admin`, `economy`, `profile`.

## Mimari ve kodlama kuralları

### [ARCH-001] İş kuralları veritabanında

Kredi, emanet ve rezervasyon durumunu değiştiren bütün kurallar Postgres fonksiyonlarında uygulanır. İstemci bu kuralları yalnız kullanıcıya erken uyarı göstermek için tekrarlayabilir; sonucu belirleyen fonksiyondur.

### [ARCH-002] Tek işlem, tek transaction

Bir rezervasyon geçişinin bütün sonuçları (durum, bakiye, emanet, defter) aynı Postgres fonksiyonunda, tek transaction içinde yazılır. Biri başarısız olursa hiçbiri yazılmaz.

### [ARCH-003] Dış API yalnız sunucudan

Bulmaca kaynağına yalnız zamanlanmış Edge Function bağlanır. İstemci dış API çağırmaz.

### [ARCH-004] Paket ekleme

Her paket, hangi iş için kullanıldığıyla birlikte ilgili promptta yazar. Promptta yazmayan paket eklenmez.

### [ARCH-005] Durum yönetimi

- Yalnız bir ekranı ilgilendiren durum (form alanları, yükleniyor, hata, liste) o ekranın `State` nesnesinde `setState` ile tutulur.
- Birden çok ekranın gösterdiği bilgi (oturumdaki kullanıcı ve rolleri, bakiye, okunmamış bildirim ve mesaj sayıları) tek bir `ChangeNotifier` sahibinde tutulur. Ekranlar onu `ListenableBuilder` ile dinler; kendi kopyalarını tutmaz.

### [ARCH-006] Veritabanı değişiklikleri

Tablolar, yetki kuralları, fonksiyonlar ve trigger'lar depodaki migration dosyalarıyla oluşturulur; Supabase panelinden elle değiştirilmez.

### [ARCH-007] Katmanlar

- Çağrı yönü: `screens` ve `state` → `services` → Supabase. Ekranlar, bileşenler ve ortak durum Supabase'i doğrudan çağırmaz.
- Servis, onu kullanan ekrana ya da sınıfa kurucudan verilir. Testlerde yerine sahtesi verilir; testler ağa bağlanmaz.

### [ARCH-008] Adlandırma ve dil

- Sınıf, değişken, fonksiyon, dosya, tablo ve alan adları İngilizcedir. Ekran metinleri ve kod yorumları Türkçedir.
- Dart ve SQL dosyaları `snake_case`, sınıflar `PascalCase`, değişken ve fonksiyonlar `camelCase` yazılır. Veritabanı adları `snake_case`'tir.

### [ARCH-009] Hata yönetimi

**Hata dönüşüm sırası.** Her çağrıda `guard<T>` ve `onAuthError`, `onStorageAccessDenied`, `onAccountSuspended` geri çağrıları süre sınırını uygular: 10 saniye, profil fotoğrafının yüklenmesinde 30 saniye. Hazır `AppException` korunur. Taşıma hatası olarak yalnız `TimeoutException`, `SocketException` ve durum kodu taşımayan `AuthRetryableFetchException` ağ koduna çevrilir. Durum kodu varsa sunucuya ulaşılmıştır; bu hata öteki Auth hataları gibi ele alınır. Ardından sıra `AuthException.code`, `StorageException.statusCode` ve `PostgrestException.message/code` şeklindedir. Auth eşleyicisi çağrıya özgü ve eşzamanlıdır. Storage `401`, `403` ve `404` yanıtlarında verilen oturum denetimi bir kez beklenir; Storage, okuma izni olmayan dosyaya `404` döner. Askı hatası aynı `AppException` ile yayılır; etkin veya belirsiz oturum durumunda ilk Storage reddi `unexpected` olur. Storage `409` yanıtı `alreadyExists`, `413` ve `415` yanıtları `invalidInput` verir. PostgREST’te bilinen sabit mesaj önce, SQLSTATE eşlemesi sonra uygulanır. `22003` → `creditLimitExceeded`. Sonuç bilinmiyorsa `unexpected`. Uygulama hata kodu ekrana döner, ham SDK metni döndürülmez.

- Postgres fonksiyonları, beklenen her ret için aşağıdaki "Hata kodları" tablosundaki sabit kodlardan birini döner.
- Servis, Supabase'den gelen hatayı uygulamanın kendi hata sınıfına çevirir. Ekran bu sınıftaki koda göre görev promptunda yazan metni gösterir; karşılığı olmayan hata UX-007'deki beklenmeyen hatadır.
- Aynı kaydın ikinci kez eklenmesi (benzersizlik hatası, `23505`) hata sınıfında `alreadyExists` kodudur. Mesaj, favori ve engelleme eklerken başarı sayılır; ilanda formdaki son içerik aynı ilana güncelleme olarak gönderilir (ARCH-010); değerlendirmede UX-007'deki değişen kayıttır; şikâyette "Bunu zaten şikâyet ettin." yazar.
- Ham hata metni kullanıcıya gösterilmez.

### [ARCH-010] Zaman aşımı ve yeniden deneme

- Her istek 10 saniye içinde yanıt almazsa bağlantı hatası sayılır (UX-007). Profil fotoğrafının yüklenmesinde sınır 30 saniyedir. Uygulama kendiliğinden yeniden denemez.
- Zaman aşımına uğrayan işlem sunucuda yapılmış olabilir. Bu yüzden ilan, mesaj ve kredi düzeltme benzersiz bir işlem anahtarıyla (UUID) gönderilir; aynı anahtarla ikinci kayıt oluşmaz.
- İlan formunda ve bekleyen kaydı olmayan kredi düzeltme penceresinde anahtar açılışta üretilir. Mesaj anahtarı göndermede üretilir. Yeniden denemede ilk işlem anahtarı korunur.
- İlanda ve mesajda anahtar, kaydın `id` değeridir. Kredi düzeltmede `request_id` parametresidir.
- **İlan:** `alreadyExists` dönerse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa ilan yayınlanmış sayılır.
- **Profil fotoğrafı:** Dosyanın adı, fotoğraf seçilince bir kez üretilir. Aynı ad yeniden yüklenince Storage `409` döner; yükleme tamamlanmış sayılır. Profil güncellemesi bağlantı hatasıyla ya da beklenmeyen hatayla biterse kayıt sunucuda yapılmış olabilir: yüklenen dosya silinmez, yeniden [Kaydet] aynı dosyayı gönderir. Kesin rette dosya silinir.
- **Kredi düzeltme:** aynı `request_id` aynı kullanıcı, tutar ve gerekçeyle gelirse güncel bakiye döner. Biri farklıysa `state_changed` döner ve hiçbir şey yazılmaz; ekran güncel bakiyeyi gösterir ve pencere için yeni bir anahtar üretir. Gönderim bağlantı hatasıyla ya da beklenmeyen hatayla biterse düzeltme yapılmış olabilir: sonuç belirsizdir ve bekleyen kayıt silinmez. Kesin rette kayıt silinir.
- Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz. Eşzamanlı çağrılar işlem anahtarına göre tek sırada yürür.

### [ARCH-011] Log

Log yalnız geliştirme sürümünde yazılır. Şifre, doğrulama kodu, e-posta ve mesaj metni loglanmaz.

### [ARCH-012] Uygulama kimliği ve bağlantı bilgisi

- Android uygulama kimliği `com.kampusmentor.app`, telefonda görünen ad "KampüsMentör", ilk sürüm 1.0.0'dır.
- Supabase proje adresi ve herkese açık anahtar `frontend/lib/config.dart` dosyasında iki sabit olarak durur ve depoya yazılır. Gizli anahtar bu dosyaya girmez (SEC-102).

### [ARCH-013] Geliştiricinin yapacakları

Geliştirici, promptu çalıştıran kişidir. Bulut projesi, Supabase paneli, gizli değerler ve telefonla ilgili elle yapılan adımlar onundur.

- Elle adımı olan her görev promptunun "Çıktı" bölümünde **Geliştiricinin yapacakları** başlığı bulunur; adımlar **Başlamadan önce** ve **Bitince** diye ikiye ayrılır. Başlık yoksa o promptta geliştirici adımı yoktur.
- Bu adımları kendin yapma. "Başlamadan önce" adımları tamam değilse dur ve sor; iş bitince "Bitince" adımlarını raporunda hatırlat.

### [NFR-001] Dil, yön ve sürüm

Uygulama yalnız Türkçe ve yalnız dikey çalışır. En düşük sürüm Android 7.0'dır (API 24).

### [NFR-002] Erişilebilirlik

- Yalnız simgeden oluşan her düğmenin ekran okuyucu için, yaptığı işi söyleyen bir adı vardır (ör. "Bildirimler").
- Telefonun yazı boyutu %130 yapıldığında metinler kesilmez ve düzen taşmaz.

### [NFR-003] Bağlantısız kullanım

Uygulama çevrimdışı çalışmaz; bağlantı yoksa UX-007 uygulanır. Tek istisna, açılmış bulmacanın bağlantısız çözülebilmesidir (FR-062).

Ayrı bir performans şartı yoktur. Uzun listeler 20'şer, sohbet mesajları 30'ar yüklenir.

## İstemci kalıpları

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

**Metin ölçüsü.** Kullanıcı metninde Unicode kod noktaları sayılır. Uzunluk denetimi ve gönderimden önce yalnız baştaki ve sondaki U+0020 boşlukları silinir. Metin yeniden normalleştirilmez. Parolada boşluk silme veya normalleştirme yapılmaz. Flutter sayaç ve giriş sınırı `trimAsciiSpace(value).runes.length`, Postgres `char_length(btrim(value, ' '))` ölçüsünü kullanır. Flutter’ın grafem sayan hazır `maxLength` kısıtlaması veya UTF-16 `String.length` ile sınır koyulmaz. Düzenleme ve yapıştırmada aday değer sınırı aşıyorsa son geçerli `TextEditingValue` korunur; IME bileşimi tamamlanınca aynı kural uygulanır. Ek bağımlılık eklenmez.

| Kabul girdisi | Beklenen |
|---|---|
| `"  İ "` | `"İ"`, 1 kod noktası |
| `"İ"` | Aynı dizi, 2 kod noktası |
| `"👨‍👩‍👧‍👦"` | Aynı dizi, 7 kod noktası |
| `"   "` | Boş, 0 kod noktası |
| 79 adet `a` üzerine `"İ"` yapıştırma, sınır 80 | Aday reddedilir, önceki 79 karakter ve seçim korunur |
| Parola `" Abc1234 "` | Her iki boşluk korunur, 9 kod noktası |

Bütün görev promptları bu kalıpları hazır kabul eder.

- **`AppServices`** (`services/app_services.dart`): bütün servislerin tek örneğini taşıyan düz sınıf. `main.dart`'ta bir kez kurulur.
- **`AppState`** (`state/app_state.dart`): uygulamadaki tek `ChangeNotifier`. Oturum durumu, oturumdaki kullanıcının profili ve rolleri, bakiye, okunmamış bildirim ve mesaj sayıları, seçili sekme buradadır.
- Her ekran `AppServices services` ve `AppState state` değerlerini kurucudan alır; ekrana özel değerler (ör. `listingId`) de kurucudan verilir. Testte sahte servis, gerçek servisin sınıfını `implements` eder.
- **`guard()`** (`services/supabase_call.dart`): servislerdeki her Supabase çağrısı bundan geçer. Çağrının süresini ARCH-010’a göre sınırlar ve ARCH-009 sırasıyla `AppException(code)` üretir. Ekranlar yalnız `AppException` yakalar.
- **[SEC-101] Askı:** Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir. Her PostgREST veri isteğinden önce `check_request()` çalışır. Denetim oturum açarken, uygulama öne gelince, sohbet kanalı yeniden bağlanırken ve Storage yetki hatasından sonra yapılır. İstemci bunun için oturumlu `public.check_session()` çağırır. Backend askıdaki hesabı `account_suspended` ile reddeder. Canlı mesaj ve dosya politikaları askıdaki hesaba erişim vermeyi de derhal durdurur. Yalnız bağlantı hatası oturumu kapatmaz. `guard()` bu hatada oturum kapanışını `AppState` üzerinden bir kez başlatır.
- **Yenileme:** `ReloadOnReturn` (`widgets/reload_on_return.dart`) `State` sınıflarına eklenen bir `mixin`'dir. Ekrana başka ekrandan geri dönülünce ve ekran bir sekmeyse o sekme seçilince `reload()` çağırır (UX-008).
- **Sayfa geçişi:** `Navigator.push(MaterialPageRoute(...))`. Adlandırılmış rota kullanılmaz. Bir işlem başka bir sekmeyi açacaksa önce `popUntil((r) => r.isFirst)`, sonra `state.selectTab(...)` çağrılır.
- **Metin alanları** istemcide gönderilmeden önce kırpılır; uzunluk kırpılmış metinle denetlenir (UX-010).
- **Zaman:** Veritabanı zamanları `timestamptz`'dir; ekranda `toLocal()` ile çevrilir. Türkiye saati UTC+3'tür (UX-010).

## Veritabanı kalıpları

**Ortak kabul saati ve test verisi.** Sabit Flutter doğrulama anı `2026-12-20T11:30:00Z` (Türkiye’de 14.30), 360 × 800 mantıksal birim, DPR 1, `tr_TR`, açık tema. Sistem çubukları hariç görünümü kıyasla. %100 ölçek ekranda metin, öğe sırası, konum, ölçü ve renkler aynı olmalıdır. %130 ölçekte metinler kırpılmaz ve kaydırma ile düğmeler erişilebilir. Saat, ağ, Auth ve Storage yanıtları widget testinde sahte servis ve `DateTime Function() now` ile sağlanır. Gerçekte `DateTime.now` kullanılır. Tarih biçimleyicileri testlerde aynı saati alır.

PgTAP’ta saat kullanan gün ve teslim kuralları `private.clock_now() RETURNS timestamptz` üzerinden ortak bir saat alır. Uygulama, bu fonksiyonu yerel veritabanının `transaction_timestamp()` sonucuyla uygular. Test migration içindeki fonksiyonun gövdesi, yalnız pgTAP testinin başlattığı ve geri aldığı yerel transaction içinde veritabanı sahibi tarafından sabit UTC değerle değiştirilir. Test verileri bu anlara göre yazılır ve istemci rollerine saat belirleme yetkisi verilmez. Oyun gece yarısı `2026-12-20T20:59:59Z` ve `2026-12-20T21:00:00Z` ile sınanır. Rezervasyon teslimi `2026-12-20T11:30:00Z`, 47 saat sonrası `2026-12-22T10:30:00Z`, 49 saat sonrası `2026-12-22T12:30:00Z`. Dış servisler test sırasında çağrılmaz.

İlan fiyatı 1–2.147.483.647 kredidir. Bakiye ve saklanan işlem tutarları PostgreSQL `int`, bakiye 0–2.147.483.647 aralığındadır. Kredi farkı, toplama, çarpım ve işaret değiştirme işlemlerinde girdiler önce `bigint` olur. Düzenleme, bonus, ödül, iade ve aktarımda yeni bakiye cüzdan kilidi altında hesaplanır. Sonuç negatifse `insufficient_balance`, `int` üst sınırını aşarsa `credit_limit_exceeded` verilir. Taşma halinde bakiye, hareket, emanet, rezervasyon, bulmaca ve diğer işlem kayıtları bir bütün olarak geri alınır. `int` sınırı denetlemeden dar türe dönüşüm yapılmaz. Kullanıcı metni "Kredi tutarı desteklenen sınırı aşıyor."

- **Migration dosyaları** `supabase/migrations/` altındadır; her görev promptu kendi dosyasının adını verir. Uygulanmış migration değiştirilmez; düzeltme yeni dosyayla yapılır.
- **Yerelde deneme:** `npx --yes supabase@2.122.1 start -x postgrest` (veritabanı testleri PostgREST kullanmaz), `npx --yes supabase@2.122.1 db reset`, `npx --yes supabase@2.122.1 test db`. **Buluta gönderme:** `npx --yes supabase@2.122.1 db push`; geliştirici adımıdır, ajan yalnız geliştirici isterse çalıştırır (ARCH-013).
- **İstemcinin çağırdığı fonksiyonlar** `public`, yalnız veritabanının kullandığı yardımcılar `private` şemasındadır. `private` şeması API'ye açılmaz.
- Veri değiştiren ve başkasının verisine bakan fonksiyonlar `security definer` ve `set search_path = ''` ile yazılır; bütün adlar şemasıyla birlikte yazılır (`public.bookings`).
- Parametre adları `p_` ile başlar: `apply_booking(p_listing_id, p_price, p_note)`.
- Her fonksiyondan sonra `revoke execute on function … from public, anon, authenticated;` yazılır; çağırması gereken role `grant execute` verilir. Aksi yazmıyorsa bu rol `authenticated`'dır.
- Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.
- Yetki ve durum kontrolü, satır `for update` ile kilitlendikten **sonra** yapılır. Kilit sırası her yerde aynıdır: ilan → rezervasyon → cüzdan. Böylece iki işlem birbirini kilitlemez.
- Ret, `raise exception 'state_changed';` biçimindedir: hata mesajı, aşağıdaki sabit koddur.
- RLS politikalarında oturumdaki kullanıcı `(select auth.uid())` diye yazılır.
- Türkiye günü: `(now() at time zone 'Europe/Istanbul')::date`.

**Hata kodları**

| Kod | Ne zaman | `AppErrorCode` |
|---|---|---|
| `insufficient_balance` | bakiye yetmiyor | `insufficientBalance` |
| `price_changed` | ilanın fiyatı, başvuranın gördüğünden farklı | `priceChanged` |
| `capacity_full` | teklif ilanının kontenjanı dolu | `capacityFull` |
| `state_changed` | kayıt, işlemin beklediği durumda değil | `stateChanged` → UX-007, değişen kayıt |
| `puzzle_expired` | bulmacanın günü geçmiş | `puzzleExpired` |
| `account_suspended` | istek gönderen hesap askıda | `accountSuspended` → oturum kapanır |
| `forbidden` | işlemi yapmaya yetkisi yok; RLS reddi (`42501`) de buna çevrilir | `forbidden` → UX-007, beklenmeyen hata |
| `invalid_input` | alan kurallarına uymayan değer; kısıt ihlali (`23514`, `23502`, `22P02`) de buna çevrilir | `invalidInput` → UX-007, beklenmeyen hata |
| `credit_limit_exceeded` | int üst sınırı aşıldı; işlem geri alındı | `creditLimitExceeded` → UX-007 |
| yok | aynı kayıt zaten var; benzersizlik hatası (`23505`) buna çevrilir | `alreadyExists` → ARCH-009 |
| yok | zaman aşımı, bağlantı kurulamaması | `network` → UX-007, bağlantı yok |
| yok | diğer her şey | `unexpected` → UX-007, beklenmeyen hata |

Ekran, `invalid_input`'un kuralını göndermeden önce kendisi de denetler; bu kod yalnız istemci atlanınca görülür.

## Tasarım tokenları

Uygulama bir okul defteri sayfası gibi görünür: beyaz kareli kâğıt, mavi mürekkeple yazılmış başlıklar ve solda kırmızı kenar çizgisi. Bütün ekranlar yalnız bu tokenları kullanır; kodda sabit renk ya da ölçü yazılmaz. Koyu tema yoktur.

**Renkler**

| Token | Değer | Kullanım |
|---|---|---|
| `color.surface` | `#FFFFFF` | Kâğıt zemini, alt menü, daire ve ikincil düğme zemini |
| `color.grid` | `#EEF3FA` | Kareli kâğıt çizgileri |
| `color.margin` | `#E46A6A` | Dikey kenar çizgisi |
| `color.primary` | `#0033A0` | Mürekkep mavisi: öğe başlıkları, kredi tutarları, birincil düğme zemini, seçili sekme |
| `color.on-primary` | `#FFFFFF` | Birincil düğme metni |
| `color.note` | `#C62828` | Kırmızı kalem: bugünün tarihini taşıyan kenar notu, günün bulmacası |
| `color.error` | `#C62828` | Hata metni ve simgesi |
| `color.text` | `#222222` | Gövde metni, bölüm başlığı |
| `color.text-secondary` | `#666666` | İkincil metin, diğer kenar notları, seçili olmayan sekme |
| `color.divider` | `#C9D6EE` | Liste öğeleri arasındaki çizgi, giriş alanının çerçevesi |
| `color.nav-border` | `#E3EBF7` | Alt menünün üst çizgisi, üst çubuğun alt çizgisi |

**Yazı**

Yazı tipi Atkinson Hyperlegible Next'tir (SIL Open Font License); dosyası uygulamaya gömülür. Boyutlar Flutter'ın mantıksal birimiyledir.

| Token | Boyut | Kalınlık | Kullanım |
|---|---|---|---|
| `text.display` | 34 | 700 | Bakiye |
| `text.title` | 22 | 700 | Detay ekranının başlığı |
| `text.item` | 17 | 700 | Liste öğesi başlığı, üst çubuk başlığı |
| `text.section` | 16 | 700 | Bölüm başlığı |
| `text.body` | 16 | 400 | Gövde metni |
| `text.button` | 16 | 700 (birincil), 400 (ikincil) | Düğme |
| `text.credit` | 15 | 700 | Dairedeki kredi |
| `text.secondary` | 15 | 400 | İkincil metin |
| `text.note` | 14 | 400 | Kenar notu |
| `text.nav` | 12 | 400 | Alt menü; beş sekme sığsın diye daha küçük |

**Ölçüler**

| Token | Değer | Kullanım |
|---|---|---|
| `space.xs` · `space.sm` · `space.md` · `space.lg` · `space.xl` · `space.xxl` | 4 · 8 · 12 · 16 · 20 · 28 | Boşluklar |
| `radius.sm` | 5 | Düğme ve giriş alanı köşesi |
| `size.grid` | 20 | Kareli kâğıdın kare kenarı; çizgi kalınlığı 1 |
| `size.margin-column` | 72 | Kenar notu sütununun genişliği; kenar çizgisi sütunun sağında, kalınlığı 2 |
| `size.credit` | 38 | Kredi dairesinin çapı; çizgi kalınlığı 2 |
| `size.nav-icon` | 24 | Alt menü simgesi |

Görsel kabul için varsayılan görünüm 360 × 800 Flutter mantıksal birim, piksel oranı 1, açık tema, `tr_TR`, Türkiye yerel saati ve 20 Aralık 2026 14.30 örnek saatidir. Her iki çıktıda aynı örnek isim, tutar, tarih, rol ve ekran durumu kullanılır. Yerleşim, tokenlar, bileşen varlığı ve birebir metin %100 yazı ölçeğinde, taşma ve okunabilirlik ayrıca %130 ölçeğinde karşılaştırılır. Çıktılar farklı uygulama çalıştırmalarından karşılaştırılırken aynı Flutter SDK, `pubspec.lock` ve test verisi kullanılır.

## Ortak bileşenler

Flutter'ın hazır Material 3 bileşenleri kullanılır ve tokenlarla temalanır. Bileşenler `lib/widgets/` altındadır; sınıf adları ve kurucuları P-02'dedir.

### [CMP-PAGE-SCAFFOLD] Ortak sayfa iskeleti

Standart sayfa iskeletinin içerik başlangıcında ve sonunda `space.lg`, iki yatay kenarında `space.lg` boşluk vardır. Kenar notlu listeler yatay yerleşimde CMP-MARGIN-ROW ölçülerini kullanır. Sabit düğme alanı güvenli alanın üstünde başlar, dört kenardan `space.lg` iç boşluk alır. Birden çok düğme arasında `space.sm` bırakılır. İçerik kaydırılabilir, sabit düğme alanı yerinde kalır.

### [CMP-PAPER] Kareli zemin

- **Görünüm:** `color.surface` üzerine yatay ve dikey `color.grid` çizgileri, aralık `size.grid`.
- **Kullanım:** Bütün ekranların zemini. Kaydırınca zemin sabit kalır.

### [CMP-MARGIN-ROW] Kenar notlu satır

- **Görünüm:** Solda `size.margin-column` genişliğinde not sütunu (`text.note`), kenar çizgisi (`color.margin`), sağda içerik. İçerik solundan `space.lg`, sağından `space.xl` boşluk bırakır. Not sola yaslıdır; solunda `space.md`, sağında 6 birim boşluk vardır ve ilk satırı liste öğesinin başlığıyla aynı hizadadır.
- **Not:** satırın tarihi. İlan satırında ilanın yayın tarihidir (`created_at`). Bugünse "Bugün" ve altında saat ("14.30"), dünse "Dün", daha eskiyse gün ve ay ("18 Ara"), önceki yıllardaysa yıl da ("18 Ara 2025") yazar. Bütün ekranlarda tarihler böyle yazılır; değerlendirmenin tarihinde saat yazmaz (SCR-018).
- **Not rengi:** tarih bugünse `color.note`, değilse `color.text-secondary`.
- **Kullanım:** yalnız UX-005'teki ekranlar.

### [CMP-LIST-ITEM] Liste öğesi

- **Görünüm:** Başlık `text.item` `color.primary`; altında 2 birim boşlukla ikincil satır `text.secondary` `color.text-secondary`; sağda, satırın üstüne hizalı CMP-CREDIT. Üstten ve alttan `space.md` boşluk. Öğeler arasında 1 birimlik `color.divider` çizgisi.
- **Davranış:** Bütün satıra dokunulabilir. Uzun başlık alt satıra geçer.

### [CMP-CREDIT] Kredi dairesi

- **Görünüm:** Çapı `size.credit`; çizgisi `color.primary`, zemini `color.surface`, sayı `text.credit` `color.primary`.
- **Uzun sayı:** Dört ve daha çok haneli sayıda daire yana doğru uzar; yüksekliği değişmez.

### [CMP-BUTTON-PRIMARY] Birincil düğme

- **Görünüm:** Zemin `color.primary`, metin `text.button` 700 `color.on-primary`, köşe `radius.sm`, iç boşluk 14 × 9. Dokunma alanı en az 48 birim yüksekliğindedir.
- **Durumlar:** normal · basılı · pasif (%40 opaklık) · yükleniyor (metin yerine dönen gösterge).
- **Davranış:** Yükleniyorken ikinci dokunma yok sayılır.

### [CMP-BUTTON-SECONDARY] İkincil düğme

- **Görünüm:** Zemin `color.surface`, 1 birimlik `color.primary` çizgi, metin `text.button` 400 `color.primary`. Diğer özellikleri CMP-BUTTON-PRIMARY ile aynıdır.

### [CMP-BOTTOM-NAV] Alt menü

- **Görünüm:** Zemin `color.surface`, üstte 1 birimlik `color.nav-border` çizgi. Her sekmede simge ve altında `text.nav` ad. Seçili sekme `color.primary`, diğerleri `color.text-secondary`. Sohbet sekmesinin simgesinde okunmamış mesajların toplamı CMP-BADGE ile görünür. Güvenli alan hariç yükseklik 64 dp. Beş hücre eşit genişlikte, içlerinde simge ve etiket 4 dp aralıkla dikey ortalı. Kutu, simge ve metin aynı yatay merkezdedir. Her hücrenin tamamı dokunma alanıdır; seçili simgenin altında ek bir gösterge yoktur. Adlar her yazı ölçeğinde tek satırdır: telefonun yazı boyutu büyütülünce en uzun ad hücresine sığdığı kadar büyür, çubuğun yüksekliği değişmez.

### [CMP-BADGE] Sayı rozeti

- **Görünüm:** En az 18 × 18 birim, uçları yuvarlak; zemin `color.primary`, sayı `text.nav` 700 `color.on-primary`. Simgenin sağ üst köşesine biner; sohbet satırında sağda tek başına durur.
- **Davranış:** Sayı 0 ise görünmez, 99'dan büyükse "99+" yazar.
- **Kullanım:** bildirim zili, Sohbet sekmesi, filtre düğmesi, sohbet satırı.

### [CMP-TOP-BAR] Üst çubuk

- **Görünüm:** Zemin `color.surface`, başlık `text.item` `color.primary`, altta 1 birimlik `color.nav-border` çizgi. Çubuk %100 yazı ölçeğinde güvenli alanın altında 56 dp. Üst çubuğun ilk simgesine 4 dp sol, son eylemine 8 dp sağ pay ver. Geri simgesi olmayan sekme başlığı soldan 20 dp başlar. Düğme alanı en az 48 × 48 dp, simge 24 dp. Simge ve başlık dikey ortalanır, komşu öğeler arasında 4 dp bulunur. Başlık %100 ölçekte tek satırdır ve sığmazsa üç noktayla kısalır. %130 ölçekte başlık sarılır ve gerektiğinde çubuk yüksekliği artar. Ekran okuyucu tam başlığı okur.
- **Üç nokta menüsü:** Düğmenin ekran okuyucu adı "Diğer seçenekler"dir. Menüdeki pasif seçeneğin metni `color.text-secondary` rengindedir ve seçilemez.

### [CMP-INPUT] Giriş alanı

- **Görünüm:** Alanın adı üstte, `text.secondary` `color.text`; altında `space.xs` boşlukla alan. Zemin `color.surface`, 1 birimlik `color.divider` çerçeve, köşe `radius.sm`, yatay iç boşluk `space.md`, metin `text.body`, en az 48 birim yükseklik. Örnek metin `text.body`, yardım metni ve sayaç ("0/80") `text.note`; üçü de `color.text-secondary`. Yardım metni alanın altında solda, sayaç sağdadır; alanla araları `space.xs`. Arama alanlarında ad yerine örnek metin bulunur.
- **Durumlar:** normal · seçili (çerçeve `color.primary`) · hatalı (2 birimlik `color.error` çerçeve; alanın altında `space.xs` boşlukla, solda 18 birimlik hata simgesi ve `text.note` `color.error` hata metni, UX-002).
- **Şifre alanı:** Sağda `color.text-secondary` göz simgesi bulunur. Ekran okuyucu adı şifre gizliyken "Şifreyi göster", görünürken "Şifreyi gizle"dir.

### [CMP-SELECT] Seçim alanı

- **Görünüm:** CMP-INPUT ile aynı; sağda aşağı ok simgesi. Seçim yapılmadıysa "Seç" (`color.text-secondary`).
- **Durumlar:** normal · pasif (metin ve ok `color.text-secondary`, dokunulmaz) · hatalı (CMP-INPUT'taki gibi).
- **Davranış:** Dokununca CMP-SHEET açılır: üstte alanın adı (`text.section`), altında en az 48 birim yüksekliğinde satırlar; seçili satırın sağında onay simgesi. Satıra dokununca seçilir ve pencere kapanır. 10'dan çok seçenek varsa listenin üstünde "Ara" alanı bulunur ve yazdıkça liste süzülür; uyan yoksa "Sonuç yok." yazar.

### [CMP-SEGMENT] Yan yana seçim düğmeleri

- **Görünüm:** Bitişik 2–3 seçenek, 1 birimlik `color.primary` çerçeve, köşe `radius.sm`, yükseklik en az 48, metin `text.secondary`. Seçili olan `color.primary` zemin ve `color.on-primary` 700 metin, diğerleri `color.surface` zemin ve `color.primary` metin.
- **Durumlar:** normal · pasif (%40 opaklık; seçim görünür ama değiştirilemez).
- **Davranış:** Her zaman tam bir seçenek seçilidir.

### [CMP-OPTION-LIST] Seçenek listesi

- **Görünüm:** Üstte `text.section` başlık; altında her biri en az 48 birim yüksekliğinde, 1 birimlik `color.divider` çizgiyle ayrılan satırlar. Solda 20 birimlik yuvarlak seçim simgesi, yanında `text.body` metin, gerekiyorsa altında `text.note` `color.text-secondary` açıklama.
- **Davranış:** En çok bir seçenek seçilir; seçili simge `color.primary`. Başlangıçta seçili seçenek yoktur.
- **Kullanım:** Şikâyet nedeni ve moderatör kararı.

### [CMP-AVATAR] Profil görseli

- **Görünüm:** 44 × 44 kare, profil ekranlarında 72 × 72; köşe `radius.sm`. Fotoğraf yoksa `color.nav-border` zemin üzerinde `color.primary` 700 baş harfler; boyutu 44 birimlik görselde 16, 72 birimlikte 24.

### [CMP-SHEET] Alttan açılan pencere

- **Görünüm:** Zemin `color.surface`, üst kenarında `color.primary` çizgi. Pencere kullanılabilir genişliği doldurur ve güvenli alt alanın üstüne oturur. Üst çizgi 3 dp. Ekran perdesi %45 opaklıkta `color.text`. Pencere iç boşluğu üstte 18, yatayda ve altta 20 dp. Bölümler arası 15 dp, aynı sıradaki eşit eylemler arası 12 dp. Pencere klavyenin üstüne çıkar, içerik sığmazsa kayar.

### [CMP-MESSAGE] Kısa mesaj

- **Görünüm:** Ekranın altında 4 saniye görünen şerit; zemin `color.primary`, metin `text.body` `color.on-primary`. Hata bildiriyorsa metnin başında `color.on-primary` hata simgesi bulunur.

## Ortak arayüz kuralları

### [UX-001] Yükleniyor, boş ve hata durumları

- **Yükleniyor:** Ekranın ortasında dönen gösterge.
- **Boş:** Simge (UX-009), kısa açıklama (`text.body` `color.text`) ve varsa ilgili eylemin ikincil düğmesi; sola hizalı, araları `space.md`.
- **Hata:** Ekranın ortasında, alt alta ve ortalı: 24 birimlik `color.error` hata simgesi, hata mesajı (`text.body` `color.error`) ve ikincil "Tekrar dene" düğmesi; araları `space.md`.

### [UX-002] Form hataları

Form hatası, gönderme düğmesine basılınca ilgili alanın altında gösterilir. Girilen bilgiler silinmez.

### [UX-003] Yalnız tasarımın renkleri

Yukarıdaki renk tokenları dışında renk kullanılmaz. Hata rengi kenar notlarıyla aynı kırmızı olduğu için hata her zaman bir simgeyle birlikte gösterilir. Bulmaca tahtalarında simgeye yer olmadığından hatalı rakam ya da taç kırmızı ve altı çizili gösterilir.

### [UX-004] Platform

Hedef yalnız Android telefondur. Düzen 360 birim ve üzeri genişlik için yapılır. Uygulama adı, logo yerine "KampüsMentör" yazısıyla gösterilir (`color.primary`, 700).

### [UX-005] Kenar çizgisinin kullanıldığı ekranlar

Kenar çizgisi ve not sütunu yalnız Defter ekranında (SCR-028) ve liste ekranlarında bulunur: SCR-006, SCR-009, SCR-010, SCR-011, SCR-013, SCR-020, SCR-021, SCR-022, SCR-023. Form, detay, sohbet ve oyun ekranlarında yalnız kareli zemin vardır; içerik ekranın bütün genişliğini kullanır.

### [UX-006] Geri alınamayan işlemler

Geri alınamayan işlemden önce CMP-SHEET içinde onay sorulur: soru (`text.item` `color.primary`), varsa açıklama (`text.body` `color.text`) ve yan yana iki eşit düğme; solda ikincil [Geri dön], sağda işlemin adını taşıyan ana düğme.

### [UX-007] Her ekranda geçerli hatalar

- `creditLimitExceeded`: "Kredi tutarı desteklenen sınırı aşıyor." Formdaki sınır ihlalinde ilgili alanın altında, sunucu reddinde ortak hata ile gösterilir.
- `accountSuspended`: Hata ayrıca gösterilmez. Oturum kapanır ve yalnız giriş ekranındaki askı metni görünür (SEC-101).

Hata ekran yüklenirken olursa UX-001'deki gibi ekranın ortasında, düğmeyle başlatılan bir işlemde olursa CMP-MESSAGE ile gösterilir.

İşlem açık bir CMP-SHEET içinden başlatıldıysa ve pencere hatadan sonra açık kalıyorsa hata, CMP-MESSAGE yerine pencerenin içinde, düğmelerin hemen üstünde gösterilir: solda 18 birimlik `color.error` hata simgesi, `space.xs` boşlukla sağında `text.note` `color.error` hata metni. Hata yeni denemede kalkar. Pencere kapanıyorsa CMP-MESSAGE kullanılır.

| Durum | Metin | Sonuç |
|---|---|---|
| Bağlantı yok | "İnternet bağlantını kontrol edip tekrar dene." | işlem yapılmaz |
| Beklenmeyen sunucu hatası | "Bir şeyler ters gitti. Tekrar dene." | işlem yapılmaz |
| Kayıt işlem sırasında değişmiş (ör. ilan sahibi kabul ederken başvuran vazgeçmiş) | "Bu arada durum değişti. Ekran yenilendi." | işlem yapılmaz; ekran güncel hâliyle yeniden yüklenir |

### [UX-008] Yenileme ve sayfalama

- Ekranın verisi ekran açılınca, başka bir ekrandan geri dönülünce ve içerik aşağı çekilince yeniden yüklenir. Yenileme sürerken eski içerik ekranda kalır. Liste yenilenemezse satırlar kalır ve hata CMP-MESSAGE ile gösterilir. Formlar ve bulmaca tahtaları geri dönünce yeniden yüklenmez.
- Sayfalı listelerde sona yaklaşınca sonraki sayfa kendiliğinden yüklenir; bu sırada listenin altında dönen gösterge bulunur. Yüklenemezse yerinde "Tekrar dene" düğmesi çıkar, yüklenmiş satırlar kalır.
- Bakiye ve okunmamış sayıları ayrıca uygulama öne gelince, alt menüde sekme değişince ve kullanıcının bu bilgileri değiştiren her işleminden sonra yenilenir.
- Kendiliğinden güncellenen tek ekran açık sohbettir (FR-053).

### [UX-009] Simgeler

Simgeler Flutter'ın `Icons` sınıfındandır. Seçili ve seçili olmayan sekmede aynı simge kullanılır, yalnız rengi değişir. Boş durum simgesi 48 birim ve `color.text-secondary`, diğerleri 24 birimdir.

| Yer | Simge |
|---|---|
| Sekmeler: Defter · İlanlar · Rezervasyon · Sohbet · Profil | `menu_book_outlined` · `search` · `handshake_outlined` · `chat_bubble_outline` · `person_outline` |
| Bildirim zili · üç nokta · geri · sağ ok · seçim alanının oku | `notifications_outlined` · `more_vert` · `arrow_back` · `chevron_right` · `expand_more` |
| Hata · onay · yapılmış adım · yapılmamış adım | `error_outline` · `check` · `check_circle` · `radio_button_unchecked` |
| Seçenek listesi: seçili değil · seçili | `radio_button_unchecked` · `radio_button_checked` |
| Filtre · ekle · gönder · yenile · hepsini okundu işaretle | `tune` · `add` · `send` · `refresh` · `done_all` |
| Şifreyi göster · gizle | `visibility_outlined` · `visibility_off_outlined` |
| Favori: değil · favoride | `favorite_border` · `favorite` |
| Yıldız: boş · dolu | `star_border` · `star` |
| E-postanı doğrula · fotoğraf seç · rezervasyondan sohbete geçiş | `mail_outline` · `photo_camera_outlined` · `chat_bubble_outline` |
| Günün bulmacası · Sudoku · Mini Sudoku · rakam silme tuşu | `extension_outlined` · `grid_on` · `grid_view` · `backspace_outlined` |
| Profil menüsü: Kredi hareketleri · İlanlarım · Favoriler · Değerlendirmelerim · Engellenenler | `receipt_long_outlined` · `list_alt` · `favorite_border` · `star_border` · `block` |
| Profil menüsü: Şikâyetler ve itirazlar · Kullanıcılar · Ekonomi ayarları · İstatistikler · Çıkış yap | `flag_outlined` · `group_outlined` · `tune` · `bar_chart` · `logout` |
| Boş durum: Defter · İlanlar ve İlanlarım · Rezervasyonlarım · Sohbetler · Bildirimler | `menu_book_outlined` · `search_off` · `handshake_outlined` · `chat_bubble_outline` · `notifications_none` |
| Boş durum: Favoriler · Kredi hareketleri · Engellenenler · Şikâyetler ve itirazlar · Kullanıcılar · değerlendirmeler | `favorite_border` · `receipt_long_outlined` · `block` · `flag_outlined` · `person_search_outlined` · `star_border` |

Queensguard'ın tacı hazır simge değildir; uygulamada çizilir ve oyun listesinde de kullanılır.

**Uygulama simgesi:** `color.surface` zemin üzerinde `color.grid` kareli çizgiler ve ortada `color.primary` 700 "K" harfi.

### [UX-010] Metin, saat ve puan biçimi

- Girilen metnin başındaki ve sonundaki boşluklar kaydedilmez; uzunluk sınırı kalan metne uygulanır. Şifreye dokunulmaz.
- Tarih ve saatler telefonun yerel saatiyle gösterilir. Günün bulmacası, seri ve bu hafta yardım edilen kişi sayısı Türkiye saatine göre hesaplanır.
- Puan ortalaması her zaman tek ondalıkla ve virgülle yazılır: "4,8", "5,0".

Ekran tanımlarında köşeli parantez içindeki ad düğmedir; orta nokta (·) öğeleri yukarıdan aşağıya ayırır. "Mesaj", CMP-MESSAGE ile ekranın altında gösterilir. Hata metinleri alanın altındadır (UX-002).

## Navigasyon ve ekranlar

Her ekran 360 × 800 dp ve 14.30 kabul saatiyle aşağıdaki örnek veriyi kullanır. Sayfalarda gerçek kullanıcı verisi ve resim yoktur; avatar baş harflerle gösterilir. Adı verilmemiş alanlar, ilgili ekran promptundaki örnek ve varsayılan değeri alır. A = “Calculus 1-2 eğitimi veriyorum”, satıcı Selin Koç, Matematik 4. sınıf, 30 kredi, Yüz yüze, konum “Merkez kütüphane, 2. kat”, kategori Dersler › Matematik, 20 Aralık 12.10. B = “Java ödevinde hata ayıklama”, sahibi Elif Aydın, Bilgisayar Mühendisliği 3. sınıf, 20 kredi, Uzaktan, Dersler › Programlama, 20 Aralık 13.05. Süreç testleri için her rol ve durum kendi kopyasında açılır. Ekrana uygulanabilir ilk yükleme, bağlantı hatası, boş, başarı ve yenileme durumları kendi tanımıyla sınanır. Ortak hata senaryosunda çağrı `network` sonucuyla biter, [Tekrar dene] aynı çağrıyı başlatır. Ekranın belirttiği yerel durum ve metinler ortak bileşenin üstünde önceliklidir.

Alt menüde beş sekme vardır; adlar sırasıyla: Defter (SCR-028), İlanlar (SCR-006), Rezervasyon (SCR-011), Sohbet (SCR-013), Profil (SCR-018). Giriş yapan kullanıcı Defter ekranıyla başlar.

- Oyunlar (SCR-015) Defter ekranındaki günün bulmacası satırından açılır.
- Bildirimler (SCR-022) üstteki zil simgesinden açılır; zilde okunmamış sayısı görünür.
- Moderasyon ve yönetim ekranları Profil'den açılır. "Moderasyon" bölümünü (Şikâyetler ve itirazlar, Kullanıcılar) moderatör ve admin, "Yönetim" bölümünü (Ekonomi ayarları, İstatistikler) yalnız admin görür. Öğrenci hiçbirini görmez.
- Android geri tuşu, başka bir sekmedeyken Defter'e döner; Defter'deyken uygulamadan çıkar.
- Sekme değişince ekranlardaki seçimler korunur (ör. İlanlar'daki filtreler); Defter'den istekler açılınca İlanlar'daki arama ve filtreler temizlenir (SCR-028).

```mermaid
flowchart LR
    SCR-001[Giriş] --> SCR-028[Defter]
    SCR-028 --> SCR-006[İlanlar]
    SCR-028 --> SCR-007
    SCR-028 -- Yardım iste --> SCR-008
    SCR-028 -- günün bulmacası --> SCR-015
    SCR-001 --> SCR-002[Kayıt] --> SCR-003[E-postanı doğrula] -- doğru kod --> SCR-028
    SCR-001 --> SCR-004[Şifremi unuttum] --> SCR-005[Yeni şifre] --> SCR-001
    SCR-006 --> SCR-007[İlan detayı] --> SCR-012[Rezervasyon detayı]
    SCR-006 --> SCR-008[İlan oluştur]
    SCR-011[Rezervasyonlarım] --> SCR-012 --> SCR-014[Sohbet]
    SCR-013[Sohbetler] --> SCR-014
    SCR-015[Oyunlar] --> SCR-016[Sudoku]
    SCR-015 --> SCR-017[Queensguard]
    SCR-018[Profil] --> SCR-019[Profili düzenle]
    SCR-007 -- Düzenle --> SCR-008
    SCR-018 --> SCR-009[İlanlarım] --> SCR-007
    SCR-009 --> SCR-008
    SCR-018 --> SCR-010[Favoriler]
    SCR-018 --> SCR-020[Kredi hareketleri] --> SCR-012
    SCR-018 --> SCR-021[Engellenenler] --> SCR-018
    SCR-018 --> SCR-023[Şikâyetler ve itirazlar] --> SCR-024[İnceleme]
    SCR-024 -- itirazda, salt okunur --> SCR-014
    SCR-018 --> SCR-025[Ekonomi ayarları]
    SCR-018 --> SCR-026[İstatistikler]
    SCR-018 --> SCR-027[Kullanıcılar]
```

| Kimlik | Ekran | Sınıf | Dosya (`lib/screens/` altında) | Yazıldığı prompt |
|---|---|---|---|---|
| SCR-001 | Giriş | `LoginScreen` | `auth/login_screen.dart` | P-05 |
| SCR-002 | Kayıt | `RegisterScreen` | `auth/register_screen.dart` | P-05 |
| SCR-003 | E-postanı doğrula | `VerifyEmailScreen` | `auth/verify_email_screen.dart` | P-05 |
| SCR-004 | Şifremi unuttum | `ForgotPasswordScreen` | `auth/forgot_password_screen.dart` | P-05 |
| SCR-005 | Yeni şifre | `NewPasswordScreen` | `auth/new_password_screen.dart` | P-05 |
| SCR-006 | İlanlar | `ListingsScreen` | `listings/listings_screen.dart` | P-09 |
| SCR-007 | İlan detayı | `ListingDetailScreen` | `listings/listing_detail_screen.dart` | P-09 |
| SCR-008 | İlan oluştur / düzenle | `ListingFormScreen` | `listings/listing_form_screen.dart` | P-09 |
| SCR-009 | İlanlarım | `MyListingsScreen` | `listings/my_listings_screen.dart` | P-09 |
| SCR-010 | Favoriler | `FavoritesScreen` | `listings/favorites_screen.dart` | P-18 |
| SCR-011 | Rezervasyonlarım | `BookingsScreen` | `bookings/bookings_screen.dart` | P-10 |
| SCR-012 | Rezervasyon detayı | `BookingDetailScreen` | `bookings/booking_detail_screen.dart` | P-10 |
| SCR-013 | Sohbetler | `ConversationsScreen` | `chat/conversations_screen.dart` | P-11 |
| SCR-014 | Sohbet | `ChatScreen`; itiraz incelemesi `DisputeChatScreen` | `chat/chat_screen.dart`, `chat/dispute_chat_screen.dart` | P-11, P-14 |
| SCR-015 | Oyunlar ve seri | `GamesScreen` | `games/games_screen.dart` | P-12 |
| SCR-016 | Sudoku (9×9 ve 6×6) | `SudokuScreen` | `games/sudoku_screen.dart` | P-12 |
| SCR-017 | Queensguard | `QueensguardScreen` | `games/queensguard_screen.dart` | P-19 |
| SCR-018 | Profil | `ProfileScreen` (kendi), `UserProfileScreen` (başkasının) | `profile/profile_screen.dart`, `profile/user_profile_screen.dart` | P-07 |
| SCR-019 | Profili düzenle | `EditProfileScreen` | `profile/edit_profile_screen.dart` | P-07 |
| SCR-020 | Kredi hareketleri | `LedgerScreen` | `economy/ledger_screen.dart` | P-06 |
| SCR-021 | Engellenenler | `BlockedUsersScreen` | `moderation/blocked_users_screen.dart` | P-16 |
| SCR-022 | Bildirimler | `NotificationsScreen` | `notifications/notifications_screen.dart` | P-13 |
| SCR-023 | Şikâyetler ve itirazlar | `ModerationScreen` | `moderation/moderation_screen.dart` | P-14 |
| SCR-024 | İnceleme | `ReportReviewScreen` (şikâyet), `DisputeReviewScreen` (itiraz) | `moderation/report_review_screen.dart`, `moderation/dispute_review_screen.dart` | P-14 |
| SCR-025 | Ekonomi ayarları | `EconomySettingsScreen` | `economy/economy_settings_screen.dart` | P-06 |
| SCR-026 | İstatistikler | `StatsScreen` | `admin/stats_screen.dart` | P-17 |
| SCR-027 | Kullanıcılar | `UsersScreen` | `admin/users_screen.dart` | P-15 |
| SCR-028 | Defter (ana ekran) | `HomeScreen` | `home/home_screen.dart` | P-13 |

Bir ekranın açtığı ekran henüz yazılmadıysa o düğme, satır ya da menü seçeneği konmaz; ekranı yazan prompt bağlantıyı kendisi ekler.

## Roller ve yetki

| Kimlik | Rol | Açıklama |
|---|---|---|
| ROLE-ADMIN | Admin (`admin`) | Sistem yöneticisi; ekonomi ayarları, rol atama, kredi düzeltme, istatistikler ve moderatörün bütün işleri |
| ROLE-MODERATOR | Moderatör (`moderator`) | Admin tarafından seçilen güvenilir öğrenci; şikâyetleri ve itirazları çözer, ilan kaldırır, kullanıcı askıya alır |
| ROLE-STUDENT | Öğrenci (`student`) | E-postası doğrulanmış kullanıcı; ilan, rezervasyon, sohbet, oyun, değerlendirme, şikâyet |

- Roller `user_roles` tablosundadır; bir kullanıcının birden fazla rolü olabilir. Moderatör ve admin kendi işlemlerinde öğrenciyle aynı haklara sahiptir.
- Yetki tablolarında ✓ "giriş yapmış ve o rolü taşıyan herkes", ✗ "hiçbir durumda" demektir.
- E-postasını doğrulamamış kullanıcı ayrı bir rol değildir; giriş yapamaz.

### [SEC-100] Yetki backend'de zorlanır

Matrisin her satırı RLS politikasıyla, her durum geçişi ilgili Postgres fonksiyonunun içindeki kontrolle zorlanır. İstemcide buton ya da ekran gizlemek yalnız kullanıcı deneyimi içindir.

`messages` tablosunun RLS politikası yalnız sohbetin katılımcılarına izin verir. Moderatör ve admin, katılımcısı olmadıkları mesajları yalnız `get_dispute_messages` ve `get_reported_message` fonksiyonlarıyla okur (SEC-005).

### [SEC-102] Gizli bilgiler

Supabase'in gizli anahtarı istemci kodunda ve depoda bulunmaz; yalnız sunucu tarafında kullanılır. İstemci yalnız herkese açık anahtarı kullanır.

Admin ve test hesaplarının şifreleri de depoya ve README'ye yazılmaz; kurulum betiği onları çalıştıranın bilgisayarından okur.

## Çalışma kuralları

- Bu belgede ya da görev promptunda yazmayan bir özelliği ekleme; gerekli görüyorsan öner, uygulama.
- Belirsiz bir noktada varsayım yapman gerekirse varsayımı raporunda açıkça yaz. Kullanıcıya görünen bir metin ya da kural eksikse uydurma, sor.
- Görev promptunun "Çıktı" bölümünde sayılmayan dosyaları değiştirme; değiştirmen gerekiyorsa nedenini raporla. Yalnız `frontend/`, `supabase/` ve `tool/` altına yaz. İki kök çıktı istisnası vardır: P-01 için `.gitignore`, P-20 için teslim kurulum kılavuzu.
- Her görevin sonunda çalıştır ve sonucunu raporla: `flutter analyze` (uyarısız), `flutter test`; veritabanı değiştiyse `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db`.
- Testler ağa bağlanmaz: ekran testleri sahte servisle, veritabanı testleri yerel Supabase'de pgTAP ile yapılır.
- "elle" yazan kabul maddelerini çalışan uygulamada dene; deneyemediğini raporla.

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Metin, saat ve puan biçimi (UX-010), geri tuşu, kısa mesajın süresi |
| 3 | 2026-12-22 | D-011, D-015, D-019 | `alreadyExists` hata kodu, değerlendirme tarihinin saatsiz yazılması, Defter'den istekler açılınca filtrelerin temizlenmesi |
| 4 | 2026-12-23 | D-022 | İşlem anahtarının üretildiği an; içerik değişince ilanın güncellenmesi ve kredi düzeltmenin reddi |
| 5 | 2026-12-25 | D-26, D-27, D-28, D-31, D-32 | Yetki, oturum, yeniden deneme, görsel kabul ve yazma kapsamı |
| 6 | 2026-12-26 | D-033, D-034, D-036, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin elle yaptığı adımların kuralı (ARCH-013) |
| 8 | 2026-12-26 | D-044 | Deponun klasör yolu; ARCH-009 maddeleri tek listede |
| 9 | 2026-12-26 | D-047, D-048 | Alt menü adları tek satır; bileşenlerin yazı biçimleri ve pasif düğmenin opaklığı |
| 10 | 2026-12-26 | D-049, D-050 | Listede yenileme hatası; kenar notu, kredi, avatar ve yükleme hatasının görünümü |
| 11 | 2026-12-26 | D-056 | Yerel Supabase'i başlatma komutu |
| 12 | 2026-12-28 | D-066 | Durum kodu taşıyan Auth hatası bağlantı hatası sayılmaz |
| 13 | 2026-12-28 | D-069 | Açık pencerede işlem hatasının yeri |
| 14 | 2026-12-28 | D-070, D-072 | Fotoğraf yüklemenin süresi ve belirsiz sonucu; okunamayan dosyada askı denetimi |
| 15 | 2026-12-28 | D-074, D-075 | Profil güncellemesinin beklenmeyen hatasında fotoğraf; askıda ayrıca hata gösterilmemesi |
| 16 | 2026-12-30 | D-085 | Yan yana seçim düğmelerinin pasif görünümü; üç nokta menüsünün adı ve pasif seçeneği |
| 17 | 2027-01-01 | D-120 | Kredi düzeltmede beklenmeyen hatanın belirsiz sonuç sayılması |

## Çalıştırma günlüğü

Bu prompt tek başına çalıştırılmaz.
