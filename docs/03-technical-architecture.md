---
tur: dokuman
durum: onayli
rev: 8
son_karar: D-032
guncelleme: 2026-12-25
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

**Paketler**

| Paket | Ne için |
|---|---|
| `supabase_flutter` | Supabase'e bağlanma: oturum, sorgu, fonksiyon çağrısı, canlı mesaj, dosya |
| `shared_preferences` | Yarım kalan bulmacayı telefonda saklama (FR-062) |
| `flutter_test`, `flutter_lints` | Test ve kod denetimi; yalnız geliştirmede |

Bağımlılık aralıkları `supabase_flutter ^2.18.5`, `shared_preferences ^2.5.6` ve `flutter_lints ^6.0.0`. `flutter_test` SDK ile gelir. P-01, SDK sürümüyle bağımlılık çözümlemesini ve APK derlemesini kontrol eder ve `frontend/pubspec.lock` dosyasını depoya ekler. Sürümler [Supabase Flutter 2.18.5](https://pub.dev/packages/supabase_flutter/versions/2.18.5), [Shared Preferences 2.5.6](https://pub.dev/packages/shared_preferences/versions/2.5.6) ve [Flutter Lints 6.0.0](https://pub.dev/packages/flutter_lints/versions/6.0.0) olarak yayımlanmıştır.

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

- Çağrı yönü: `screens` ve `state` → `services` → Supabase. Ekranlar, bileşenler ve ortak durum Supabase'i doğrudan çağırmaz.
- Servis, onu kullanan ekrana ya da sınıfa kurucudan verilir. Testlerde yerine sahtesi verilir; testler ağa bağlanmaz.

## 4. Kodlama standartları

### ARCH-008 — Adlandırma ve dil

- Sınıf, değişken, fonksiyon, dosya, tablo ve alan adları İngilizcedir. Ekran metinleri ve kod yorumları Türkçedir.
- Dart ve SQL dosyaları `snake_case`, sınıflar `PascalCase`, değişken ve fonksiyonlar `camelCase` yazılır. Veritabanı adları `snake_case`'tir.

### ARCH-009 — Hata yönetimi

- Postgres fonksiyonları, beklenen her ret için `04` → 4. bölümdeki sabit hata kodlarından birini döner.
- Servis, Supabase'den gelen hatayı uygulamanın kendi hata sınıfına çevirir. Ekran bu sınıftaki koda göre `05`'teki metni gösterir; karşılığı olmayan hata UX-007'deki beklenmeyen hatadır.
- Aynı kaydın ikinci kez eklenmesi (benzersizlik hatası, `23505`) hata sınıfında `alreadyExists` kodudur. Mesaj, favori ve engelleme eklerken başarı sayılır; ilanda formdaki son içerik aynı ilana güncelleme olarak gönderilir (ARCH-010); değerlendirmede UX-007'deki değişen kayıttır; şikâyette "Bunu zaten şikâyet ettin." yazar.
- Ham hata metni kullanıcıya gösterilmez.

### ARCH-010 — Zaman aşımı ve yeniden deneme

- Her istek 10 saniye içinde yanıt almazsa bağlantı hatası sayılır (UX-007). Uygulama kendiliğinden yeniden denemez.
- Zaman aşımına uğrayan işlem sunucuda yapılmış olabilir. Bu yüzden ilan, mesaj ve kredi düzeltme benzersiz bir işlem anahtarıyla (UUID) gönderilir; aynı anahtarla ikinci kayıt oluşmaz.
- İlan formunda ve bekleyen kaydı olmayan kredi düzeltme penceresinde anahtar açılışta üretilir. Mesaj anahtarı göndermede üretilir. Yeniden denemede ilk işlem anahtarı korunur.
- İlanda ve mesajda anahtar, kaydın `id` değeridir. Kredi düzeltmede `request_id` parametresidir.
- **İlan:** `alreadyExists` dönerse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa ilan yayınlanmış sayılır.
- **Kredi düzeltme:** aynı `request_id` aynı kullanıcı, tutar ve gerekçeyle gelirse güncel bakiye döner. Biri farklıysa `state_changed` döner ve hiçbir şey yazılmaz; ekran güncel bakiyeyi gösterir ve pencere için yeni bir anahtar üretir.
- Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz. Eşzamanlı çağrılar işlem anahtarına göre tek sırada yürür. Durum sorgusu salt okunurdur ve defterde kaydı varsa hedefin güncel bakiyesini döner. Bekleyen kayıtlar Android'in uygulamaya özel dosya alanında, Java `android.util.AtomicFile` ile tutulur. Yalnız aktif admin kimliğine ait kayıtlar yüklenir. Saklama anahtarı admin ve hedef kimliği çiftidir. Yazma işlemi tamamlanmadan RPC gönderilmez, yazma reddedilirse genel hata gösterilir. Kayıt ve gerekçesi loglanmaz.

### ARCH-011 — Log

Log yalnız geliştirme sürümünde yazılır. Şifre, doğrulama kodu, e-posta ve mesaj metni loglanmaz.

### ARCH-012 — Uygulama kimliği ve bağlantı bilgisi

- Android uygulama kimliği `com.kampusmentor.app`, telefonda görünen ad "KampüsMentör", ilk sürüm 1.0.0'dır.
- Supabase proje adresi ve herkese açık anahtar `frontend/lib/config.dart` dosyasında iki sabit olarak durur ve depoya yazılır. Gizli anahtar bu dosyaya girmez (SEC-102).

## 5. İşlevsel olmayan gereksinimler

### NFR-001 — Dil, yön ve sürüm

Uygulama yalnız Türkçe ve yalnız dikey çalışır. En düşük sürüm Android 7.0'dır (API 24).

### NFR-002 — Erişilebilirlik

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
| Veritabanı testi | `npx supabase test db` |
| Kurulum dosyası (APK) | `flutter build apk --release` |
| Test hesaplarını ekleme | `dart tool/create_accounts.dart` |

- **Uygulama:** Supabase'in ücretsiz bulut projesine bağlanır. Proje bir hafta az kullanılırsa duraklatılır; gösterimden önce panelden kontrol edilir.
- **Veritabanı testleri:** pgTAP ile yazılır ve bilgisayardaki yerel Supabase'de çalışır. Docker'ın açık olması gerekir.
- **E-posta:** Gmail uygulama şifresi yalnız Supabase paneline girilir; depoya yazılmaz (SEC-102). Kendi SMTP'si açılınca Supabase'in gönderme sınırı saatte 30 e-postadır; gerekirse panelden yükseltilir.

## Açık sorular

Açık soru kalmadı.
