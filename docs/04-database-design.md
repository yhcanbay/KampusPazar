---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# Veri Modeli

> Her tablo, alanları, ilişkileri ve bütünlük kuralları.

Veri tabanı Supabase Postgres'tir. `public` şemasında 22, istemciye kapalı `private` şemasında 1 tablo vardır.

**Zorunlu** sütununda ✓ zorunlu, — isteğe bağlı, **?** henüz karara bağlanmamış demektir (Açık sorular).

## 1. Genel bakış

```mermaid
erDiagram
    universities ||--o{ departments : ""
    universities ||--o{ profiles : ""
    departments ||--o{ profiles : ""
    profiles ||--o{ user_roles : ""
    roles ||--o{ user_roles : ""
    categories ||--o{ categories : "alt kategori"
    categories ||--o{ listings : ""
    profiles ||--o{ listings : "sahip"
    listings ||--o{ bookings : ""
    profiles ||--o{ bookings : "başvuran / alıcı / satıcı"
    bookings ||--o| escrows : ""
    bookings ||--o{ reviews : ""
    profiles ||--|| wallets : ""
    profiles ||--o{ point_ledger : ""
    games ||--o{ daily_puzzles : ""
    daily_puzzles ||--|| puzzle_solutions : "private"
    daily_puzzles ||--o{ game_plays : ""
    profiles ||--o{ game_plays : ""
    profiles ||--o{ conversations : "user_a / user_b"
    conversations ||--o{ messages : ""
    bookings |o--o{ messages : "sistem mesajı"
    profiles ||--o{ notifications : ""
    profiles ||--o{ reports : ""
    profiles ||--o{ blocks : ""
    profiles ||--o{ favorites : ""
    listings ||--o{ favorites : ""
```

## 2. Varlıklar

**Kimlik ve kullanıcı**

### DM-UNIVERSITIES — Üniversiteler

- **Tablo:** `universities`
- **Amaç:** Kayıt olunabilen üniversiteler ve e-posta alan adları.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `name` | text | ✓ | benzersiz | |
| `email_domain` | text | ✓ | benzersiz; başında `@` yoktur, ör. `ogr.ornekuni.edu.tr` | |
| `city` | text | ? | | |
| `is_active` | bool | ✓ | pasif üniversiteye kayıt yapılamaz | `true` |

### DM-DEPARTMENTS — Bölümler

- **Tablo:** `departments`
- **Amaç:** Üniversitelerin bölümleri.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `university_id` | uuid | ✓ | → DM-UNIVERSITIES | |
| `name` | text | ✓ | aynı üniversitede benzersiz: unique(`university_id`, `name`) | |
| `faculty` | text | ? | | |

### DM-PROFILES — Kullanıcı profilleri

- **Tablo:** `profiles`; `id` = `auth.users.id`
- **Amaç:** Kullanıcının profil bilgisi, puanı ve serisi. Bakiye burada değil, DM-WALLETS'tedir.
- **Kural:** Kullanıcı kendi satırında yalnız `full_name`, `department_id`, `class_year`, `bio` ve `avatar_url` alanlarını günceller (SEC-016). Diğer alanlar istemciden yazılamaz; bu, backend'de alan düzeyinde zorlanır.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `university_id` | uuid | ✓ | → DM-UNIVERSITIES | |
| `department_id` | uuid | ✓ | → DM-DEPARTMENTS | |
| `full_name` | text | ✓ | 2–60 karakter | |
| `class_year` | int | ✓ | 1–6; 6 = yüksek lisans / diğer | |
| `bio` | text | — | en çok 300 karakter | |
| `avatar_url` | text | — | Supabase Storage adresi; dosya JPG ya da PNG, en çok 2 MB | |
| `signup_bonus_given` | bool | ✓ | yalnız fonksiyonlar yazar | `false` |
| `rating_avg` | numeric | — | DM-REVIEWS'tan trigger ile hesaplanır | |
| `rating_count` | int | ✓ | DM-REVIEWS'tan trigger ile hesaplanır | 0 |
| `current_streak` | int | ✓ | yalnız fonksiyonlar yazar | 0 |
| `last_play_date` | date | — | en son kazanılan bulmacanın günü (`puzzle_date`); yalnız fonksiyonlar yazar | |
| `status` | enum | ✓ | `active` \| `suspended` | `active` |

### DM-ROLES — Roller

- **Tablo:** `roles`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `code` | text | ✓ | `admin` \| `moderator` \| `student`; benzersiz | |
| `name` | text | ✓ | ekranda görünen ad | |

### DM-USER-ROLES — Kullanıcı rolleri

- **Tablo:** `user_roles`; birincil anahtar (`user_id`, `role_id`)
- **Kural:** Kayıtta `student` otomatik atanır.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `role_id` | uuid | ✓ | → DM-ROLES; uygulamadan yalnız `moderator` verilir ve geri alınır (FR-080) | |
| `granted_by` | uuid | — | → DM-PROFILES; otomatik atamada boştur | |
| `granted_at` | timestamptz | ✓ | | `now()` |

**Pazar yeri**

### DM-CATEGORIES — Kategoriler

- **Tablo:** `categories`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `parent_id` | uuid | — | → DM-CATEGORIES; boşsa ana kategoridir | |
| `name` | text | ✓ | | |
| `icon` | text | ? | | |
| `sort_order` | int | ? | | |

### DM-LISTINGS — İlanlar

- **Tablo:** `listings`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `owner_id` | uuid | ✓ | → DM-PROFILES | |
| `type` | enum | ✓ | `offer` \| `request` | |
| `category_id` | uuid | ✓ | → DM-CATEGORIES | |
| `title` | text | ✓ | 5–80 karakter | |
| `description` | text | ✓ | 20–2000 karakter | |
| `price` | int | ✓ | ≥ 1; üst sınır yok | |
| `capacity` | int | ✓ | `offer`: ≥ 1 · `request`: 1 | |
| `delivery_mode` | enum | ✓ | `online` \| `in_person` \| `both` | |
| `location_text` | text | koşullu | `in_person` ve `both` ise zorunlu; en çok 100 karakter | |
| `status` | enum | ✓ | `active` \| `paused` \| `closed` \| `removed`; geçişler FR-034'te | `active` |

- **Bütünlük kuralı:** `status` istemciden doğrudan yazılmaz; yalnız fonksiyonla değişir. Kapatma ve kaldırma, bekleyen başvuruların kredisini iade eder (FR-034).

### DM-BOOKINGS — Rezervasyonlar

- **Tablo:** `bookings`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `listing_id` | uuid | ✓ | → DM-LISTINGS | |
| `applicant_id` | uuid | ✓ | → DM-PROFILES; rezervasyonu açan | |
| `buyer_id` | uuid | ✓ | → DM-PROFILES; ilan türünden türetilir | |
| `seller_id` | uuid | ✓ | → DM-PROFILES; ilan türünden türetilir; `buyer_id` ≠ `seller_id` | |
| `price_snapshot` | int | ✓ | rezervasyon açıldığı andaki ilan fiyatı | |
| `fee_percent_snapshot` | int | ✓ | rezervasyon açıldığı andaki `platform_fee_percent`; 0–50 | |
| `status` | enum | ✓ | aşağıdaki tablo | `requested` |
| `note` | text | — | başvuru notu, en çok 500 karakter | |
| `accepted_at` | timestamptz | — | kabul anı | |
| `delivered_at` | timestamptz | — | teslim anı; otomatik tamamlama buradan sayılır | |
| `completed_at` | timestamptz | — | tamamlanma anı | |
| `cancelled_at` | timestamptz | — | iptal anı | |
| `cancelled_by` | uuid | — | → DM-PROFILES; iptal eden kullanıcı; askıya alma nedeniyle sistem iptal ettiyse boş | |
| `dispute_reason` | text | koşullu | alıcının yazdığı itiraz nedeni; itirazda zorunlu; 1–500 karakter | |

| Durum | Anlamı | Geçebileceği durum | Kim geçirir |
|---|---|---|---|
| `requested` | Başvuru yapıldı | `accepted`, `rejected` | ilan sahibi |
| | | `rejected` | sistem: ilan kapanınca ya da kaldırılınca; talep ilanında başka bir başvuru kabul edilince de ilan kapanır |
| | | `cancelled` | başvuran |
| `accepted` | Kabul edildi | `delivered` | satıcı |
| | | `cancelled` | satıcı |
| | | `disputed` | alıcı |
| `delivered` | Satıcı tamamlandı dedi | `completed` | alıcı ya da 48 saat sonra zamanlanmış görev |
| | | `disputed` | alıcı |
| `disputed` | Alıcı itiraz etti | `completed`, `refunded` | rezervasyona taraf olmayan moderatör |
| `completed` | Kredi satıcıya aktarıldı | — | |
| `rejected` · `cancelled` · `refunded` | Kredi alıcıya döndü | — | |

- **Askıya alma:** Taraflardan biri askıya alınırsa sistem `requested` ve `accepted` rezervasyonları `cancelled` yapar (FR-074).
- **Bütünlük kuralı:** Aynı başvuranın aynı ilanda açık durumda (`requested`, `accepted`, `delivered`, `disputed`) birden fazla rezervasyonu olamaz.

### DM-ESCROWS — Emanetler

- **Tablo:** `escrows`
- **Kural:** Teklif ilanında başvuru anında, talep ilanında kabul anında oluşur. Kabul edilmemiş talep başvurusunun emanet kaydı yoktur.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `booking_id` | uuid | ✓ | → DM-BOOKINGS; benzersiz | |
| `amount` | int | ✓ | `price_snapshot` değerine eşittir | |
| `fee_amount` | int | koşullu | yakılan kesinti (FR-042); ≥ 0; `released` olunca yazılır, `refunded` olunca boş kalır | |
| `status` | enum | ✓ | `held` \| `released` \| `refunded` | `held` |
| `resolved_by` | uuid | — | → DM-PROFILES; itirazı çözen moderatör | |
| `resolution_note` | text | — | itiraz kararının gerekçesi; itirazda zorunlu | |
| `resolved_at` | timestamptz | — | | |

### DM-REVIEWS — Değerlendirmeler

- **Tablo:** `reviews`; unique(`booking_id`, `reviewer_id`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `booking_id` | uuid | ✓ | → DM-BOOKINGS; durumu `completed` | |
| `reviewer_id` | uuid | ✓ | → DM-PROFILES | |
| `reviewee_id` | uuid | ✓ | → DM-PROFILES; rezervasyonun diğer tarafı | |
| `rating` | int | ✓ | 1–5 | |
| `comment` | text | — | en çok 500 karakter | |
| `removed_at` | timestamptz | — | moderatör kaldırdıysa dolu; gizlenir, ortalamaya ve sayıya girmez | |

**Ekonomi**

### DM-WALLETS — Cüzdanlar

- **Tablo:** `wallets`; birincil anahtar `user_id`
- **Amaç:** Kullanıcının bakiyesini, herkesin görebildiği profilden ayrı tutar. Satırı yalnız sahibi ve admin okur (SEC-006).
- **Kural:** Her profil için tam bir satır vardır; kayıtta oluşturulur. Yalnız fonksiyonlar yazar (SEC-007).

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `balance` | int | ✓ | ≥ 0 | 0 |

### DM-POINT-LEDGER — Kredi defteri

- **Tablo:** `point_ledger`
- **Kural:** Yalnız ekleme yapılır; satır güncellenmez ve silinmez.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `amount` | int | ✓ | ≠ 0; artı giriş, eksi çıkış | |
| `balance_after` | int | ✓ | ≥ 0 | |
| `type` | enum | ✓ | aşağıdaki tablo | |
| `ref_type` | text | — | ilgili kaydın türü: rezervasyon ya da oyun | |
| `ref_id` | uuid | — | ilgili kaydın kimliği | |
| `note` | text | koşullu | `admin_adjust` için zorunlu | |

| Tür | Yön | Ne zaman |
|---|---|---|
| `signup_bonus` | + | Doğrulama sonrası ilk giriş |
| `game_reward` | + | Günlük ödül sınırı içinde kazanılan bulmaca |
| `streak_bonus` | + | Seri tamamlandığında |
| `escrow_hold` | − | Alıcının kredisi emanete alındığında |
| `escrow_release` | + | Satıcıya net tutar aktarıldığında |
| `escrow_refund` | + | Alıcıya iade edildiğinde |
| `admin_adjust` | + ya da − | Admin düzeltmesinde |

Kesinti kullanıcı defterine yazılmaz; satıcının `escrow_release` satırı net tutardır. Yakılan tutar DM-ESCROWS `fee_amount` alanındadır.

### DM-ECONOMY-SETTINGS — Ekonomi ayarları

- **Tablo:** `economy_settings`; anahtarlar, başlangıç değerleri ve sınırlar FR-023'tedir.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `key` | text | ✓ | birincil anahtar | |
| `value` | int | ✓ | FR-023'teki sınırlar içinde | |
| `description` | text | ✓ | admin ekranında görünen açıklama | |
| `updated_by` | uuid | — | → DM-PROFILES | |
| `updated_at` | timestamptz | ✓ | | `now()` |

**Oyunlar**

### DM-GAMES — Oyunlar

- **Tablo:** `games`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `code` | text | ✓ | `sudoku` \| `sudoku_mini` \| `queensguard`; benzersiz | |
| `name` | text | ✓ | ekranda görünen ad | |
| `source_path` | text | ✓ | kaynak adresin yolu (`02` → MOD-GAMES tablosu) | |
| `is_active` | bool | ✓ | | `true` |

### DM-DAILY-PUZZLES — Günlük bulmacalar

- **Tablo:** `daily_puzzles`; unique(`game_id`, `puzzle_date`)
- **Kural:** İstemci yalnız `puzzle_date` değeri bugünden (Türkiye saati) ileri olmayan satırları okur (FR-060).

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `game_id` | uuid | ✓ | → DM-GAMES | |
| `puzzle_date` | date | ✓ | bulmacanın takvim günü | |
| `external_id` | text | ✓ | kaynaktaki `id`, ör. `sudoku-daily-2026-12-19` | |
| `difficulty` | text | ✓ | `easy` \| `medium` \| `hard` \| `expert` (`expert` yalnız Queensguard) | |
| `puzzle_data` | jsonb | ✓ | Sudoku: `givens` · Queensguard: `size` (5–12) ve `regions` | |

### DM-PUZZLE-SOLUTIONS — Bulmaca çözümleri

- **Tablo:** `private.puzzle_solutions`
- **Kural:** `private` şemasındadır; istemci hiçbir rolle okuyamaz (SEC-013).

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `puzzle_id` | uuid | ✓ | → DM-DAILY-PUZZLES; benzersiz | |
| `solution` | jsonb | ✓ | kaynaktaki `solution` dizisi | |

### DM-GAME-PLAYS — Kazanılan bulmacalar

- **Tablo:** `game_plays`; unique(`user_id`, `puzzle_id`)
- **Kural:** Satır yalnız bulmaca kazanılınca oluşur; `created_at` kazanma anıdır. Yanlış çözüm, süre ve deneme sayısı saklanmaz (FR-062).

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `puzzle_id` | uuid | ✓ | → DM-DAILY-PUZZLES | |
| `rewarded` | bool | ✓ | günlük ödül yazıldı mı | `false` |
| `ledger_id` | uuid | — | → DM-POINT-LEDGER; günlük ödül satırı | |

**Sohbet**

### DM-CONVERSATIONS — Sohbetler

- **Tablo:** `conversations`; unique(`user_a_id`, `user_b_id`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_a_id` | uuid | ✓ | → DM-PROFILES; `user_a_id < user_b_id` | |
| `user_b_id` | uuid | ✓ | → DM-PROFILES | |
| `user_a_last_read_at` | timestamptz | — | A'nın son okuma zamanı | |
| `user_b_last_read_at` | timestamptz | — | B'nin son okuma zamanı | |
| `last_message_at` | timestamptz | — | sohbet listesi buna göre sıralanır | |

### DM-MESSAGES — Mesajlar

- **Tablo:** `messages`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `conversation_id` | uuid | ✓ | → DM-CONVERSATIONS | |
| `sender_id` | uuid | koşullu | → DM-PROFILES; `text` için zorunlu, `system` için boş | |
| `kind` | enum | ✓ | `text` \| `system` | |
| `body` | text | ✓ | `text`: 1–2000 karakter | |
| `booking_id` | uuid | koşullu | → DM-BOOKINGS; `system` için zorunlu | |
| `deleted_at` | timestamptz | — | gönderen sildiyse dolu; yerinde "Bu mesaj silindi" görünür | |
| `removed_at` | timestamptz | — | moderatör kaldırdıysa dolu; yerinde "Bu mesaj kaldırıldı" görünür | |

- **Kural:** Silinen ya da kaldırılan mesajın metni taraflara gönderilmez; moderatör ve admin itirazda ve şikâyette görür (FR-055).

**Bildirim, moderasyon, kişisel listeler**

### DM-NOTIFICATIONS — Bildirimler

- **Tablo:** `notifications`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `type` | text | ✓ | değer listesi karara bağlanmadı (Açık sorular) | |
| `payload` | jsonb | ✓ | bildirimin bağlı olduğu kayıt bilgisi | |
| `read_at` | timestamptz | — | boşsa okunmamıştır | |

### DM-REPORTS — Şikâyetler

- **Tablo:** `reports`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `reporter_id` | uuid | ✓ | → DM-PROFILES | |
| `target_type` | enum | ✓ | `user` \| `listing` \| `message` \| `review` | |
| `target_id` | uuid | ✓ | şikâyet edilen kaydın kimliği | |
| `reason` | enum | ✓ | değer listesi karara bağlanmadı (`02` → Açık sorular) | |
| `details` | text | — | en çok 500 karakter | |
| `status` | enum | ✓ | `open` \| `resolved` \| `dismissed` | `open` |
| `handled_by` | uuid | — | → DM-PROFILES | |
| `handled_at` | timestamptz | — | | |
| `resolution_note` | text | — | | |

### DM-BLOCKS — Engellemeler

- **Tablo:** `blocks`; birincil anahtar (`blocker_id`, `blocked_id`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `blocker_id` | uuid | ✓ | → DM-PROFILES | |
| `blocked_id` | uuid | ✓ | → DM-PROFILES; `blocker_id`'den farklı | |

### DM-FAVORITES — Favoriler

- **Tablo:** `favorites`; birincil anahtar (`user_id`, `listing_id`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `listing_id` | uuid | ✓ | → DM-LISTINGS | |

## 3. Ortak kurallar

- Birleşik anahtarı olan `user_roles`, `blocks`, `favorites`, anahtarı `key` olan `economy_settings` ve anahtarı kullanıcı kimliği olan `profiles` ve `wallets` dışında her tabloda `id uuid` birincil anahtardır.
- Her tabloda `created_at timestamptz default now()` bulunur.
- Bakiye, defter ve emanet yalnız fonksiyonlarla yazılır (FR-022).
- `universities`, `departments`, `categories`, `games` ve `roles` satırları Supabase panelinden yönetilir; istemci yalnız okur (SEC-017).
- Hiçbir içerik kaydı kalıcı silinmez: mesaj `deleted_at` ya da `removed_at` ile işaretlenir, ilan kapatılır ya da kaldırılır, kullanıcı askıya alınır. Yalnız favori, engelleme ve moderatör rolü satırları geri alındığında silinir.

## 4. Postgres fonksiyonları

İstemcinin çağırdığı fonksiyonlar:

| Fonksiyon | Kim çağırır | Ne yapar |
|---|---|---|
| `claim_signup_bonus()` | öğrenci | Başlangıç bonusunu bir kez yükler (FR-006) |
| `apply_booking(listing_id, note)` | başvuran | Rezervasyonu açar; teklif ilanında emanete alır (FR-040) |
| `accept_booking(id)` | ilan sahibi | Kabul eder; talep ilanında emanete alır, ilanı kapatır ve bekleyen diğer başvuruları reddeder (FR-031) |
| `reject_booking(id)` | ilan sahibi | Reddeder, varsa emaneti iade eder |
| `cancel_booking(id)` | `requested` iken başvuran, `accepted` iken satıcı | İptal eder, varsa emaneti iade eder (FR-041) |
| `mark_delivered(id)` | satıcı | Teslim edildi olarak işaretler |
| `confirm_received(id)` | alıcı | Onaylar, krediyi kesintiyle aktarır (FR-042) |
| `open_dispute(id, reason)` | alıcı | Nedeniyle birlikte itiraz açar (FR-044) |
| `resolve_dispute(id, outcome, note)` | taraf olmayan moderatör | `completed` ya da `refunded` kararı verir |
| `submit_game(puzzle_id, solution)` | öğrenci | Çözümü doğrular; doğruysa kazanmayı, ödülü ve seriyi yazar, yanlışsa hiçbir şey yazmaz (FR-062) |
| `admin_adjust_balance(user_id, amount, note)` | admin | Gerekçeli kredi düzeltmesi (FR-025) |
| `update_economy_setting(key, value)` | admin | Ekonomi ayarını değiştirir (FR-023) |

İlan durumunu değiştiren, ilan kaldıran ve kullanıcıyı askıya alan işlemler de krediyi iade ettiği için fonksiyonla yapılır. E-posta yalnız Supabase Auth'ta bulunduğundan kullanıcı arama (FR-080) ve birden çok tabloyu toplayan istatistikler (FR-081) de fonksiyondur. Bu fonksiyonların adları karara bağlanmadı (Açık sorular).

Zamanlanmış görevler:

| Görev | Sıklık | Ne yapar |
|---|---|---|
| Günlük bulmaca çekme (Edge Function) | her gün 23:00; eksik kalanlar için 00:05 (Türkiye saati) | FR-060 |
| Otomatik tamamlama | saatte bir | FR-043 |

## Açık sorular

1. **?** işaretli alanlar (`city`, `faculty`, `icon`, `sort_order`) zorunlu mu?
2. Bildirim türlerinin listesi ve her türün `payload` içeriği nedir?
3. İlan durumunu değiştirme, ilan kaldırma, askıya alma, askıyı kaldırma, şikâyet çözme, kullanıcı arama, moderatör rolü verme ve istatistik için hangi fonksiyonlar yazılacak?
4. Silinen mesajın metni taraflardan gizli kalıp moderatöre açık olacak biçimde nerede saklanacak?
