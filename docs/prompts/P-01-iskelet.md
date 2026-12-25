---
id: P-01
baslik: Proje iskeleti ve Supabase bağlantısı
durum: taslak
rev: 4
kod_rev: 0
son_karar: D-032
kaynaklar:
  - docs/01-project-overview.md@3
  - docs/03-technical-architecture.md@8
  - docs/05-ui-ux-guidelines.md@23
  - docs/06-authentication-authorization.md@4
kapsar: [NFR-001, ARCH-004, ARCH-007, ARCH-009, ARCH-010, ARCH-011, ARCH-012, SEC-102]
onkosul: [P-00]
cikti_dosyalari: []
---

# P-01 — Proje iskeleti ve Supabase bağlantısı

<!-- PROMPT:BASLANGIC -->

## 1. Görev

`frontend/` altında çalışan boş bir Flutter uygulaması, depo kökünde Supabase klasörü kur. Uygulama Supabase'e bağlanır ve beş sekmeli boş kabuğu gösterir. Görünüş (renk, yazı, bileşen) P-02'nin, giriş ekranları P-05'in işidir.

Hazır kabul edilenler: kurulu Flutter 3.47.5, Node.js, Docker ve kullanıcının açtığı Supabase bulut projesi.

## 2. Bağlam

Bu prompt projenin ilk kodudur. Sonraki bütün promptlar burada kurulan klasör düzenini, `guard()` fonksiyonunu, `AppServices` ve `AppState` sınıflarını kullanır.

## 3. Veri modeli

Bu promptta tablo yok. Yalnız `npx supabase init` ile `supabase/config.toml` oluşur; tablolar P-03'tedir.

## 4. İş kuralları

1. **[ARCH-012]** Android uygulama kimliği `com.kampusmentor.app`, telefonda görünen ad "KampüsMentör", sürüm `1.0.0+1`.
2. **[NFR-001]** Uygulama yalnız Türkçe ve yalnız dikey çalışır; en düşük sürüm Android 7.0'dır (API 24).
3. **[ARCH-012]** Supabase adresi ve herkese açık anahtar `lib/config.dart` içinde iki sabittir. Değerleri çalıştırmadan önce kullanıcıdan al; uydurma. **[SEC-102]** Gizli anahtar bu dosyaya ve depoya girmez.
4. **[ARCH-010]** Her istek 10 saniyede sonuçlanmazsa bağlantı hatasıdır. Uygulama kendiliğinden yeniden denemez; `supabase_flutter`'ın varsayılan yeniden denemesi kapatılır.
5. **[ARCH-011]** Log yalnız geliştirme sürümünde (`kDebugMode`) yazılır. Şifre, doğrulama kodu, e-posta ve mesaj metni loglanmaz.

**Proje kurulumu**

1. Depo kökünde: `flutter create --project-name kampusmentor --org com.kampusmentor --platforms=android --android-language=java frontend`
2. `frontend/android/app/build.gradle.kts`: `namespace` ve `applicationId` değerleri `com.kampusmentor.app`, `minSdk = 24`.
3. `MainActivity.java` dosyasını `java/com/kampusmentor/app/` klasörüne taşı ve `package com.kampusmentor.app;` yap; boş kalan eski klasörü sil.
4. `android/app/src/main/AndroidManifest.xml`: `android:label="KampüsMentör"`, etkinliğe `android:screenOrientation="portrait"`, en üste `<uses-permission android:name="android.permission.INTERNET"/>`. (Flutter bu izni yalnız geliştirme sürümüne koyar; kurulum dosyasında da gerekir.)
5. `pubspec.yaml`: `sdk: ^3.13.4`, P-00'daki paketler ve sürümleri; `cupertino_icons` ve örnek sayaç kodu kaldırılır. `analysis_options.yaml` `package:flutter_lints/flutter.yaml` dosyasını içerir. `flutter --version` ile Flutter 3.47.5 ve Dart 3.13.4 değerlerini doğrula. `frontend/` içinde `flutter pub get` çalıştır, çözümlenen sürümleri raporla ve `pubspec.lock` dosyasını depoya ekle. Bu çözümleme ve APK doğrulaması başarı ölçütüdür.
6. `MaterialApp` yalnız `Locale('tr', 'TR')` dilini destekler. `flutter_localizations` eklenmez (paket listesinde yoktur). Flutter'ın kendiliğinden gösterdiği ya da ekran okuyucuya söylediği metinler, `DefaultMaterialLocalizations`'tan türeyen `lib/theme/turkish_localizations.dart` sınıfıyla Türkçe yazılır: "Geri", "Kapat", "Kopyala", "Yapıştır", "Kes", "Tümünü seç", "Sekme 1 / 5".
7. Depo kökünde `npx supabase init`. Üretilen `supabase/config.toml`'da `project_id = "kampusmentor"`.
8. Derleme, bilgisayardaki Java sürümü yüzünden olmazsa nedenini ve seçenekleri raporla; kullanıcıya sormadan Java kurma ya da Gradle sürümünü değiştirme.

## 5. Ekranlar

Yalnız geçici kabuk vardır: `lib/screens/home/home_shell.dart`, `HomeShell`.

- Altta beş sekmeli `NavigationBar`: Defter, İlanlar, Rezervasyon, Sohbet, Profil; simgeler P-00'daki UX-009 tablosundan.
- Her sekmenin içeriği, ortada sekmenin adı yazan boş bir sayfadır. Sonraki promptlar bunların yerine gerçek ekranı koyar.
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
}

class AppException implements Exception {
  const AppException(this.code);
  final AppErrorCode code;
}
```

`lib/services/supabase_call.dart`: `Future<T> guard<T>(Future<T> Function() call)`. Çağrıyı 10 saniyelik `timeout` ile çalıştırır ve hataları sırayla şöyle çevirir:

| Gelen hata | `AppErrorCode` |
|---|---|
| `TimeoutException`, `SocketException`, `http` istemci hatası, `AuthRetryableFetchException` | `network` |
| `PostgrestException`, `message` P-00'daki sabit kodlardan biri | o kodun karşılığı |
| `PostgrestException`, `code` `42501` | `forbidden` |
| `PostgrestException`, `code` `23514`, `23502` ya da `22P02` | `invalidInput` |
| `PostgrestException`, `code` `23505` | `alreadyExists` |
| diğer her şey | `unexpected` |

- `accountSuspended` olduğunda `guard()`, kendisine verilmiş `onAccountSuspended` geri çağrısını da çalıştırır. Geri çağrıyı P-05 bağlar.
- `http` paketi doğrudan kullanılmaz; istemci hatası, tür adı yerine `supabase_flutter`'ın dışa açtığı türlerle ya da "diğer her şeyden önce bağlantı denetimi" ile ayırt edilir. Seçtiğin yolu bir birim testiyle kanıtla.
- Geliştirme sürümünde hatanın yalnız türü ve kodu loglanır.

`AppServices` bu promptta boştur; servisler eklendikçe alan kazanır. `AppState` yalnız `int selectedTab` ve `void selectTab(int index)` içerir.

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter` (bağlantı), `shared_preferences` (bu promptta yalnız bağımlılık olarak eklenir), `flutter_test`, `flutter_lints`.
- Kotlin dosyası oluşturulmaz. iOS, web ve masaüstü klasörleri oluşturulmaz.
- `yedek/ilk-kurgu` dalındaki koda bakılmaz.
- Depo kökündeki `.gitignore`'a `node_modules/`, `supabase/.temp/`, `supabase/.branches/`, `*.env` ve `.env` eklenir; Flutter'ın ürettiği `frontend/.gitignore` kalır.

## 9. Kapsam dışı

- Tema, yazı tipi, ortak bileşenler ve uygulama simgesi (P-02); tablolar (P-03); giriş ve oturum (P-05).
- E-posta ayarları (P-05), zamanlanmış görevler (P-08, P-12).
- Kurulum dosyasını imzalama anahtarı: Flutter'ın varsayılan geliştirme anahtarı kalır; uygulama mağazaya yüklenmeyecektir.

## 10. Çıktı

- `frontend/` Flutter projesi; `pubspec.yaml` ve `pubspec.lock`, `lib/main.dart`, `lib/app.dart`, `lib/config.dart`, `lib/services/app_exception.dart`, `lib/services/supabase_call.dart`, `lib/services/app_services.dart`, `lib/state/app_state.dart`, `lib/theme/turkish_localizations.dart`, `lib/screens/home/home_shell.dart`
- `supabase/config.toml`, kökte güncellenmiş `.gitignore`
- Testler: `test/services/supabase_call_test.dart`, `test/screens/home/home_shell_test.dart`
- Bitince: analiz ve test sonuçlarını, kullanılan Java ve Gradle sürümünü, yapılan varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | Uygulama bir telefonda ya da öykünücüde açılır; altta beş sekme görünür ve Defter seçilidir | elle |
| 2 | Sekmeye dokununca içerik değişir; başka sekmedeyken geri tuşu Defter'e döner | widget testi |
| 3 | Geri düğmesinin ekran okuyucu adı "Geri", metin menüsündeki seçenekler Türkçedir | widget testi |
| 4 | Telefon yan çevrilince ekran dönmez | elle |
| 5 | Kurulu uygulamanın adı "KampüsMentör", kimliği `com.kampusmentor.app`'tir | elle |
| 6 | 10 saniyeden uzun süren çağrı `network` koduyla biter ve ikinci kez gönderilmez | birim testi |
| 7 | `state_changed` mesajlı `PostgrestException` `stateChanged` koduna, bilinmeyen mesajlı olan `unexpected` koduna çevrilir | birim testi |
| 8 | `account_suspended` hatasında `onAccountSuspended` bir kez çağrılır | birim testi |
| 9 | `flutter build apk --release` hatasız biter ve kurulan sürüm internete bağlanır | elle |
| 10 | Depoda `.kt` uzantılı dosya ve gizli anahtar yoktur | elle |
| 11 | `23505` kodlu `PostgrestException` `alreadyExists` koduna çevrilir | birim testi |
| 12 | Flutter 3.47.5 ve Dart 3.13.4 ile `flutter pub get` başarılıdır. `pubspec.lock` depoda yer alır ve doğrudan paketler onaylı aralıklardadır. | komut çıktısı |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Sekme durumunun açıklaması kısaldı; kural P-00'da |
| 3 | 2026-12-22 | D-011 | `23505` hatası `alreadyExists` koduna çevrilir |
| 4 | 2026-12-25 | D-32 | SDK ve bağımlılık çözümleme kabulü |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
