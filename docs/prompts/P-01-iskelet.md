---
id: P-01
baslik: Proje iskeleti ve Supabase bağlantısı
durum: aktif
rev: 11
kod_rev: 11
son_karar: D-106
kaynaklar:
  - docs/01-project-overview.md@4
  - docs/03-technical-architecture.md@22
  - docs/05-ui-ux-guidelines.md@64
  - docs/06-authentication-authorization.md@8
kapsar: [NFR-001, ARCH-004, ARCH-007, ARCH-009, ARCH-010, ARCH-011, ARCH-012, SEC-102, ARCH-013, UX-011]
onkosul: [P-00]
cikti_dosyalari:
  - .gitignore
  - frontend/pubspec.yaml
  - frontend/pubspec.lock
  - frontend/analysis_options.yaml
  - frontend/android/app/build.gradle.kts
  - frontend/android/app/src/main/AndroidManifest.xml
  - frontend/android/app/src/main/java/com/kampusmentor/app/MainActivity.java
  - frontend/lib/main.dart
  - frontend/lib/app.dart
  - frontend/lib/config.dart
  - frontend/lib/services/app_exception.dart
  - frontend/lib/services/supabase_call.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/state/app_state.dart
  - frontend/lib/theme/turkish_localizations.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/test/services/supabase_call_test.dart
  - frontend/test/theme/turkish_localizations_test.dart
  - frontend/test/screens/home/home_shell_test.dart
  - supabase/.gitignore
  - supabase/config.toml
---

# P-01 — Proje iskeleti ve Supabase bağlantısı

<!-- PROMPT:BASLANGIC -->

## 1. Görev

`frontend/` altında çalışan boş bir Flutter uygulaması, depo kökünde Supabase klasörü kur. Uygulama Supabase'e bağlanır ve beş sekmeli boş kabuğu gösterir. Görünüş (renk, yazı, bileşen) P-02'nin, giriş ekranları P-05'in işidir.

Başlangıç girdileri P-00’daki sabit araç zinciri, `P-01-pubspec.lock` ve kullanıcının Supabase bulut projesidir. Kilit dosyasının içeriği P-01 paketinin parçasıdır.

## 2. Bağlam

Proje iskeleti ortak klasör düzenini, `guard()` fonksiyonunu, `AppServices` ve `AppState` sınıflarını tanımlar. Modüller bu sözleşmeyi kullanır.

## 3. Veri modeli

Bu promptta tablo yok. Yalnız `npx --yes supabase@2.122.1 init` ile `supabase/config.toml` oluşur; tablolar P-03'tedir.

## 4. İş kuralları

1. **[ARCH-012]** Android uygulama kimliği `com.kampusmentor.app`, telefonda görünen ad "KampüsMentör", sürüm `1.0.0+1`.
2. **[NFR-001]** Uygulama yalnız Türkçe ve yalnız dikey çalışır; en düşük sürüm Android 7.0'dır (API 24).
3. **[ARCH-012]** Supabase adresi ve herkese açık anahtar `lib/config.dart` içinde iki sabittir. Değerleri çalıştırmadan önce kullanıcıdan al; uydurma. **[SEC-102]** Gizli anahtar bu dosyaya ve depoya girmez.
4. **[ARCH-010]** Her istek 10 saniyede sonuçlanmazsa bağlantı hatasıdır; daha uzun sürebilen çağrı kendi sınırını verir. Uygulama kendiliğinden yeniden denemez; `supabase_flutter`'ın varsayılan yeniden denemesi kapatılır.
5. **[ARCH-011]** Log yalnız geliştirme sürümünde (`kDebugMode`) yazılır. Şifre, doğrulama kodu, e-posta ve mesaj metni loglanmaz.

**Proje kurulumu**

1. Depo kökünde: `flutter create --project-name kampusmentor --org com.kampusmentor --platforms=android --android-language=java frontend`
2. `frontend/android/app/build.gradle.kts`: `namespace` ve `applicationId` değerleri `com.kampusmentor.app`, `minSdk = 24`. `compileSdk = 36`, `targetSdk = 36` ve `buildToolsVersion = "36.0.0"`.
3. `MainActivity.java` dosyasını `java/com/kampusmentor/app/` klasörüne taşı ve `package com.kampusmentor.app;` yap; boş kalan eski klasörü sil.
4. `android/app/src/main/AndroidManifest.xml`: `android:label="KampüsMentör"`, etkinliğe `android:screenOrientation="portrait"`, en üste `<uses-permission android:name="android.permission.INTERNET"/>`. (Flutter bu izni yalnız geliştirme sürümüne koyar; kurulum dosyasında da gerekir.)
5. `pubspec.yaml`: `sdk: ^3.13.4`, P-00'daki paketler ve sürümleri; `cupertino_icons` ve örnek sayaç kodu kaldırılır. `analysis_options.yaml` `package:flutter_lints/flutter.yaml` dosyasını içerir. `flutter --version` ile Flutter 3.47.5 ve Dart 3.13.4 değerlerini doğrula. `P-01-pubspec.lock` dosyasını içerik değiştirmeden `frontend/pubspec.lock` olarak kopyala. P-00’daki SHA-256 özetiyle doğrula. `frontend/` içinde `flutter pub get --enforce-lockfile` çalıştır, kilit özeti ve doğrudan paket sürümlerini raporla. Bu çözümleme ve APK doğrulaması başarı ölçütüdür.
6. **[UX-011]** `MaterialApp` yalnız `Locale('tr', 'TR')` dilini destekler. `flutter_localizations` eklenmez (paket listesinde yoktur). Flutter'ın kendiliğinden gösterdiği ya da ekran okuyucuya söylediği metinler, `lib/theme/turkish_localizations.dart` dosyasında `DefaultMaterialLocalizations`'tan türeyen sınıfla Türkçe yazılır:

   | `MaterialLocalizations` üyesi | Metin |
   |---|---|
   | `backButtonTooltip` · `closeButtonTooltip` | "Geri" · "Kapat" |
   | `cutButtonLabel` · `copyButtonLabel` · `shareButtonLabel` · `pasteButtonLabel` · `selectAllButtonLabel` | "Kes" · "Kopyala" · "Paylaş" · "Yapıştır" · "Tümünü seç" |
   | `moreButtonTooltip` (metin menüsünde sığmayanları açan üç nokta düğmesi) | "Diğer" |
   | `tabLabel` | "Sekme 1 / 5" (sıra / sekme sayısı) |
   | `refreshIndicatorSemanticLabel` | "Yenile" |
   | `dialogLabel` ve `bottomSheetLabel` | "Pencere" |
   | `scrimLabel` · `scrimOnTapHint` | "Arka plan" · "Pencereyi kapat" |
   | `modalBarrierDismissLabel` | "Kapat" |

   Aynı dosyada, `DefaultCupertinoLocalizations`'ı `tr` dili için yükleyen ikinci bir `LocalizationsDelegate` bulunur; uygulama Cupertino bileşeni göstermediği için metinleri çevrilmez. İki delege de `MaterialApp.localizationsDelegates` listesindedir. İkincisi olmazsa Flutter, `tr_TR` dilinin desteklenmediğini hata olarak bildirir ve widget testleri geçmez.
7. Depo kökünde `npx --yes supabase@2.122.1 init`. Üretilen `supabase/config.toml`'da `project_id = "kampusmentor"`, `[db] major_version = 17` ve `[edge_runtime] deno_version = 2`.
8. `flutter doctor -v` ile derleme JDK’sının JetBrains Runtime 25.0.3 olduğunu, şablonda Gradle Wrapper 9.3.1 ve AGP 9.1.0 kullanıldığını doğrula. Doğrulama başarısızsa ortam hatasını raporla; JDK kurma, şablon veya Gradle sürümü değiştirme.

## 5. Ekranlar

Yalnız geçici kabuk vardır: `lib/screens/home/home_shell.dart`, `HomeShell`.

- Altta beş sekmeli `NavigationBar`: Defter, İlanlar, Rezervasyon, Sohbet, Profil; simgeler P-00'daki UX-009 tablosundan.
- İskeletin her sekmesinde ortalanmış sekme adı bulunan boş bir sayfa vardır. Sekme ekranlarının sahipleri P-00 ekran kataloğunda belirtilir.
- Seçili sekme `AppState.selectedTab` değeridir; başlangıçta 0 (Defter).
- Sekmeler `IndexedStack` içinde durur; bir sekme ilk kez seçilince kurulur ve sonra durumu korunur.
- Başka bir sekmedeyken Android geri tuşu Defter sekmesine, Defter'deyken uygulamadan çıkar.

Yükleniyor, boş ve hata durumları bu kabukta yoktur.

## 6. Yetkilendirme

Bu promptta yetki kuralı yok. İstemci yalnız herkese açık anahtarı kullanır (SEC-102).

## 7. Backend iletişimi

`main.dart`:

```dart
await Supabase.initialize(
  url: supabaseUrl,
  publishableKey: supabasePublishableKey,
  postgrestOptions: const PostgrestClientOptions(
    retryEnabled: false,
    requestTimeout: Duration(seconds: 10),
  ),
);
```

`lib/services/app_exception.dart`:

```dart
enum AppErrorCode {
  network, unexpected, stateChanged, forbidden, invalidInput, accountSuspended,
  insufficientBalance, priceChanged, capacityFull, puzzleExpired, alreadyExists,
  creditLimitExceeded,
}

class AppException implements Exception {
  const AppException(this.code);
  final AppErrorCode code;
}
```

`lib/services/supabase_call.dart`: `Future<T> guard<T>(Future<T> Function() call, {AppErrorCode? Function(AuthException)? onAuthError, Future<void> Function()? onStorageAccessDenied, void Function()? onAccountSuspended, Duration timeout = const Duration(seconds: 10)})`. Çağrıyı `timeout` ile sınırlar. Bilinen `AppException` korunur. Ardından:

| Gelen hata | `AppErrorCode` |
|---|---|
| `TimeoutException`, `SocketException`, `statusCode` değeri boş olan `AuthRetryableFetchException` | `network` |
| `AuthException`; `statusCode` değeri dolu olan `AuthRetryableFetchException` da buradadır | `onAuthError` çağır; null sonuçta `unexpected` |
| `StorageException.statusCode` `401` / `403` / `404` | Varsa `onStorageAccessDenied` bir kez beklenir. Askı `AppException(accountSuspended)` aynen yayılır; aksi halde `unexpected` |
| `StorageException.statusCode` `409` | `alreadyExists` |
| `StorageException.statusCode` `413` / `415` | `invalidInput` |
| Diğer `StorageException` | `unexpected` |
| `PostgrestException`, `message` P-00'daki sabit kodlardan biri | o kodun karşılığı |
| `PostgrestException`, `code` `42501` | `forbidden` |
| `PostgrestException`, `code` `23514`, `23502` ya da `22P02` | `invalidInput` |
| `PostgrestException`, `code` `23505` | `alreadyExists` |
| `PostgrestException`, `code` `22003` | `creditLimitExceeded` |
| diğer her şey | `unexpected` |

- `accountSuspended` olduğunda `guard()`, kendisine verilmiş `onAccountSuspended` geri çağrısını da çalıştırır. Geri çağrıyı P-05 bağlar.
- Doğrudan `http` bağımlılığı, tür adı karşılaştırması, hata metninde serbest arama veya bağlantı ön testi kullanılmaz. Auth özel eşleyicisi, Storage ön denetiminin sırası ve tanınmayan hata ayrı birim testleridir. `accountSuspended` üretildiğinde ortak geri çağrı yalnız hatayı ilk üreten çağrıda tetiklenir.
- Geliştirme sürümünde hatanın yalnız türü ve kodu loglanır.

`AppServices` bu promptta boştur; servisler eklendikçe alan kazanır. `AppState` yalnız `int selectedTab` ve `void selectTab(int index)` içerir.

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter` (bağlantı), `shared_preferences` (bu promptta yalnız bağımlılık olarak eklenir), `flutter_test`, `flutter_lints`.
- Kotlin dosyası oluşturulmaz. iOS, web ve masaüstü klasörleri oluşturulmaz.
- İskelet bu prompttaki `flutter create` komutuyla kurulur. Başka bir proje iskeleti veya arşiv dalındaki uygulama kodu kullanılmaz.
- Depo kökündeki `.gitignore`'a `node_modules/`, `supabase/.temp/`, `supabase/.branches/`, `*.env` ve `.env` eklenir; Flutter'ın ürettiği `frontend/.gitignore` kalır.

## 9. Kapsam dışı

- Tema, yazı tipi, ortak bileşenler ve uygulama simgesi (P-02); tablolar (P-03); giriş ve oturum (P-05).
- E-posta ayarları (P-05), zamanlanmış görevler (P-08, P-12).
- Kurulum dosyasını imzalama anahtarı: Flutter'ın varsayılan geliştirme anahtarı kalır; uygulama mağazaya yüklenmeyecektir.

## 10. Çıktı

- `frontend/` Flutter projesi; `pubspec.yaml` ve `pubspec.lock`, `lib/main.dart`, `lib/app.dart`, `lib/config.dart`, `lib/services/app_exception.dart`, `lib/services/supabase_call.dart`, `lib/services/app_services.dart`, `lib/state/app_state.dart`, `lib/theme/turkish_localizations.dart`, `lib/screens/home/home_shell.dart`
- `supabase/config.toml`, kökte güncellenmiş `.gitignore`
- Testler: `test/services/supabase_call_test.dart`, `test/theme/turkish_localizations_test.dart`, `test/screens/home/home_shell_test.dart`
- Bitince: analiz ve test sonuçlarını, kullanılan Java ve Gradle sürümünü, yapılan varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce**

1. Depoyu, tam yolunda Türkçe ya da başka ASCII dışı karakter olmayan bir klasöre koy (ör. `C:\Projeler\KampusPazar`).
2. Supabase'de ücretsiz bulut projesini aç; panelden Postgres ana sürümünün 17 olduğunu doğrula.
3. Proje adresini ve herkese açık anahtarı hazırla; ikisi `lib/config.dart` dosyasına yazılacaktır.
4. Docker'ı çalıştır, test telefonunu bilgisayara bağla.

**Bitince**

1. Supabase hesabına giriş yap: `npx --yes supabase@2.122.1 login`.
2. Depoyu bulut projesine bağla: `npx --yes supabase@2.122.1 link --project-ref PROJE_KIMLIGI`. `PROJE_KIMLIGI` yerine proje adresinin `https://` ile `.supabase.co` arasındaki bölümünü yaz.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | Uygulama bir telefonda ya da öykünücüde açılır; altta beş sekme görünür ve Defter seçilidir | elle |
| 2 | Sekmeye dokununca içerik değişir; başka sekmedeyken geri tuşu Defter'e döner | widget testi |
| 3 | Geri düğmesinin ekran okuyucu adı "Geri"dir; metin menüsünde yalnız "Kes", "Kopyala", "Paylaş", "Yapıştır" ve "Tümünü seç" bulunabilir, sığmayanları açan düğmenin ekran okuyucu adı "Diğer"dir | widget testi |
| 4 | Telefon yan çevrilince ekran dönmez | elle |
| 5 | Kurulu uygulamanın adı "KampüsMentör", kimliği `com.kampusmentor.app`'tir | elle |
| 6 | 10 saniyeden, sınırı verilen çağrıda o süreden uzun süren çağrı `network` koduyla biter ve ikinci kez gönderilmez | birim testi |
| 7 | `state_changed` mesajlı `PostgrestException` `stateChanged` koduna, bilinmeyen mesajlı olan `unexpected` koduna çevrilir | birim testi |
| 8 | `account_suspended` hatasında `onAccountSuspended` bir kez çağrılır | birim testi |
| 9 | `flutter build apk --release` hatasız biter ve kurulan sürüm internete bağlanır | elle |
| 10 | Depoda `.kt` uzantılı dosya ve gizli anahtar yoktur | elle |
| 11 | `23505` kodlu `PostgrestException` `alreadyExists` koduna çevrilir | birim testi |
| 12 | Sabit araç zinciri ve `flutter pub get --enforce-lockfile` doğrulanır. Ortak `pubspec.lock` özeti P-00 ile, doğrudan sürümler kilitle aynıdır. | komut çıktısı |
| 13 | Uygulama `tr_TR` diliyle yerelleştirme hatası vermeden açılır; alttan açılan pencerenin ekran okuyucu metinleri "Pencere", "Arka plan" ve "Pencereyi kapat"tır | widget testi |
| 14 | Durum kodu 500 olan `AuthRetryableFetchException` `unexpected` koduna, durum kodu olmayan `network` koduna çevrilir | birim testi |
| 15 | Storage’ın `401`, `403` ve `404` yanıtları oturum denetimini bir kez başlatır; `409` `alreadyExists`, `413` ve `415` `invalidInput` koduna çevrilir | birim testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Sekme durumunun açıklaması kısaldı; kural P-00'da |
| 3 | 2026-12-22 | D-011 | `23505` hatası `alreadyExists` koduna çevrilir |
| 4 | 2026-12-25 | D-32 | SDK ve bağımlılık çözümleme kabulü |
| 5 | 2026-12-25 | — | İskelet, modül sahipliği ve arşiv kodu kısıtları doğrudan tanımlandı |
| 6 | 2026-12-26 | D-034, D-036, D-038 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-26 | D-044, D-045 | Deponun klasör yolu; Flutter'ın kendi metinlerinin tam listesi ve Cupertino yerelleştirmesi |
| 9 | 2026-12-26 | D-046 | Metin menüsünde sığmayanları açan düğmenin adı |
| 10 | 2026-12-28 | D-066 | Durum kodu taşıyan Auth hatası bağlantı hatası sayılmaz |
| 11 | 2026-12-28 | D-070, D-072 | Çağrıya özel süre sınırı; Storage’ın `404` ve `409` yanıtları |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-26 — rev 8 (geri yazmadan sonra rev 9) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/` (`flutter create` iskeleti, `lib/`, `test/`, Android ayarları), `supabase/config.toml`, `supabase/.gitignore`, kök `.gitignore`
- **Doğrulama:** analiz: temiz · test: 43/43 geçti · `flutter build apk --release` tamamlandı (45,5 MB) · kilit özeti P-00 ile aynı · derleme JDK'sı JetBrains Runtime 25.0.3, Gradle 9.3.1, AGP 9.1.0
- **Kabul kontrolü:** 13/13. Elle denenen 1, 4, 5 ve 9. maddeler Android 15 öykünücüsünde (Pixel 7) denendi; gerçek telefonda denenmedi. 9. maddede internet bağlantısı, kurulum dosyasının geçici bir giriş noktasıyla derlenen sürümünde Supabase'e sorgu gönderilerek görüldü; geçici dosya silindi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Metin menüsünde sığmayanları açan düğmenin adı promptta yoktu (ne) → D-046. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları (`login`, `link`) geliştiricidedir.

### 2026-12-26 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları ve telefonda deneme
- **Değişen dosyalar:** yok
- **Doğrulama:** Supabase CLI girişi yapıldı, depo bulut projesine bağlandı; Postgres ana sürümü 17 (17.12)
- **Kabul kontrolü:** 1, 2, 4 ve 5. maddeler Android 13 telefonda (Redmi, 360 birim genişlik) release sürümüyle denendi ve karşılandı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** 360 birim genişlikte alt menüdeki "Rezervasyon" adı, Flutter'ın varsayılan yazı biçimiyle iki satıra bölünüyor. Alt menünün yazısı P-02'nin işidir; P-02 çalıştırılırken telefonda denetlenir.

### 2026-12-28 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-05 çalıştırılırken yapılan düzeltme
- **Değişen dosyalar:** `frontend/lib/services/supabase_call.dart`, `frontend/test/services/supabase_call_test.dart`
- **Doğrulama:** `flutter analyze` temiz; `flutter test` 196/196 geçti. Kod, D-066 ile kaydedilen değişikliği içeriyor.
- **Kabul kontrolü:** 14. madde birim testiyle karşılandı; ötekiler etkilenmedi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Supabase Auth'un `500` yanıtı bağlantı hatası olarak gösteriliyordu (ne) → D-066.

### 2026-12-28 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): P-07 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** `frontend/lib/services/supabase_call.dart`, `frontend/test/services/supabase_call_test.dart`
- **Doğrulama:** `flutter analyze` temiz; `flutter test` 313/313 geçti. `guard()` süre sınırını parametre olarak alır, Storage'ın `404` yanıtında da oturumu denetler ve `409` yanıtını `alreadyExists` koduna çevirir (D-070, D-072).
- **Kabul kontrolü:** 6 ve 15. maddeler birim testiyle karşılandı; ötekiler etkilenmedi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
