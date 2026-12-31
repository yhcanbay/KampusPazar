---
tur: dokuman
durum: onayli
rev: 31
son_karar: D-098
guncelleme: 2026-12-31
---

# Veri Modeli

> Her tablo, alanları, ilişkileri ve bütünlük kuralları.

Veri tabanı Supabase Postgres'tir. `public` şemasında 22, istemciye kapalı `private` şemasında 2 tablo vardır.

**Zorunlu** sütununda ✓ zorunlu, — isteğe bağlı demektir.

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
    messages ||--o| removed_message_texts : "private"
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
| `is_active` | bool | ✓ | pasif üniversiteye kayıt yapılamaz | `true` |

### DM-DEPARTMENTS — Bölümler

- **Tablo:** `departments`
- **Amaç:** Üniversitelerin bölümleri.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `university_id` | uuid | ✓ | → DM-UNIVERSITIES | |
| `name` | text | ✓ | aynı üniversitede benzersiz: unique(`university_id`, `name`) | |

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
| `avatar_url` | text | — | Supabase Storage dosya yolu: `{id}/{uuid}.jpg` ya da `.png`; başka değer reddedilir. Dosya en çok 2 MB | |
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

- **Tablo:** `categories`; unique(`parent_id`, `name`), boş `parent_id` değerleri eşit sayılır (`nulls not distinct`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `parent_id` | uuid | — | → DM-CATEGORIES; boşsa ana kategoridir | |
| `name` | text | ✓ | aynı düzeyde benzersiz | |
| `sort_order` | int | ✓ | listedeki sırası; aynı düzeydeki kategoriler arasında | |

### DM-LISTINGS — İlanlar

- **Tablo:** `listings`
- **Bütünlük:** Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur. Şema oluştuktan sonra rezervasyon fonksiyonlarıyla birlikte `before update of capacity` tetikleyicisi kurulur.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `owner_id` | uuid | ✓ | → DM-PROFILES | |
| `type` | enum | ✓ | `offer` \| `request`; ilan oluştuktan sonra değişmez (FR-030) | |
| `category_id` | uuid | ✓ | → DM-CATEGORIES | |
| `title` | text | ✓ | 5–80 karakter | |
| `description` | text | ✓ | 20–2000 karakter | |
| `price` | int | ✓ | 1–2.147.483.647 | |
| `capacity` | int | ✓ | `offer`: 1–99 · `request`: 1 | |
| `delivery_mode` | enum | ✓ | `online` \| `in_person` \| `both` | |
| `location_text` | text | koşullu | `in_person` ve `both` ise zorunlu; en çok 100 karakter | |
| `status` | enum | ✓ | `active` \| `paused` \| `closed` \| `removed`; geçişler FR-034'te | `active` |

- **Bütünlük kuralı:** `status` istemciden doğrudan yazılmaz; yalnız fonksiyonla değişir. Kapatma ve kaldırma, bekleyen başvuruların kredisini iade eder (FR-034). Kaldırılan ilan düzenlenemez.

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
| `status_changed_at` | timestamptz | ✓ | durumun son değiştiği an; her geçişte fonksiyon yazar | `now()` |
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
| `disputed` | Alıcı itiraz etti | `completed`, `refunded` | rezervasyona taraf olmayan moderatör ya da admin |
| `completed` | Kredi satıcıya aktarıldı | — | |
| `rejected` · `cancelled` · `refunded` | Kredi alıcıya döndü | — | |

- **Askıya alma:** Taraflardan biri askıya alınırsa sistem `requested` ve `accepted` rezervasyonları `cancelled` yapar (FR-074).
- **Bütünlük kuralı:** Aynı başvuranın aynı ilanda açık durumda (`requested`, `accepted`, `delivered`, `disputed`) birden fazla rezervasyonu olamaz.

### DM-ESCROWS — Emanetler

- **Tablo:** `escrows`
- **Kural:** Teklif ilanında başvuru anında, talep ilanında kabul anında oluşur. Kabul edilmemiş talep başvurusunun emanet kaydı yoktur.
- **Okuma:** Rezervasyonu görebilen, emanetini de görür (SEC-030). Politika bunu, `bookings` okuma kuralının aynısına bakan `private.can_see_booking(p_booking_id)` ile denetler.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `booking_id` | uuid | ✓ | → DM-BOOKINGS; benzersiz | |
| `amount` | int | ✓ | `price_snapshot` değerine eşittir | |
| `fee_amount` | int | koşullu | yakılan kesinti (FR-042); ≥ 0; yalnız `released` iken doludur, `held` ve `refunded` iken boştur | |
| `status` | enum | ✓ | `held` \| `released` \| `refunded` | `held` |
| `resolved_by` | uuid | — | → DM-PROFILES; itirazı çözen moderatör ya da admin | |
| `resolution_note` | text | koşullu | itiraz kararının gerekçesi; `resolved_by` doluysa zorunlu; 1–500 karakter | |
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
| `balance` | int | ✓ | 0–2.147.483.647 | 0 |

### DM-POINT-LEDGER — Kredi defteri

- **Tablo:** `point_ledger`
- **Kural:** Yalnız ekleme yapılır; satır güncellenmez ve silinmez. `created_at` satırın yazıldığı andır (varsayılanı `clock_timestamp()`); aynı işlemde yazılan satırlar da yazılış sırasıyla durur.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `amount` | int | ✓ | ≠ 0; artı giriş, eksi çıkış | |
| `balance_after` | int | ✓ | ≥ 0 | |
| `type` | enum | ✓ | aşağıdaki tablo | |
| `ref_type` | text | — | ilgili kaydın türü: rezervasyon, oyun ya da kredi düzeltme | |
| `ref_id` | uuid | — | ilgili kaydın kimliği; `admin_adjust` için işlem anahtarıdır ve bu türde benzersizdir (ARCH-010) | |
| `note` | text | koşullu | `admin_adjust` için zorunlu; 1–200 karakter | |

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
| `description` | text | ✓ | admin ekranında görünen açıklama; metinler `05` → SCR-025 | |
| `updated_by` | uuid | — | → DM-PROFILES | |
| `updated_at` | timestamptz | ✓ | | `now()` |

**Oyunlar**

### DM-GAMES — Oyunlar

- **Tablo:** `games`
- **İlk veriler:** Yalnız etkin (`games.is_active = true`) oyunların dosyaları çekilir ve bu oyunlar Oyunlar ile Defter hesaplarında kullanılır. İlk verilerde Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. Queensguard ekranı teslim edilince onun migration dosyası oyunu etkinleştirir.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `code` | text | ✓ | `sudoku` \| `sudoku_mini` \| `queensguard`; benzersiz | |
| `name` | text | ✓ | ekranda görünen ad: Sudoku, Mini Sudoku, Queensguard | |
| `source_path` | text | ✓ | kaynak adresin yolu (`02` → MOD-GAMES tablosu) | |
| `is_active` | bool | ✓ | etkin olmayan oyunun dosyası çekilmez. Oyun listede, yeni oynama işleminde ve Defter tamamlanma hesabında yer almaz | `true` |

### DM-DAILY-PUZZLES — Günlük bulmacalar

- **Tablo:** `daily_puzzles`; unique(`game_id`, `puzzle_date`)
- **Kural:** İstemci yalnız `puzzle_date` değeri bugünden (Türkiye saati) ileri olmayan satırları okur (FR-060). Okuma politikası bugünü `private.turkey_today()` fonksiyonundan alır; bu fonksiyon `private.clock_now()` değerini kullanır. İstemci rolleri `private.clock_now()` fonksiyonunu doğrudan çalıştıramaz.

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
| `result_snapshot` | jsonb | ✓ | ilk başarı yanıtı, çözüm dizisini içermez. Alanlar `correct`, `rewarded`, `reward_amount`, `limit_reached`, `streak`, `streak_completed`, `streak_bonus`, `streak_days` | |

**Sohbet**

### DM-CONVERSATIONS — Sohbetler

- **Tablo:** `conversations`; unique(`user_a_id`, `user_b_id`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_a_id` | uuid | ✓ | → DM-PROFILES; `user_a_id < user_b_id` | |
| `user_b_id` | uuid | ✓ | → DM-PROFILES | |
| `user_a_last_read_at` | timestamptz | — | A için son okunan mesajın `created_at` değeri | |
| `user_a_last_read_message_id` | uuid | — | A için son okunan mesajın `id` değeri | |
| `user_b_last_read_at` | timestamptz | — | B için son okunan mesajın `created_at` değeri | |
| `user_b_last_read_message_id` | uuid | — | B için son okunan mesajın `id` değeri | |
| `last_message_at` | timestamptz | — | sohbet listesi buna göre sıralanır; trigger yazar | |

- **Bütünlük:** Her katılımcının okuma zamanı ile okuma mesajı kimliği birlikte boş ya da birlikte doludur. `mark_conversation_read` aynı sohbete ait mesajdan türetir ve sınırı geriye almaz.

### DM-MESSAGES — Mesajlar

- **Tablo:** `messages`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `conversation_id` | uuid | ✓ | → DM-CONVERSATIONS | |
| `sender_id` | uuid | koşullu | → DM-PROFILES; `text` için zorunlu, `system` için boş | |
| `kind` | enum | ✓ | `text` \| `system` | |
| `body` | text | koşullu | `text`: 1–2000 karakter; mesaj silinince ya da kaldırılınca boşaltılır, diğer mesajlarda zorunlu | |
| `booking_id` | uuid | koşullu | → DM-BOOKINGS; `system` için zorunlu | |
| `deleted_at` | timestamptz | — | gönderen sildiyse dolu; yerinde "Bu mesaj silindi" görünür | |
| `removed_at` | timestamptz | — | moderatör kaldırdıysa dolu; yerinde "Bu mesaj kaldırıldı" görünür | |

- **Kural:** Mesaj silinince ya da kaldırılınca metni DM-REMOVED-MESSAGE-TEXTS'e taşınır ve `body` boşaltılır; böylece canlı mesajlarla da taraflara gitmez. Moderatör ve admin metni itirazda ve şikâyette fonksiyonla okur (FR-055).

### DM-REMOVED-MESSAGE-TEXTS — Silinen mesajların metinleri

- **Tablo:** `private.removed_message_texts`
- **Kural:** `private` şemasındadır; istemci hiçbir rolle doğrudan okuyamaz. Satırı, mesajı silen ya da kaldıran fonksiyon yazar. Önce silinip sonra kaldırılan mesajın tek satırı olur.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `message_id` | uuid | ✓ | → DM-MESSAGES; benzersiz | |
| `body` | text | ✓ | mesajın özgün metni | |

**Bildirim, moderasyon, kişisel listeler**

### DM-NOTIFICATIONS — Bildirimler

- **Tablo:** `notifications`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `type` | text | ✓ | FR-070'teki türlerden biri | |
| `payload` | jsonb | ✓ | içeriği türe göre FR-070'teki tablodadır; tablo kısıtı yalnız JSON nesnesi olduğunu denetler, alanları bildirimi yazan fonksiyon doldurur | |
| `read_at` | timestamptz | — | boşsa okunmamıştır | |

### DM-REPORTS — Şikâyetler

- **Tablo:** `reports`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `reporter_id` | uuid | ✓ | → DM-PROFILES | |
| `target_type` | enum | ✓ | `user` \| `listing` \| `message` \| `review` | |
| `target_id` | uuid | ✓ | şikâyet edilen kaydın kimliği | |
| `reason` | enum | ✓ | `spam` \| `abuse` \| `fraud` \| `academic_dishonesty` \| `other` | |
| `details` | text | koşullu | `other` için zorunlu; en çok 500 karakter | |
| `status` | enum | ✓ | `open` \| `resolved` \| `dismissed` | `open` |
| `handled_by` | uuid | — | → DM-PROFILES; kararı veren moderatör ya da admin | |
| `handled_at` | timestamptz | — | karar anı | |

- **Bütünlük kuralı:** Aynı kişinin aynı içerik (`target_type`, `target_id`) hakkında birden fazla `open` şikâyeti olamaz.
- **Kural:** Karar, içerik hakkındaki bütün `open` şikâyetleri tek işlemde kapatır. İçeriği önceden kaldırılmış şikâyet `resolved` olur (FR-073). Şikâyet eden kendi şikâyetini okuyamaz (SEC-029).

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

- `CHECK` koşulu yalnız kendi satırındaki değerlere bakar. `escrows.amount = bookings.price_snapshot` koşulunu emanet oluşturan rezervasyon fonksiyonu, `reviews` eklemesinde rezervasyonun `completed` olmasını RLS politikası, `daily_puzzles.difficulty = 'expert'` için Queensguard şartını Edge Function dosya doğrulaması zorlar. Başka tablo okuyan `CHECK` veya tablo okumasını sarmalayan `CHECK` fonksiyonu yazılmaz.
- Kredi hesaplarında işleme girmeden önce `bigint` kullanılır. `int` aralığı doğrulanıp yazılır. Bakiye 0–2.147.483.647, fiyat ve fiyat anlık değeri 1–2.147.483.647. Depolanan diğer kredi alanları kendi işaret ve değer kurallarıyla birlikte `int` aralığına uyar. Beklenen taşma `credit_limit_exceeded` ve tek transaction geri alımıdır.
- Metin uzunluğu UTF-8 Postgres değerinde `char_length(btrim(deger, ' '))` ile ölçülür; U+0020 dışındaki karakterler korunur. Parolada `btrim` uygulanmaz.
- Zorunlu metin ve koşulu gerçekleşen koşullu metin bu ölçüyle en az 1 karakterdir; yalnız boşluktan oluşamaz.

- Birleşik anahtarı olan `user_roles`, `blocks`, `favorites`, anahtarı `key` olan `economy_settings` ve anahtarı kullanıcı kimliği olan `profiles` ve `wallets` dışında her tabloda `id uuid` birincil anahtardır.
- Her tabloda `created_at timestamptz default now()` bulunur; yalnız `point_ledger`'da varsayılan `clock_timestamp()`'tır.
- Bakiye, defter ve emanet yalnız fonksiyonlarla yazılır (FR-022).
- Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur. `insert`, `update`, `delete` ve `truncate` izinleri, tabloları oluşturan migration'da bu rollerden geri alınır.
- `service_role` rolüne bu üç tablo dışındaki bütün `public` tablolarında `select`, `insert`, `update` ve `delete`, üç kredi tablosunda yalnız `select` izni migration'da açıkça verilir; Supabase'in varsayılan izinlerine güvenilmez.
- `universities`, `departments`, `categories`, `games` ve `roles` satırları Supabase panelinden yönetilir; istemci yalnız okur (SEC-017).
- Hiçbir içerik kaydı kalıcı silinmez: mesaj `deleted_at` ya da `removed_at` ile işaretlenir, ilan kapatılır ya da kaldırılır, kullanıcı askıya alınır. Yalnız favori, engelleme ve moderatör rolü satırları geri alındığında silinir.

## 4. Postgres fonksiyonları

İstemcinin çağırdığı fonksiyonlar:

| Fonksiyon | Kim çağırır | Ne yapar |
|---|---|---|
| `claim_signup_bonus()` | öğrenci | Başlangıç bonusunu bir kez yükler (FR-006) |
| `apply_booking(listing_id, price, note)` | başvuran | `price`, başvuranın ekranda gördüğü fiyattır; ilanın fiyatından farklıysa reddeder (FR-045). Rezervasyonu açar; teklif ilanında emanete alır (FR-040) |
| `accept_booking(id)` | ilan sahibi | Kabul eder; talep ilanında emanete alır, ilanı kapatır ve bekleyen diğer başvuruları reddeder (FR-031) |
| `reject_booking(id)` | ilan sahibi | Reddeder, varsa emaneti iade eder |
| `cancel_booking(id)` | `requested` iken başvuran, `accepted` iken satıcı | İptal eder, varsa emaneti iade eder (FR-041). Rezervasyon başka durumdaysa başvuran ve satıcı `state_changed`, hiçbir durumda iptal edemeyen kişi (talep ilanının sahibi, taraf olmayan) `forbidden` alır |
| `mark_delivered(id)` | satıcı | Teslim edildi olarak işaretler |
| `confirm_received(id)` | alıcı | Onaylar, krediyi kesintiyle aktarır (FR-042) |
| `open_dispute(id, reason)` | alıcı | Nedeniyle birlikte itiraz açar (FR-044) |
| `resolve_dispute(id, outcome, note)` | taraf olmayan moderatör ya da admin | `completed` ya da `refunded` kararı verir |
| `submit_game(puzzle_id, solution)` | öğrenci | Çözümü doğrular; doğruysa kazanmayı, ödülü, seriyi ve sonuç nesnesini aynı işlemde yazar. Aynı gün kazanılmışsa ilk sonucu aynen döner. Önceki gün `puzzle_expired` döner. Pasif oyunda yeni kazanma yazılmaz (FR-060, FR-062) |
| `admin_adjust_balance(user_id, amount, note, request_id)` | admin | Gerekçeli kredi düzeltmesi. Aynı `request_id` aynı kullanıcı, tutar ve gerekçeyle gelirse yeni hareket yazmadan güncel bakiyeyi döner; biri farklıysa `state_changed`, hedef kullanıcı boşsa ya da yoksa `invalid_input` ile reddeder (FR-025) |
| `get_admin_adjustment_status(request_id, user_id)` | admin | Salt okunur. İşlem anahtarının defter kaydı hedefe aitse `applied: true` ve hedefin güncel `balance` değeri döner. Kayıt yoksa `applied: false` ve `balance: null`; başka hedefe aitse `state_changed` döner (FR-025) |
| `update_economy_setting(key, value)` | admin | Ekonomi ayarını değiştirir (FR-023) |
| `set_listing_status(listing_id, status)` | ilan sahibi | İlanı `active`, `paused` ya da `closed` yapar; kapatınca bekleyen başvuruları reddeder ve iade eder (FR-034) |
| `resolve_report(report_id, decision)` | şikâyetle ilgisi olmayan moderatör ya da admin | Kararı uygular ve içerik hakkındaki bütün açık şikâyetleri kapatır (FR-073) |
| `set_user_suspension(user_id, suspended)` | moderatör, admin | Hesabı askıya alır ya da askıyı kaldırır; askıya alınca açık rezervasyonları iptal ve iade eder (FR-074) |
| `set_moderator_role(user_id, is_moderator)` | admin | Moderatör rolünü verir ya da geri alır (FR-080) |
| `search_users(query, filter, page)` | moderatör, admin | Kullanıcı arar; `filter`: `all`, `moderators`, `suspended`. E-posta yalnız admine döner (FR-080) |
| `get_admin_stats()` | admin | İstatistikleri ve denetim eşitliğini hesaplar (FR-081) |
| `delete_message(message_id)` | mesajı yazan | Mesajı siler, metnini ayrı tabloya taşır (FR-055) |
| `get_dispute_messages(booking_id, before, before_id)` | itirazın tarafı olmayan moderatör ya da admin | İtirazlı rezervasyonun sohbetini, silinen metinlerle birlikte 30'ar döner (FR-044) |
| `get_reported_message(report_id)` | şikâyetle ilgisi olmayan moderatör ya da admin | Yalnız şikâyet edilen mesajı, silinmişse metniyle döner (FR-073) |
| `get_open_reports()` | moderatör, admin | Açık şikâyetleri en eskisi üstte döner; aynı içeriğin şikâyetlerini birleştirir. Her satırda içeriğin başlığı ya da sahibinin adı, nedenler, şikâyet sayısı ve ilk şikâyetin tarihi bulunur. Çağıranın kendisi hakkındaki şikâyetler gelmez (FR-073) |
| `get_conversations(before, before_id)` | giriş yapmış herkes | Çağıranın sohbetlerini son mesaja göre en yeni üstte, 20'şer döner: karşı taraf, son mesaj ve okunmamış sayısı (FR-054) |
| `get_unread_message_count()` | giriş yapmış herkes | Çağıranın bütün sohbetlerindeki okunmamış mesajların toplamını döner (FR-054) |
| `mark_conversation_read(conversation_id, through_message_id)` | sohbetin katılımcısı | Mesajın aynı sohbette olduğunu doğrular. Katılımcının okuma sınırını en çok o mesaja kadar ileri alır. Ardında okunmamış mesaj yoksa bildirimi de okundu yapar (FR-054, FR-070) |
| `is_conversation_blocked(conversation_id)` | sohbetin katılımcısı | Sohbetin engelleme nedeniyle kapalı olup olmadığını döner; engeli kimin koyduğunu söylemez (FR-052) |
| `get_listed_listings(search, university_id, department_id)` | giriş yapmış herkes | Listelerde görünebilecek ilanları döner: `active`, sahibi askıda olmayan ve çağıranla sahibi arasında engelleme bulunmayan ilanlar. `search` doluysa başlıkta ve açıklamada arar; `university_id` ya da `department_id` doluysa yalnız sahibi o üniversitede ya da bölümde olan ilanları döner. İlanlar, Favoriler ve Defter ekranları listelerini bundan alır; diğer süzgeçler ve sıralama sorguya eklenir (FR-035, FR-071, FR-075) |
| `get_listing_active_count(listing_id)` | ilanı görebilen herkes | İlanın dolu yer sayısını döner; kimlerin başvurduğunu söylemez (FR-031) |

`admin_adjust_balance` aynı işlem anahtarı için cüzdan kilidinden önce işlem kapsamlı bir danışma kilidi alır. Benzersizlik ve içerik karşılaştırması kilit sonrası denetlenir. Durum sorgusunda satır bulunmaması, sonucu belirsiz isteğin anahtarının değiştirilmesine izin vermez.

Sohbetlerde sıralama `(last_message_at, conversation_id)`, mesajlarda `(created_at, id)` ikilisiyle yapılır. Bir sayfa devam ederken ikilinin iki değeri de gönderilir. Mesajlar ekranda eski tarihten yeniye ilerler.

`resolve_report` kararları:

| `decision` | Ne yapar | Şikâyetin durumu |
|---|---|---|
| `remove_content` | ilanı, mesajı ya da değerlendirmeyi kaldırır | `resolved` |
| `remove_and_suspend` | içeriği kaldırır ve sahibini askıya alır | `resolved` |
| `suspend` | kullanıcıyı askıya alır; yalnız kullanıcı şikâyetinde | `resolved` |
| `dismiss` | hiçbir şeyi değiştirmez | `dismissed` |
| `close` | yalnız içerik zaten kalkmışsa ya da kullanıcı zaten askıdaysa | `resolved` |

İlan kaldırmanın ayrı bir fonksiyonu yoktur; ilan yalnız şikâyet kararıyla kaldırılır.

**Askı kontrolü:** `check_request()`, istemcinin her tablo sorgusundan ve fonksiyon çağrısından önce kendiliğinden çalışır (Supabase'in `pgrst.db_pre_request` ayarı). İsteği gönderen hesap askıdaysa `account_suspended` hatası döner ve istek yapılmaz; oturumsuz istekler geçer (SEC-101). Bu ayar canlı mesajları ve dosya işlemlerini kapsamaz; aynı kontrol `messages` tablosunun ve profil fotoğraflarının yetki kurallarında da bulunur. `public.check_session()` yalnız `authenticated` rolüne açıktır. Etkin hesabı doğrular ve başarılıysa `true` döner. Askıdaki hesap için `account_suspended`, profili olmayan hesap için `forbidden` döner.

Trigger'lar:

| Trigger | Ne zaman | Ne yapar |
|---|---|---|
| Kayıt | `auth.users`'a satır eklenince | Kayıt kurallarını denetler; profili, `student` rolünü ve cüzdanı oluşturur (FR-002) |
| Puan | `reviews`'a satır eklenince ya da `removed_at` dolunca | `rating_avg` ve `rating_count` değerlerini hesaplar (FR-046) |
| Değerlendirme bildirimi | `reviews`'a satır eklenince | `review_received` bildirimini yazar (FR-070) |
| Mesajın saati | `messages`'a satır eklenmeden önce | Sohbet satırını kilitler ve `created_at` değerini o anki saatten verir; değer, sohbetin son mesajından her zaman sonradır. Mesajların saat sırası kaydedilme sırasıyla aynı olur (FR-053, FR-054) |
| Mesaj | `messages`'a satır eklenince | Sohbetin `last_message_at` değerini yazar; `text` türünde, gerekiyorsa `new_message` bildirimini de yazar (FR-070) |
| Bölüm | `profiles`'ta `department_id` değişince | Yeni bölüm kullanıcının üniversitesinden değilse değişikliği reddeder (FR-007) |

Fonksiyonların döndüğü hata kodları:

| Kod | Ne zaman | Ekranda |
|---|---|---|
| `credit_limit_exceeded` | yeni bakiye ya da kredi tutarı int üst sınırını aşar; işlem geri alınır | "Kredi tutarı desteklenen sınırı aşıyor." |
| `insufficient_balance` | bakiye yetmiyor | başvuru, kabul ve kredi düzeltmenin kendi metni |
| `price_changed` | ilanın fiyatı, başvuranın gördüğünden farklı | SCR-007 |
| `capacity_full` | teklif ilanının kontenjanı dolu | SCR-012 |
| `state_changed` | kayıt, işlemin beklediği durumda değil | UX-007, değişen kayıt |
| `puzzle_expired` | bulmacanın günü geçmiş | SCR-016 ve SCR-017, "Yeni gün başladı." |
| `account_suspended` | istek gönderen hesap askıda | oturum kapanır; SCR-001'deki askı metni |
| `forbidden` | işlemi yapmaya yetkisi yok | UX-007, beklenmeyen hata |
| `invalid_input` | alan kurallarına uymayan değer | UX-007, beklenmeyen hata; ekran aynı kuralı göndermeden önce denetler |

Zamanlanmış görevler:

| Görev | Sıklık | Ne yapar |
|---|---|---|
| Günlük bulmaca çekme (Edge Function) | her gün 23:00, ertesi gün için; her saatin 5. dakikasında, bugünün eksik kalanları için (Türkiye saati) | FR-060 |
| Otomatik tamamlama | saatte bir | FR-043 |

## 5. İlk veriler

Kategoriler, üniversiteler, bölümler, oyunlar (`02` → MOD-GAMES), roller ve ekonomi ayarları (FR-023) bir migration dosyasıyla yüklenir.

**Kategoriler** (tablodaki sırayla):

| Ana kategori | Alt kategoriler |
|---|---|
| Dersler | Matematik, Fizik, Kimya, Programlama, İstatistik |
| Ödev ve proje | yok |
| Sınav hazırlık | yok |
| Yabancı dil | yok |
| Tasarım ve sunum | yok |
| Bilgisayar ve telefon | yok |
| Spor ve hobi | yok |
| Günlük işler | yok |
| Diğer | yok |

**Üniversiteler:**

| Ad | E-posta alan adı | Neden |
|---|---|---|
| İnönü Üniversitesi | `ogr.inonu.edu.tr` | gerçek kullanıcılar |
| Örnek Üniversitesi | `ogr.ornekuni.edu.tr` | ilk admin ve test hesapları; gerçek bir kurum değildir |

**Örnek Üniversitesi'nin bölümleri:** Bilgisayar Mühendisliği, Matematik, Fizik

**İnönü Üniversitesi'nin bölümleri** (70; ekranda ada göre sıralanır, "Diğer" en sondadır):

| Birim | Bölümler |
|---|---|
| Devlet Konservatuvarı | Türk Halk Müziği, Türk Sanat Müziği |
| Diş Hekimliği | Diş Hekimliği |
| Eczacılık | Eczacılık |
| Eğitim | Fen Bilgisi Öğretmenliği, İlköğretim Matematik Öğretmenliği, İngilizce Öğretmenliği, Müzik Öğretmenliği, Okul Öncesi Öğretmenliği, Özel Eğitim Öğretmenliği, Rehberlik ve Psikolojik Danışmanlık, Resim-İş Öğretmenliği, Sınıf Öğretmenliği, Sosyal Bilgiler Öğretmenliği, Türkçe Öğretmenliği |
| Fen-Edebiyat | Biyoloji, Coğrafya, Felsefe, Fizik, İngiliz Dili ve Edebiyatı, Kimya, Matematik, Moleküler Biyoloji ve Genetik, Psikoloji, Sosyoloji, Tarih, Türk Dili ve Edebiyatı |
| Güzel Sanatlar ve Tasarım | Gastronomi ve Mutfak Sanatları, Grafik Tasarımı, Müzik Teknolojisi, Müzikoloji, Peyzaj Mimarlığı, Resim, Seramik |
| Hemşirelik | Hemşirelik |
| Hukuk | Hukuk |
| İktisadi ve İdari Bilimler | Çalışma Ekonomisi ve Endüstri İlişkileri, Ekonometri, İktisat, İşletme, Maliye, Siyaset Bilimi ve Kamu Yönetimi, Siyaset Bilimi ve Uluslararası İlişkiler, Uluslararası Ticaret ve İşletmecilik |
| İlahiyat | İlahiyat |
| İletişim | Gazetecilik, Halkla İlişkiler ve Tanıtım, Radyo, Televizyon ve Sinema |
| Mühendislik | Bilgisayar Mühendisliği, Biyomedikal Mühendisliği, Elektrik-Elektronik Mühendisliği, Gıda Mühendisliği, İnşaat Mühendisliği, Kimya Mühendisliği, Maden Mühendisliği, Makine Mühendisliği, Yazılım Mühendisliği |
| Sağlık Bilimleri | Beslenme ve Diyetetik, Çocuk Gelişimi, Dil ve Konuşma Terapisi, Ebelik, Fizyoterapi ve Rehabilitasyon, Gerontoloji, Odyoloji |
| Spor Bilimleri | Antrenörlük Eğitimi, Beden Eğitimi ve Spor Öğretmenliği, Engellilerde Beden Eğitimi ve Spor Öğretmenliği, Spor Yöneticiliği |
| Tıp | Tıp |
| Meslek yüksekokulları ve listede olmayanlar | Diğer |

Birim adı yalnız bu listeyi okunur kılmak içindir; tabloya yazılmaz. "Radyo, Televizyon ve Sinema" tek bölümdür.

## Açık sorular

Açık soru kalmadı.
