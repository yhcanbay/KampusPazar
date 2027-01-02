---
tur: dokuman
durum: onayli
rev: 5
son_karar: D-129
guncelleme: 2027-01-02
---

# Proje Genel Bakış

> KampüsMentör, üniversite öğrencilerinin birbirine ders, ödev ve benzeri konularda yardım ederek **kredi** kazandığı, kazandığı krediyle başkalarından yardım aldığı bir yardımlaşma ve sosyalleşme platformudur.

## 1. Problem

Bir derste zorlanan öğrenci yardımı arkadaşlarından, sınıf mesaj gruplarından ya da ücretli özel dersten arıyor. Çevresi dar olan yardım bulamıyor, gruptaki mesajlar kayboluyor, özel ders pahalı geliyor. Yardım edenin emeği de karşılıksız kalıyor.

KampüsMentör'de yardım eden kredi kazanır ve bu krediyle kendi ihtiyacı için yardım alır.

## 2. Hedef ve başarı ölçütleri

Proje şu dört ölçüt sağlanınca başarılı sayılır:

1. İlan, başvuru, sohbet, teslim, onay ve kredi akışı iki Android cihazda (bir telefon ve bir öykünücü) hatasız tamamlanır.
2. Bütün denemelerden sonra kredi denetimindeki fark 0'dır (FR-024).
3. `06`'daki 39 yetki senaryosunun hepsi beklenen sonucu verir.
4. En az 15 ekran ve en az 15 tablo çalışır.

Tam teslimde P-01–P-19 kod sonuçları hazırdır, 39 yetki senaryosu geçen durumda olmalıdır ve tarama en az 15 çalışan ekran ile 15 uygulama tablosu bulmalıdır. Daraltma, teslim planındaki sıralamayla ve proje sahibinin ayrı kararıyla yapılır. O kararda çıkarılan modüller ile uygulanamayan senaryolar belirtilir ve P-20 teslim kapsamına göre yeniden derlenir.

## 3. Kullanıcılar ve roller (özet)

| Rol | Kimlik | Kim | Temel yetki |
|---|---|---|---|
| Admin | ROLE-ADMIN | Sistem yöneticisi | Her şey; ekonomi ayarları, rol atama, kredi düzeltme |
| Moderatör | ROLE-MODERATOR | Admin tarafından seçilen güvenilir öğrenci | Şikâyetleri ve itirazları çözer, ilan kaldırır, kullanıcı askıya alır |
| Öğrenci | ROLE-STUDENT | E-postası doğrulanmış kullanıcı | İlan, rezervasyon, sohbet, oyun, değerlendirme, şikâyet |

E-postasını doğrulamamış kullanıcı ayrı bir rol değildir; giriş yapamaz.

## 4. Kapsam

### Kapsam içi

- Okul e-postasıyla kayıt ve giriş, e-posta doğrulaması, şifre sıfırlama, profil düzenleme
- Teklif ve talep ilanları, rezervasyon, emanetli kredi aktarımı, değerlendirme
- Rezervasyon üzerinden açılan birebir canlı sohbet
- Günlük oyunlar (Sudoku, Mini Sudoku, Queensguard) ile kredi kazanma, seri bonusu
- Bildirimler, favoriler, engelleme, şikâyet ve moderasyon
- Admin: ekonomi ayarları, kredi düzeltme, rol yönetimi, kullanıcı askıya alma, istatistikler

### Kapsam dışı

- Gerçek para, ödeme sistemi, kredi kartı; kredinin paraya ya da paranın krediye çevrilmesi
- Google veya başka bir sağlayıcıyla giriş (ileride eklenebilir)
- İlan fiyatı için üst sınır; aşırı fiyatlar şikâyet yoluyla yönetilir
- Rezervasyon olmadan başlatılan sohbet, grup sohbeti, dosya ve görsel gönderme
- Görüntülü ya da sesli görüşme; eğitimin kendisi uygulama dışında yapılır
- Hesap silme; kayıtlar kalıcı olarak silinmez
- Telefona anlık bildirim; bildirimler yalnız uygulama içindedir
- Üniversite, bölüm, kategori ve oyun listeleri için uygulama içi yönetim ekranı; bu listeler Supabase panelinden yönetilir
- iOS ve web sürümü

## 5. Temel iş akışları

1. **Kayıt:** Öğrenci okul e-postasıyla kaydolur → e-postasını doğrular → ilk girişte başlangıç bonusu bir kez yüklenir. (MOD-AUTH, MOD-ECONOMY)
2. **Teklif ilanı:** 4. sınıf bir matematik öğrencisi "Calculus 1-2 eğitimi, 30 kredi" ilanı açar → A kişisi başvurur, 30 kredisi emanete alınır → ilan sahibi kabul eder, eğitimi verir ve "tamamlandı" der → A onaylar → %10 kesintiyle 27 kredi ilan sahibine geçer, 3 kredi yakılır. (MOD-LISTINGS, MOD-BOOKINGS, MOD-ECONOMY)
3. **Talep ilanı:** Öğrenci "Fizik ödevime yardım arıyorum, 20 kredi" ilanı açar → yardım etmek isteyenler başvurur → ilan sahibi birini kabul eder, 20 kredi o anda emanete alınır, ilan kapanır ve diğer başvurular otomatik reddedilir → akış teklif ilanındaki gibi tamamlanır. (MOD-LISTINGS, MOD-BOOKINGS, MOD-ECONOMY)
4. **Sohbet:** İlk başvuruyla iki kişi arasında sohbet açılır → rezervasyon olayları sistem mesajı olarak düşer → aynı iki kişinin sonraki rezervasyonları aynı sohbeti kullanır. (MOD-BOOKINGS, MOD-CHAT, MOD-NOTIFICATIONS)
5. **İtiraz:** Satıcı "tamamlandı" der ya da kabul ettiği işi yapmaz → alıcı nedenini yazarak itiraz eder → moderatör iki tarafın mesajlarını görür, gerekçe yazarak krediyi satıcıya aktarır ya da alıcıya iade eder. (MOD-BOOKINGS, MOD-MODERATION, MOD-ECONOMY)
6. **Günlük oyun:** Öğrenci günün bulmacasını açar ve çözer → çözüm sunucuda doğrulanır → küçük bir kredi yazılır, seri ilerler → 7 günlük seri tamamlanınca asıl ödül olan seri bonusu yazılır. (MOD-GAMES, MOD-ECONOMY)

## 6. Modül listesi

| Modül | Kimlik | Amaç | Doküman |
|---|---|---|---|
| Kimlik doğrulama | MOD-AUTH | Kayıt, e-posta doğrulama, giriş, oturum, şifre sıfırlama, profil düzenleme | `modules/auth.md` |
| Kredi ekonomisi | MOD-ECONOMY | Bakiye, defter, ekonomi ayarları, admin düzeltmesi | `modules/economy.md` |
| İlanlar | MOD-LISTINGS | Teklif ve talep ilanları, arama, favoriler | `modules/listings.md` |
| Rezervasyonlar | MOD-BOOKINGS | Başvuru, emanet, teslim, onay, itiraz, değerlendirme | `modules/bookings.md` |
| Sohbet | MOD-CHAT | Rezervasyona bağlı birebir canlı sohbet | `modules/chat.md` |
| Günlük oyunlar | MOD-GAMES | Günlük bulmacalar, ödül, seri | `modules/games.md` |
| Bildirimler | MOD-NOTIFICATIONS | Uygulama içi bildirim listesi | `modules/notifications.md` |
| Moderasyon | MOD-MODERATION | Engelleme, şikâyet, ilan kaldırma, askıya alma | `modules/moderation.md` |
| Yönetim | MOD-ADMIN | Moderatör rolü verme ve geri alma, istatistikler | `modules/admin.md` |

## 7. Kısıtlar ve varsayımlar

- Kısıt: Okul projesidir. En az 15 tablo ve en az 15 ekran gerekir.
- Kısıt: Bulmaca kaynağı (Coronet) yalnız ticari olmayan kullanım için ücretsizdir. Proje ticarileşirse Coronet ile iletişime geçilir.
- Kabul edilen risk: Coronet dosyaları herkese açıktır; isteyen kullanıcı çözümü uygulama dışından görebilir. Oyun kazancı başlangıç ayarlarıyla haftada en çok 92 kredidir (günde 3 bulmaca × 2 kredi ve 7 günde bir 50 kredi seri bonusu), bu yüzden etkisi sınırlıdır.
- Teslim tarihi: 4 Ocak 2027.
- Hocaya teslim edilecekler: `docs/` klasörü, GitHub'daki kaynak kod ve çalışan bir APK.
- Kısıt: Supabase'in hazır e-posta servisi yalnız önceden tanımlı adreslere, saatte en çok 2 mesaj gönderir. Bu yüzden doğrulama ve şifre kodları, proje için açılan Gmail hesabından gönderilir.

## 8. Sözlük

| Terim | Anlamı | Kodda adı |
|---|---|---|
| Kredi | Uygulama içi puan; parasal karşılığı yoktur | `balance`, `amount` |
| Cüzdan | Kullanıcının harcanabilir kredi bakiyesi; yalnız sahibi ve admin görür | `wallets` |
| Defter | Bütün kredi hareketlerinin değişmez kaydı | `point_ledger` |
| Defter ekranı | Uygulamanın ana ekranı (SCR-028); kredi defteri değildir | |
| Emanet | Yardım tamamlanana kadar alıcıdan ayrılıp bekletilen kredi | `escrows` |
| Kesinti | Tamamlanan işlemden yakılan oran | `platform_fee_percent` |
| Teklif | "Yardım ediyorum" ilanı | `offer` |
| Talep | "Yardım istiyorum" ilanı; ekranda "İstek" diye geçer | `request` |
| Rezervasyon | Bir ilana yapılan başvuru ve sonrasındaki iş süreci | `bookings` |
| Başvuran | Rezervasyonu açan kişi | `applicant_id` |
| Alıcı | Yardımı alan, krediyi ödeyen kişi | `buyer_id` |
| Satıcı | Yardımı veren, krediyi kazanan kişi | `seller_id` |
| Seri | En az bir bulmaca kazanılan ardışık günler | `current_streak` |

## Açık sorular

Açık soru kalmadı.
