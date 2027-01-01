---
id: P-06
baslik: Kredi ekonomisi
durum: aktif
rev: 8
kod_rev: 8
son_karar: D-126
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@83
  - docs/06-authentication-authorization.md@9
  - docs/modules/economy.md@6
kapsar: [MOD-ECONOMY, FR-006, FR-020, FR-021, FR-022, FR-023, FR-024, FR-025, SCR-020, SCR-025, SEC-006, SEC-007, SEC-008, SEC-014, SEC-025, ARCH-013]
onkosul: [P-05]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/models/economy_setting.dart
  - frontend/lib/models/ledger_entry.dart
  - frontend/lib/screens/economy/economy_settings_screen.dart
  - frontend/lib/screens/economy/ledger_screen.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/economy_service.dart
  - frontend/lib/services/wallet_service.dart
  - frontend/lib/state/app_state.dart
  - frontend/test/screens/economy/economy_settings_screen_test.dart
  - frontend/test/screens/economy/ledger_screen_test.dart
  - frontend/test/screens/home/home_shell_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_auth_service.dart
  - frontend/test/support/fake_calls.dart
  - frontend/test/support/fake_economy_service.dart
  - frontend/test/support/fake_wallet_service.dart
  - frontend/test/support/pump_app.dart
  - supabase/migrations/20261228000200_economy.sql
  - supabase/tests/040_economy.sql
---

# P-06 — Kredi ekonomisi

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Krediyi değiştiren tek iç fonksiyonu, başlangıç bonusunu, ekonomi ayarlarını, admin kredi düzeltme fonksiyonunu ve denetim toplamlarını yaz; istemcide bakiyeyi `AppState`'e bağla, Kredi hareketleri ve Ekonomi ayarları ekranlarını yap. P-05'teki oturum hazır kabul edilir.

## 2. Bağlam

**[MOD-ECONOMY]** Kredi; bonus, oyun, seri ve artı yönlü admin düzeltmesiyle üretilir, kesinti ve eksi yönlü admin düzeltmesiyle yakılır. Sonraki modüller (rezervasyon, oyun, kullanıcı yönetimi) bakiyeyi yalnız buradaki `private.wallet_move` ile değiştirir. Kredi hareketlerini her kullanıcı kendi profilinden, ekonomi ayarlarını yalnız admin açar.

## 3. Veri modeli

Tablolar P-03'tedir: `wallets`, `point_ledger`, `escrows`, `economy_settings`, `profiles.signup_bonus_given`.

`point_ledger`'da ilgili kaydın yazılışı:

| `type` | `ref_type` | `ref_id` | `note` |
|---|---|---|---|
| `signup_bonus` | boş | boş | boş |
| `game_reward` | `game_play` | `game_plays.id` | boş |
| `streak_bonus` | `game_play` | seriyi tamamlayan `game_plays.id` | "7 günlük seri" (sayı, o anki `streak_days`) |
| `escrow_hold`, `escrow_release`, `escrow_refund` | `booking` | `bookings.id` | boş |
| `admin_adjust` | `admin_adjust` | işlem anahtarı (`request_id`) | adminin gerekçesi |

## 4. İş kuralları

### [FR-006] Başlangıç bonusu

Hesap doğrulanıp ilk kez oturum açılınca `signup_bonus` (50) kredi yüklenir.

- Hesap başına bir kez verilir; `signup_bonus_given` ile izlenir.

### [FR-020] Negatif bakiye yok

Hiçbir kullanıcının bakiyesi sıfırın altına düşmez.

- `wallets.balance >= 0` bir veritabanı kısıtıdır.

### [FR-021] Değişmez defter

Her kredi hareketi `point_ledger`'a bir satır olarak yazılır.

- Defter satırı silinmez ve değiştirilmez.
- Her satır, hareketten sonraki bakiyeyi (`balance_after`) taşır.
- Kullanıcı kendi hareketlerini en yeni üstte, 20'şer görür.

### [FR-022] Krediyi yalnız fonksiyonlar değiştirir

Bakiye, defter ve emanet yalnız `SECURITY DEFINER` Postgres fonksiyonlarıyla değişir.

- İstemcinin bu verilere yazma izni yoktur.

### [FR-023] Ekonomi ayarları

Admin, ekonomi değerlerini admin ekranından değiştirir.

- Değişiklik sonraki işlemlerden itibaren geçerlidir; geçmiş işlemleri etkilemez.
- Her değer tam sayıdır ve tablodaki sınırın dışına çıkamaz; sınır backend'de zorlanır.
- Ayarlar tablodaki yedi anahtardır; uygulamadan ayar eklenmez ve silinmez.
- Değeri 0 olan ödül ya da bonus için defter satırı yazılmaz.
- Açılmış rezervasyonlar, açıldıkları andaki kesinti oranıyla tamamlanır (FR-045).

| Anahtar | Başlangıç değeri | Sınır | Anlamı |
|---|---|---|---|
| `signup_bonus` | 50 | 0–1000 | Doğrulama sonrası tek seferlik bonus |
| `game_reward` | 2 | 0–20 | Kazanılan her günlük bulmaca |
| `daily_game_reward_limit` | 3 | 0–3 | Günde ödül alınabilecek en çok bulmaca |
| `streak_days` | 7 | 2–30 | Seri bonusu için gereken ardışık gün |
| `streak_bonus` | 50 | 0–500 | Seri tamamlandığında yazılan kredi; oyunların asıl ödülü |
| `platform_fee_percent` | 10 | 0–50 | Tamamlanan işlemden yakılan oran (aşağı yuvarlanır) |
| `auto_complete_hours` | 48 | 1–168 | Teslimden sonra alıcı yanıt vermezse otomatik tamamlanma süresi |

### [FR-024] Denetim eşitliği

Sistemdeki toplam kredi her zaman hesaplanabilir ve tutarlıdır.

- Σ bakiyeler + Σ emanette tutulan = Σ üretilen − Σ yakılan.
- Üretilen: `signup_bonus`, `game_reward`, `streak_bonus` ve artı yönlü `admin_adjust`. Yakılan: kesintiler (`escrows.fee_amount` toplamı) ve eksi yönlü `admin_adjust`.
- Eşitlik testlerde ve admin istatistik ekranında doğrulanır.

### [FR-025] Admin kredi düzeltmesi

Admin, gerekçe yazarak bir kullanıcıya kredi ekler ya da ondan kredi çıkarır.

- Hareket deftere `admin_adjust` türüyle yazılır; gerekçe `note` alanında saklanır, zorunludur ve 1–200 karakterdir. Kullanıcı gerekçeyi kredi hareketlerinde görür.
- Düzeltme bakiyeyi sıfırın altına düşüremez (FR-020).
- Aynı işlem anahtarıyla yeniden gönderilen düzeltme ikinci kez uygulanmaz. Kullanıcı, tutar ya da gerekçe ilk gönderilenden farklıysa düzeltme reddedilir (ARCH-010).

**Fonksiyonlar**

| Fonksiyon | Davranış |
|---|---|
| `private.setting(p_key text)` → int | Ayarın değerini döner |
| `private.wallet_move(p_user uuid, p_amount int, p_type public.ledger_type, p_ref_type text, p_ref_id uuid, p_note text)` → uuid | `p_amount` 0 ise hiçbir şey yazmaz ve `null` döner. Cüzdan satırını `for update` ile kilitler; kilitli bakiye ve `p_amount` değerini `bigint`e çevirerek toplar. Sonuç eksiyse `insufficient_balance`, 2.147.483.647’yi aşarsa `credit_limit_exceeded`. Aralık geçerliyse `int`e dönüştürüp bakiyeyi günceller, `balance_after` ile tek defter satırı ekler ve satırın kimliğini döner. İstemciye açılmaz |
| `public.claim_signup_bonus()` → int | Çağıranın profilini kilitler. `signup_bonus_given` doğruysa 0 döner. Değilse işareti doğru yapar, `signup_bonus` kadar kredi yazar ve yüklenen tutarı döner (ayar 0 ise 0) |
| `public.admin_adjust_balance(p_user_id uuid, p_amount int, p_note text, p_request_id uuid)` → int | Admin olmayan çağıranda `forbidden`. Anahtar ya da hedef boşsa, tutar 0 ise veya kırpılmış gerekçe 1–200 karakter dışında ise `invalid_input`. Hedef cüzdanı kilitlemeden önce işlem anahtarı için `pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0))` çağır. Defterde bu anahtarla düzeltme varsa kullanıcı, tutar ve kırpılmış gerekçeyi karşılaştır. Aynı ise güncel bakiyeyi döner. Farklı ise `state_changed` döner ve yazmaz. Kayıt yoksa hedef cüzdanı kilitle; hedef kullanıcı yoksa `invalid_input`. Ardından `private.wallet_move` ile yaz ve güncel bakiyeyi döner. |
| `public.get_admin_adjustment_status(p_request_id uuid, p_user_id uuid)` → jsonb | Admin olmayan çağıranda `forbidden`. Parametreler boşsa `invalid_input`. Defterdeki işlem anahtarı hedefe aitse `{"applied":true,"balance":110}` döner (sayı güncel bakiyedir). Kayıt yoksa `{"applied":false,"balance":null}` döner. Başka hedefe aitse `state_changed` döner. Salt okunurdur. |
| `public.update_economy_setting(p_key text, p_value int)` | `admin` değilse `forbidden`. Anahtar yoksa ya da değer sınır dışındaysa `invalid_input`. `value`, `updated_by`, `updated_at` yazar |
| `private.credit_totals()` → tek satır | `circulating` (Σ bakiyeler), `held` (Σ `held` emanetler), `minted` (Σ `signup_bonus` + `game_reward` + `streak_bonus` + artı `admin_adjust`), `burned` (Σ `escrows.fee_amount` + eksi `admin_adjust`'ların mutlak toplamı). Denetim: `circulating + held = minted - burned` |

**İstemci**

1. `AppState.balance` (`int?`): oturum açılınca, uygulama öne gelince, sekme değişince ve bakiyeyi değiştiren her işlemden sonra `refreshBalance()` ile yenilenir. Yenileme başarısız olursa eski değer kalır, hata gösterilmez. Bakiye hiç okunamadıysa değer `null`'dır: Kredi hareketleri ekranı hata gösterir, bakiyeyi gösteren öteki yerlerde kredi bilgisi yazılmaz.
2. **[FR-006]** `openSession()` sonunda `profile.signupBonusGiven` yanlışsa `claim_signup_bonus()` çağrılır. Dönen tutar 0'dan büyükse kabuk açılınca mesaj: "Hoş geldin! 50 kredi hesabına yüklendi." (tutar dönen değerdir). Çağrı başarısız olursa oturum yine açılır; sonraki açılışta yeniden denenir.

## 5. Ekranlar

### Kredi hareketleri (SCR-020)

- **Ölçü ve hizalama:** Bakiye satırı ve emanet açıklaması üstte. Defter satırında kenar notu solda, hareket ve açıklama içerik sütununda, imzalı tutar ve hareket sonrası bakiye sağda aynı sağ eksende. Açıklama 2 dp satır aralığıyla koyulur. Satırlar 1 dp ayırıcıyla ayrılır.

- **Yerleşim:** Üst çubuk "Kredi hareketleri" · bakiye (`text.display`) ve "kredi" · "45 kredi emanette bekliyor" (alıcı olduğu `held` emanetlerin toplamı; 0 ise görünmez) · hareketler, en yeni üstte, 20'şer. Kenar notu hareketin tarihidir.
- **Satır:** ad (`text.item`) ve altında ikincil satır; sağda tutar ("+2" `color.primary`, "−30" `color.text`) ve altında o hareketten sonraki bakiye (`balance_after`).
- **Davranış:** Rezervasyonla ilgili satır SCR-012'yi açar.

| Tür | Ad | İkincil satır |
|---|---|---|
| `signup_bonus` | Hoş geldin bonusu | yok |
| `game_reward` | Günün bulmacası | oyunun adı |
| `streak_bonus` | Seri bonusu | "7 günlük seri" |
| `escrow_hold` | Emanete alındı | ilanın başlığı |
| `escrow_release` | Yardım karşılığı | ilanın başlığı; altında "1 kredi kesinti" (kesinti 0 ise yok) |
| `escrow_refund` | İade | ilanın başlığı |
| `admin_adjust` | Yönetici düzeltmesi | adminin yazdığı gerekçe |

- **Boş:** "Henüz kredi hareketin yok."
- **Hata:** Bakiye hiç okunamadıysa ekranda yalnız UX-001'deki hata ve "Tekrar dene" görünür; düğme bakiyeyi de yeniden okur.

- **Sınıf:** `LedgerScreen` · **Erişim:** oturum açmış herkes, yalnız kendi hareketleri · **Giriş noktası:** Profil (P-07).
- **Durumlar:** yükleniyor ve hata UX-001; boş durumda simge `receipt_long_outlined`, düğme yoktur. Bakiye ve emanet satırı boş durumda da görünür.
- Bu ekranda eksi işareti "−" (U+2212), artı işareti "+" ile yazılır. Rezervasyonla ilgili satırın dokunuşunu P-10 bağlar; o zamana kadar satıra dokunulmaz.

### Ekonomi ayarları (SCR-025)

- **Ölçü ve hizalama:** Açıklama ile ilk satır arasında 12 dp. Satır iki sütundadır; sol tarafta başlık, 2 dp altında açıklama, sağda değer. Arada 12 dp, üst ayırıcı 1 dp, dikey satır iç boşluğu 11 dp. Ayarı düzenleme CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Ekonomi ayarları" · "Değişiklik sonraki işlemlerde geçerli olur. Geçmiş işlemler değişmez." · yedi ayar satırı: ad (`text.item`), altında açıklama, sağda değer (700). Satır, ayar penceresini açar.

| Anahtar | Ad | Açıklama (`description`) | Değerin yazılışı | Alanın adı |
|---|---|---|---|---|
| `signup_bonus` | Hoş geldin bonusu | İlk girişte, bir kez | "50 kredi" | Kredi |
| `game_reward` | Bulmaca ödülü | Kazanılan her bulmaca | "2 kredi" | Kredi |
| `daily_game_reward_limit` | Günlük ödül sınırı | Günde ödül alınan en çok bulmaca | "3" | Bulmaca |
| `streak_days` | Seri uzunluğu | Bonus için gereken ardışık gün | "7 gün" | Gün |
| `streak_bonus` | Seri bonusu | Seri tamamlanınca | "50 kredi" | Kredi |
| `platform_fee_percent` | Kesinti oranı | Tamamlanan işten yakılan | "%10" | Yüzde |
| `auto_complete_hours` | Otomatik tamamlanma | Teslimden sonra yanıt gelmezse | "48 saat" | Saat |

- **Ayar penceresi:** ayarın adı · sayı alanı, altında "0–20 arasında bir tam sayı. Şu an 2." (sınırlar FR-023) · ikincil [Geri dön], [Kaydet]. Hata: "0–20 arasında bir tam sayı yaz." Mesaj: "Ayar güncellendi."

- **Sınıf:** `EconomySettingsScreen` · **Erişim:** yalnız ROLE-ADMIN · **Giriş noktası:** Profil (P-07).
- Satırların sırası tablodaki sıradır. Sınırlar: `signup_bonus` 0–1000, `game_reward` 0–20, `daily_game_reward_limit` 0–3, `streak_days` 2–30, `streak_bonus` 0–500, `platform_fee_percent` 0–50, `auto_complete_hours` 1–168.

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| ayar satırı | — | — | ayar penceresi; alan şu anki değerle dolu | — |
| [Kaydet] | değer sınır içinde bir tam sayı | `update_economy_setting` | pencere kapanır, satır yenilenir, mesaj "Ayar güncellendi." | alan hatası ya da UX-007; pencere açık kalır |
| [Geri dön] | — | — | pencere kapanır | — |

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-020 | Elif 240 kredi, emanette 30; hareketler 14.30 +2 oyun, 12.10 −30 emanet; ayrı boş defter |
| SCR-025 | Doğrulanmış varsayılan yedi ekonomi ayarı; Bulmaca ödülü düzenleme penceresi, değer 2; hata ve kayıt görünümü ayrı |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-006] Bakiye ve defter okuma | tümü | yalnız kendi | yalnız kendi |
| [SEC-007] Bakiye, defter ve emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon |
| [SEC-008] Ekonomi ayarlarını değiştirme | ✓ | ✗ | ✗ |
| [SEC-014] Kredi düzeltme (`admin_adjust`) | ✓ | ✗ | ✗ |
| [SEC-025] Ekonomi ayarlarını okuma | ✓ | ✓ | ✓ |

- **İstemci:** Ekonomi ayarları ekranına giden satırı yalnız admin görür.
- **Backend (zorunlu):** okuma P-04'teki politikalarla; yazma yalnız yukarıdaki fonksiyonlarla. Admin denetimi fonksiyonun ilk satırındadır.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `WalletService.fetchBalance() → Future<int>`; `EconomyService.fetchSettings() → Future<Map<String, int>>`. Anahtarlar veritabanı ayar kodudur. Gerekli ayar eksikse `unexpected`.

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

`WalletService` (`lib/services/wallet_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetchBalance()` | `wallets`, kendi satırı | — |
| `claimSignupBonus()` | `rpc claim_signup_bonus` | — |
| `fetchHeldAmount()` | `escrows` (`status = held`), rezervasyonun `buyer_id`'si kendisi; `amount` toplamı istemcide | — |
| `fetchLedger(offset)` | `point_ledger`, `user_id` kendisi | `created_at` azalan, 20'şer |

Admin kendi ekranında da yalnız kendi hareketlerini görsün diye `user_id` süzgeci her zaman eklenir.

İkincil satırlar aynı sayfanın `ref_id`'leriyle iki ek sorguda okunur: `booking` için `bookings` → ilanın başlığı ve emanetin `fee_amount` değeri; `game_play` için `game_plays` → bulmaca → oyunun adı. Ek sorgu kayıt döndürmezse ikincil satır boş kalır.

`EconomyService` (`lib/services/economy_service.dart`): `fetchSettings()` → `Map<String, int>` (bütün modüller ayarları bundan okur), `updateSetting(key, value)`.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket yok.
- Migration dosyası: `20261228000200_economy.sql`.
- Bakiye, defter ve emanet tablolarına `private.wallet_move` ve P-08'deki emanet fonksiyonları dışında hiçbir kod yazmaz. Kayıt trigger'ı cüzdanı bakiyesi 0 olarak oluşturur. Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.
- Ayar penceresinin metinleri ve sınırları tek bir Dart dosyasında durur: `lib/models/economy_setting.dart`.

## 9. Kapsam dışı

- Gerçek para; kredinin paraya ya da paranın krediye çevrilmesi.
- Emanete alma, iade ve aktarım (P-08); oyun ödülü ve seri (P-12); kredi düzeltme penceresi (P-15); istatistik ekranı (P-17).
- Ayar ekleme ve silme; ayar değişikliklerinin geçmişini gösterme.

**Adı geçen ama burada ya da önkoşullarda açıklanmayan kimlikler:**

- FR-045: Fiyat ve kesinti oranı dondurma (P-08, P-09, P-10)

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/economy/ledger_screen_test.dart`, `frontend/test/screens/economy/economy_settings_screen_test.dart`.

- `supabase/migrations/20261228000200_economy.sql`, `supabase/tests/040_economy.sql`
- `lib/models/ledger_entry.dart`, `economy_setting.dart`; `lib/services/wallet_service.dart`, `economy_service.dart`; `lib/screens/economy/` (2 dosya); güncellenmiş `app_state.dart`, `app_services.dart`, `home_shell.dart`
- Testler: `test/screens/economy/`, `test/state/app_state_test.dart`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

Cüzdan 2.147.483.646 iken +1 ile maksimuma çıkar. Sonraki +1 `credit_limit_exceeded` ile reddedilir; bakiye ve defter değişmez. Sıfır bakiye ve −1 işlemi `insufficient_balance` verir.

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-006 AC1] İlk girişten sonra bakiye 50'dir ve defterde bir `signup_bonus` satırı vardır. | pgTAP |
| 2 | [FR-006 AC2] Bonus işlemi ikinci kez çağrıldığında bakiye ve defter değişmez. | pgTAP |
| 3 | [FR-020 AC1] Bakiyeyi eksiye düşürecek işlem reddedilir; bakiye, emanet ve defter değişmez. | pgTAP |
| 4 | [FR-021 AC1] Bakiyeyi değiştiren her işlem defterde tam bir satır oluşturur. | pgTAP |
| 5 | [FR-021 AC2] Defter satırını güncelleme ya da silme denemesi her rol için reddedilir. | pgTAP |
| 6 | [FR-022 AC1] Oturum açmış bir kullanıcının kendi bakiyesini doğrudan güncelleme denemesi reddedilir. | pgTAP |
| 7 | [FR-023 AC2] Kesinti oranı 51 ya da −1 olarak kaydedilemez. | pgTAP |
| 8 | [FR-023 AC3] Admin olmayan kullanıcının ayar değiştirme denemesi reddedilir. | pgTAP |
| 9 | [FR-023] `game_reward` 2'den 3'e çıkarılınca `private.setting('game_reward')` 3 döner; ayarı değiştirirken mevcut defter satırları değişmez. | pgTAP |
| 10 | [FR-024] Bonus ve iki yönlü admin düzeltmesinden sonra `credit_totals()` eşitliği sağlanır | pgTAP |
| 11 | [FR-025 AC1] Gerekçesiz düzeltme reddedilir. | pgTAP |
| 12 | [FR-025 AC2] Bakiyesi 10 olan kullanıcıdan 15 kredi çıkarma denemesi reddedilir. | pgTAP |
| 13 | [FR-025 AC4] Aynı işlem anahtarıyla iki kez gönderilen 25 kredilik düzeltme bakiyeyi yalnız 25 artırır. | pgTAP |
| 14 | [FR-025 AC3] Düzeltme yapılan kullanıcı, kredi hareketlerinde tutarı ve gerekçeyi görür. | widget testi |
| 15 | [T3] ROLE-STUDENT: Kendi bakiyesini doğrudan günceller → reddedilir (RLS) | pgTAP |
| 16 | [T8] ROLE-MODERATOR: Ekonomi ayarı değiştirir → reddedilir (fonksiyon) | pgTAP |
| 17 | [T9] ROLE-ADMIN: Gerekçe yazarak kredi düzeltir → izin verilir | pgTAP |
| 18 | [T10] ROLE-ADMIN: Defter satırını siler → reddedilir | pgTAP |
| 19 | [T12] ROLE-STUDENT: Başka bir öğrencinin bakiyesini okur → sonuç dönmez (RLS) | pgTAP |
| 20 | İki oturum aynı anda aynı cüzdandan harcama yaparsa bakiye eksiye düşmez; `wallet_move` satırı kilitler | kod incelemesi |
| 21 | Kredi hareketleri: 45 hareketi olan kullanıcıda 20, 20, 5 satır yüklenir; emaneti 0 olan kullanıcıda emanet satırı görünmez | widget testi |
| 22 | Ayar penceresinde 21 yazılınca "0–20 arasında bir tam sayı yaz." görünür ve istek gönderilmez | widget testi |
| 23 | [FR-025 AC5] 25 kredilik düzeltmenin işlem anahtarı başka bir tutar, gerekçe ya da kullanıcıyla yeniden gönderilince düzeltme reddedilir; bakiye ve defter değişmez. | pgTAP (üç durum ayrı ayrı) |
| 24 | [FR-025 AC7] Aynı anahtarlı iki eşzamanlı çağrı en çok bir defter satırı yazar. Farklı hedef, tutar veya gerekçe taşıyan ikinci çağrı `state_changed` alır. | iki veritabanı oturumuyla eşzamanlı deneme |
| 25 | Durum sorgusu mevcut hedef için güncel bakiyeyi verir, bulunmayan anahtar için `applied: false` döner ve başka hedefin anahtarında `state_changed` verir. Admin olmayan rol çağırınca reddedilir. | pgTAP |
| 26 | Hedefi boş ya da var olmayan bir kullanıcı olan düzeltme `invalid_input` ile reddedilir; bakiyeler ve defter değişmez. | pgTAP (iki durum ayrı ayrı) |
| 27 | Bakiye hiç okunamadıysa Kredi hareketleri ekranında yalnız hata ve "Tekrar dene" görünür; düğmeye basılınca bakiye ve hareketler gelir | widget testi |
| 28 | [FR-006] Bonus çağrısı 50 dönerse kabuk açılınca "Hoş geldin! 50 kredi hesabına yüklendi." görünür; 0 dönerse mesaj görünmez | widget testi |
| 29 | [FR-006] Bonus çağrısı başarısız olursa oturum yine açılır ve mesaj görünmez; sonraki `openSession()` çağrıyı yeniden yapar | birim testi (`app_state_test.dart`) |
| 30 | [FR-023] Bulmaca ödülü 3 olarak kaydedilince pencere kapanır, satırda "3 kredi" yazar ve "Ayar güncellendi." görünür | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-23 | D-022 | Aynı işlem anahtarı farklı içerikle gelince kredi düzeltmenin reddi |
| 3 | 2026-12-25 | — | Modül kimliği, ayar testi kapsamı |
| 4 | 2026-12-25 | D-26, D-28 | Kredi tabloları izinleri ve eşzamanlı düzeltme doğrulaması |
| 5 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 8 | 2026-12-28 | D-067, D-068 | Bakiye hiç okunamayınca görünüm, kredi düzeltmede olmayan hedef; bonus mesajı, bonus hatası ve ayar kaydı için kabul maddeleri |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-28 — rev 8 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261228000200_economy.sql`, `supabase/tests/040_economy.sql`, `frontend/lib/` (`models/`, `screens/economy/`, `screens/home/home_shell.dart`, `services/`, `state/app_state.dart`, `main.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` beş migration'ı hatasız uyguladı · pgTAP: 522/522 geçti (P-06 84) · `flutter analyze` temiz, `flutter test` 245/245. Kod 58 ayrı yerde geçici olarak bozuldu (30 SQL, 28 Dart). Biri dışında hepsi yakalandı; kaçan yer için teste denetim eklendi ve o da yakalandı. Eşzamanlılık iki veritabanı oturumuyla denendi: aynı istek, farklı tutar, farklı gerekçe, farklı hedef, aynı cüzdandan iki harcama, iki bonus çağrısı. Servislerin gerçek sorguları geçici bir yerel PostgREST (v16.6) ile uçtan uca denendi; deneme verisi silindi. Ekranlar 360 × 800'de onaylı çizimle karşılaştırıldı. Telefonda ve bulut projesinde denenmedi.
- **Kabul kontrolü:** 30/30 (20. madde kod incelemesi ve eşzamanlı deneme, 24. madde eşzamanlı deneme, diğerleri otomatik test).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** UX-007, düğmeyle başlatılan işlemin hatasını kısa mesajla gösterir; açık pencerede kısa mesaj pencerenin arkasında kalıp görünmüyor. Ayar penceresi bu hatayı kendi içinde, düğmelerin üstünde gösterir (ne) → D-069. `refreshBalance()` hatayı döndürür, böylece Kredi hareketleri nedenini gösterebilir; yüklenen bonusun tutarı `AppState.signupBonus`'tadır ve bonus, kabuk açılmadan önce istenir (nasıl). Ayarlar ekranının yan boşluğu çizimde 20, ortak sayfa iskeletinde 16 birimdir; iskelet uygulandı (nasıl). Sahte servislerin ortak bölümü `test/support/fake_calls.dart`'a alındı (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

### 2026-12-28 — rev 8 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, bulut ve telefon denemesi
- **Değişen dosyalar:** `frontend/test/screens/economy/economy_settings_screen_test.dart` (pencere hatasının yeri ve yeni denemede kalkması)
- **Doğrulama:** Proje sahibi `db push` çalıştırdı; beş migration da bulutta, yedi fonksiyonun tanımı ve izinleri yereldekiyle aynı. Bulutta (Postgres 17.12) bonus, düzeltme, ayar, yetki ve doğrudan yazma 28 adımda denendi; hepsi beklenen sonucu verdi. Deneme sonunda geri alındı, bulutta iz kalmadı. Android 13 telefonda (Redmi, 360 birim genişlik) öğrenci hesabıyla: ilk açılışta "Hoş geldin! 50 kredi hesabına yüklendi." göründü, bulutta tek `signup_bonus` satırı oluştu, bakiye 50 oldu; ikinci açılışta bonus yinelenmedi. Kredi hareketleri ve Ekonomi ayarları geçici bir giriş noktasıyla açıldı; bakiye, hareket, yerel saat ve yedi ayar doğru. Pencere klavyenin üstüne çıkıyor, sınır dışı değer alanın altında, sunucunun reddi düğmelerin üstünde gösteriliyor. Sonra asıl sürüm geri kuruldu; bulutta hiçbir ayar değişmedi. `flutter analyze` temiz, `flutter test` 245/245.
- **Kabul kontrolü:** 30/30
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Admin'in ayar kaydetmesi ve kredi düzeltmesi bulutta veritabanından denendi; uygulamadan admin hesabıyla denenmedi. Bağlantısız durum yalnız otomatik testle doğrulandı.
