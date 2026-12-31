---
id: P-03
baslik: Tablolar ve ilk veriler
durum: aktif
rev: 11
kod_rev: 11
son_karar: D-106
kaynaklar:
  - docs/02-functional-requirements.md@30
  - docs/03-technical-architecture.md@22
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@64
kapsar: [DM-UNIVERSITIES, DM-DEPARTMENTS, DM-PROFILES, DM-ROLES, DM-USER-ROLES, DM-CATEGORIES, DM-LISTINGS, DM-BOOKINGS, DM-ESCROWS, DM-REVIEWS, DM-WALLETS, DM-POINT-LEDGER, DM-ECONOMY-SETTINGS, DM-GAMES, DM-DAILY-PUZZLES, DM-PUZZLE-SOLUTIONS, DM-GAME-PLAYS, DM-CONVERSATIONS, DM-MESSAGES, DM-REMOVED-MESSAGE-TEXTS, DM-NOTIFICATIONS, DM-REPORTS, DM-BLOCKS, DM-FAVORITES, FR-020, FR-023, FR-032, ARCH-006, ARCH-013]
onkosul: [P-01]
cikti_dosyalari:
  - supabase/migrations/20261227000100_tables.sql
  - supabase/migrations/20261227000200_seed.sql
  - supabase/tests/010_tables.sql
---

# P-03 — Tablolar ve ilk veriler

<!-- PROMPT:BASLANGIC -->

## 1. Görev

24 tabloyu kısıtları ve indeksleriyle oluşturan migration dosyasını, ilk verileri yükleyen migration dosyasını ve bunların testlerini yaz. P-01'deki `supabase/` klasörü hazır kabul edilir.

## 2. Bağlam

Uygulamanın bütün verisi bu tablolardadır. `public` şemasında 22, istemciye kapalı `private` şemasında 2 tablo vardır. Yetki kuralları P-04'te, fonksiyonlar ve trigger'lar ilgili modül promptlarında yazılır. P-04 bitene kadar istemci hiçbir satırı okuyamaz: RLS bütün tablolarda açıktır ve hiç politika yoktur.

## 3. Veri modeli

**Zorunlu** sütununda ✓ `not null`, — boş olabilir, "koşullu" boş olabilir ama yazan koşulda doludur (tablo kısıtı) demektir. "→" yabancı anahtardır.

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
| `avatar_url` | text | — | Supabase Storage dosya yolu: `{id}/{uuid}.jpg` ya da `.png`; başka değeri reddeden kısıtı P-07 ekler. Dosya en çok 2 MB | |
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

### DM-CATEGORIES — Kategoriler

- **Tablo:** `categories`; unique(`parent_id`, `name`), boş `parent_id` değerleri eşit sayılır (`nulls not distinct`)

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `parent_id` | uuid | — | → DM-CATEGORIES; boşsa ana kategoridir | |
| `name` | text | ✓ | aynı düzeyde benzersiz | |
| `sort_order` | int | ✓ | listedeki sırası; aynı düzeydeki kategoriler arasında | |

### DM-LISTINGS — İlanlar

- **Tablo:** `listings`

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
- Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur. Kapasite tetikleyicisi, kabul fonksiyonuyla birlikte P-08'de üretilir. Buradaki tablo kısıtı en az 1'i ve talep ilanında 1'i denetler; 99 üst sınırının kısıtını P-09 ekler.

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

- **Tablo:** `economy_settings`; anahtarlar, başlangıç değerleri ve sınırlar aşağıdaki ilk verilerdedir.

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `key` | text | ✓ | birincil anahtar | |
| `value` | int | ✓ | ilk verilerdeki sınırlar içinde; tablo kısıtıdır | |
| `description` | text | ✓ | admin ekranında görünen açıklama; metinler aşağıdaki ilk verilerdedir | |
| `updated_by` | uuid | — | → DM-PROFILES | |
| `updated_at` | timestamptz | ✓ | | `now()` |

### DM-GAMES — Oyunlar

- **Tablo:** `games`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `code` | text | ✓ | `sudoku` \| `sudoku_mini` \| `queensguard`; benzersiz | |
| `name` | text | ✓ | ekranda görünen ad: Sudoku, Mini Sudoku, Queensguard | |
| `source_path` | text | ✓ | kaynak adresin yolu; değerler aşağıdaki ilk verilerdedir | |
| `is_active` | bool | ✓ | etkin olmayan oyunun dosyası çekilmez. Oyun listede, yeni oynama işleminde ve Defter tamamlanma hesabında yer almaz | `true` |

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
| `result_snapshot` | jsonb | ✓ | ilk başarı yanıtı, çözüm dizisini içermez. Alanlar `correct`, `rewarded`, `reward_amount`, `limit_reached`, `streak`, `streak_completed`, `streak_bonus`, `streak_days` | |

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

- Her katılımcının `last_read_at` ve `last_read_message_id` alanları birlikte boş ya da birlikte doludur. `mark_conversation_read` aynı sohbete ait mesajı doğrular (P-11).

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

### DM-NOTIFICATIONS — Bildirimler

- **Tablo:** `notifications`

| Alan | Tür | Zorunlu | Kural | Varsayılan |
|---|---|---|---|---|
| `user_id` | uuid | ✓ | → DM-PROFILES | |
| `type` | text | ✓ | aşağıdaki bildirim türlerinden biri | |
| `payload` | jsonb | ✓ | aşağıdaki tablonun türe göre belirlediği alanları taşıyan JSON nesnesi; tablo kısıtı yalnız JSON nesnesi olduğunu denetler, alanları bildirimi yazan fonksiyon doldurur | |
| `read_at` | timestamptz | — | boşsa okunmamıştır | |

**[FR-070] Bildirim türleri ve içerikleri.** Bildirimi yalnız backend yazar. Kimlik alanları JSON içinde UUID dizesi, `amount`, `days` ve `rating` ise tam sayıdır.

| Bildirim türü | Payload alanları |
|---|---|
| `booking_requested` | `booking_id` |
| `booking_accepted` | `booking_id` |
| `booking_rejected` | `booking_id` |
| `booking_withdrawn` | `booking_id` |
| `booking_cancelled` | `booking_id` |
| `booking_delivered` | `booking_id` |
| `booking_completed` | `booking_id`, `amount` |
| `booking_auto_completed` | `booking_id` |
| `dispute_opened` | `booking_id` |
| `dispute_resolved` | `booking_id` |
| `new_message` | `conversation_id` |
| `review_received` | `review_id`, `rating` |
| `streak_bonus` | `days`, `amount` |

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

**Ortak kurallar**

- Birleşik anahtarı olan `user_roles`, `blocks`, `favorites`, anahtarı `key` olan `economy_settings` ve anahtarı kullanıcı kimliği olan `profiles` ve `wallets` dışında her tabloda `id uuid primary key default gen_random_uuid()` bulunur.
- Her tabloda `created_at timestamptz not null default now()` bulunur; yalnız `point_ledger`'da varsayılan `clock_timestamp()`'tır.
- Kural sütunundaki satır içi uzunluk, aralık ve bağıntılar tablo `CHECK` kısıtıdır.
- `CHECK` koşulu yalnız kendi satırındaki değerlere bakar. `escrows.amount = bookings.price_snapshot` koşulunu emanet oluşturan rezervasyon fonksiyonu, `reviews` eklemesinde rezervasyonun `completed` olmasını RLS politikası, `daily_puzzles.difficulty = 'expert'` için Queensguard şartını Edge Function dosya doğrulaması zorlar. Başka tablo okuyan `CHECK` veya tablo okumasını sarmalayan `CHECK` fonksiyonu yazılmaz.
- Kredi hesaplarında işleme girmeden önce `bigint` kullanılır. `int` aralığı doğrulanıp yazılır. Bakiye 0–2.147.483.647, fiyat ve fiyat anlık değeri 1–2.147.483.647. Depolanan diğer kredi alanları kendi işaret ve değer kurallarıyla birlikte `int` aralığına uyar. Beklenen taşma `credit_limit_exceeded` ve tek transaction geri alımıdır.
- Metin uzunluğu UTF-8 Postgres değerinde `char_length(btrim(deger, ' '))` ile ölçülür; U+0020 dışındaki karakterler korunur. Parolada `btrim` uygulanmaz.
- Zorunlu metin ve koşulu gerçekleşen koşullu metin bu ölçüyle en az 1 karakterdir; yalnız boşluktan oluşamaz.
- Bakiye, defter ve emanet yalnız fonksiyonlarla yazılır (FR-022).
- Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.
- `universities`, `departments`, `categories`, `games` ve `roles` satırları Supabase panelinden yönetilir; istemci yalnız okur (SEC-017).
- Tür sütununda "enum" yazan alanlar Postgres enum türüdür: `account_status`, `listing_type`, `delivery_mode`, `listing_status`, `booking_status`, `escrow_status`, `ledger_type`, `message_kind`, `report_target`, `report_reason`, `report_status`. Değerlerin sırası tablodaki sıradır.
- Yabancı anahtarlarda silme kuralı yazılmaz (varsayılan: bağlı satır varken silinemez); yalnız `profiles.id` → `auth.users(id)` `on delete cascade`'dir.
- Yabancı anahtar ve kısıt adları Postgres'in varsayılan adlarıdır (ör. `listings_owner_id_fkey`); istemci sorguları bu adları kullanır.

**Ek kısıtlar ve indeksler**

| Tablo | Kısıt ya da indeks |
|---|---|
| `bookings` | `buyer_id <> seller_id`; `applicant_id in (buyer_id, seller_id)`; açık durumlarda (`requested`, `accepted`, `delivered`, `disputed`) benzersiz (`listing_id`, `applicant_id`); `disputed` iken `dispute_reason` dolu |
| `escrows` | `released` iken `fee_amount` dolu ve `fee_amount <= amount`; `held` ve `refunded` iken boş; `resolved_by` doluysa `resolution_note` dolu |
| `point_ledger` | `amount`'ın işareti türün yönüyle aynı; `admin_adjust` iken `note` ve `ref_id` dolu; `admin_adjust` satırlarında `ref_id` benzersiz; `ref_type` yalnız `booking`, `game_play`, `admin_adjust` ya da boş |
| `economy_settings` | anahtar yedi anahtardan biridir ve `value` o anahtarın sınırları içindedir; tek bir `check` iki kuralı birlikte zorlar |
| `messages` | `text` iken `sender_id` dolu, `booking_id` boş; `system` iken `sender_id` boş, `booking_id` ve `body` dolu; `text` mesajın `body`'si yalnız `deleted_at` ya da `removed_at` doluysa boş olabilir |
| `reviews` | `reviewer_id <> reviewee_id` |
| `blocks` | `blocker_id <> blocked_id` |
| `reports` | `open` iken benzersiz (`reporter_id`, `target_type`, `target_id`); `other` iken `details` dolu |
| indeksler | `listings (status, created_at desc)`, `listings (owner_id)`, `bookings (listing_id)`, `bookings (buyer_id, status)`, `bookings (seller_id, status)`, `bookings (status, delivered_at)`, `point_ledger (user_id, created_at desc)`, `messages (conversation_id, created_at desc)`, `messages (booking_id)`, `notifications (user_id, created_at desc)`, `reviews (reviewee_id, created_at desc)`, `reports (status, created_at)`, `conversations (user_b_id)` |

## 4. İş kuralları

1. **[FR-020]** `wallets.balance >= 0` bir veritabanı kısıtıdır; hiçbir kullanıcının bakiyesi sıfırın altına düşmez.
2. **[FR-032]** İlan fiyatı 1–2.147.483.647 arasında bir tam sayıdır.
3. **[FR-023]** Ekonomi ayarları yedi sabit anahtardır; sınırları tablo kısıtıdır.
4. **[ARCH-006]** Tablolar yalnız migration dosyalarıyla oluşur; Supabase panelinden elle değiştirilmez.

**İlk veriler.** Ayrı bir migration dosyasıyla, yeniden çalıştırılabilir biçimde (`on conflict do nothing`) yüklenir.

**Ekonomi ayarları:**

| `key` | `value` | Sınır | `description` |
|---|---|---|---|
| `signup_bonus` | 50 | 0–1000 | İlk girişte, bir kez |
| `game_reward` | 2 | 0–20 | Kazanılan her bulmaca |
| `daily_game_reward_limit` | 3 | 0–3 | Günde ödül alınan en çok bulmaca |
| `streak_days` | 7 | 2–30 | Bonus için gereken ardışık gün |
| `streak_bonus` | 50 | 0–500 | Seri tamamlanınca |
| `platform_fee_percent` | 10 | 0–50 | Tamamlanan işten yakılan |
| `auto_complete_hours` | 48 | 1–168 | Teslimden sonra yanıt gelmezse |

**Roller:** `admin` "Admin" · `moderator` "Moderatör" · `student` "Öğrenci"

**Oyunlar** (`{tarih}` yazısı olduğu gibi saklanır; bulmacayı çeken görev onu yıl-ay-gün biçimindeki tarihle değiştirir):

| `code` | `name` | `source_path` | `is_active` |
|---|---|---|---|
| `sudoku` | Sudoku | `/games/sudoku/dailies/{tarih}.json` | `true` |
| `sudoku_mini` | Mini Sudoku | `/games/sudoku/mini/dailies/{tarih}.json` | `true` |
| `queensguard` | Queensguard | `/games/queensguard/dailies/{tarih}.json` | `false` |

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

| Ad | E-posta alan adı |
|---|---|
| İnönü Üniversitesi | `ogr.inonu.edu.tr` |
| Örnek Üniversitesi | `ogr.ornekuni.edu.tr` |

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

`sort_order` aynı düzeydeki sıradır ve 1'den başlar.

## 5. Ekranlar

Bu promptta ekran yok.

## 6. Yetkilendirme

- 24 tablonun hepsinde `enable row level security` yazılır; bu promptta politika yazılmaz.
- `wallets`, `point_ledger` ve `escrows` tablolarında `anon`, `authenticated` ve `service_role` rollerinin `insert`, `update`, `delete` ve `truncate` izinleri tablolar oluşturulurken geri alınır.
- `private` şeması oluşturulur; `anon` ve `authenticated` rollerine bu şemada hiçbir izin verilmez. `config.toml`'daki API şemalarına `private` eklenmez.

## 7. Backend iletişimi

İlk tablo migration’ında testlerde sabitlenebilen `private.clock_now() RETURNS timestamptz` tanımlanır. Üretimde yalnız `transaction_timestamp()` döner, `public` ve istemci rolleri için yürütme izni verilmez. Domain fonksiyonları aynı şema nitelemesini kullanır.

Bu promptta istemci çağrısı yok.

## 8. Kısıtlar

- **Kullanılacak paketler:** Dart paketi yok. Postgres eklentisi olarak yalnız testlerde `pgtap` kullanılır.
- Migration dosyaları sırasıyla `20261227000100_tables.sql` ve `20261227000200_seed.sql` adını taşır.
- Dosyada tablolar yukarıdaki sırayla ve Türkçe bölüm yorumlarıyla durur. Her tabloya amacını söyleyen `comment on table` yazılır.

## 9. Kapsam dışı

- RLS politikaları ve sütun izinleri (P-04); fonksiyonlar, trigger'lar ve zamanlanmış görevler (P-05 ve sonrası).
- Test hesapları (P-05) ve örnek ilanlar: ilk veriler arasında kullanıcı ya da ilan yoktur.
- Buluta gönderme: geliştirici adımıdır; "Çıktı" bölümünün sonundadır.

**Adı geçen ama burada ya da önkoşullarda açıklanmayan kimlikler:**

- FR-030: İlan oluşturma (P-09)
- FR-034: İlan durumları (P-08, P-09, P-14)
- FR-042: Aktarım alıcı onayıyla (P-08, P-10)
- FR-055: Mesaj içeriği ve silme (P-11, P-14)
- FR-060: Bulmaca sunucuda çekilir ve gece yarısı yenilenir (P-12)
- FR-062: Oynama ve doğrulama (P-12, P-19)
- FR-073: Şikâyet (P-14)
- FR-074: İlan kaldırma, askıya alma ve askıyı kaldırma (P-14, P-15)
- FR-080: Moderatör rolü verme ve geri alma (P-15)
- SEC-006: Bakiye ve defter okuma (P-04, P-06, P-13)
- SEC-007: Bakiye, defter ve emanet yazma (P-04, P-06)
- SEC-013: Bulmaca çözümü okuma (P-04, P-12)
- SEC-016: Profil düzenleme (FR-007'deki alanlar) (P-04, P-07)
- SEC-029: Şikâyet okuma (P-04, P-14)

## 10. Çıktı

- `supabase/migrations/20261227000100_tables.sql`, `supabase/migrations/20261227000200_seed.sql`
- `supabase/tests/010_tables.sql`
- Bitince: `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | `npx --yes supabase@2.122.1 db reset` iki migration'ı hatasız uygular; `public` şemasında 22, `private` şemasında 2 tablo vardır ve hepsinde RLS açıktır | pgTAP |
| 2 | [FR-020] Bakiyeyi −1 yapan güncelleme kısıt hatası verir | pgTAP |
| 3 | [FR-032 AC1] 0, negatif ya da ondalıklı fiyatla ilan kaydedilemez. | pgTAP |
| 4 | [FR-023 AC2] Kesinti oranı 51 ya da −1 olarak kaydedilemez; sekizinci bir anahtar eklenemez | pgTAP |
| 5 | Aynı başvuranın aynı ilanda ikinci açık rezervasyonu eklenemez; ilki `rejected` olunca eklenebilir | pgTAP |
| 6 | Konumsuz `in_person` ilan, 4 karakterlik başlık ve kapasitesi 2 olan `request` ilanı eklenemez | pgTAP |
| 7 | Boş `body`'li `text` mesajı eklenemez; `deleted_at` dolu satırda `body` boş olabilir | pgTAP |
| 8 | Aynı `ref_id` ile iki `admin_adjust` satırı eklenemez | pgTAP |
| 9 | İlk veriler: 14 kategori (9 ana, 5 alt), 2 üniversite, 73 bölüm, 3 oyun, 3 rol, 7 ayar | pgTAP |
| 10 | İlk veride yalnız Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. | pgTAP |
| 11 | Aynı işlemde art arda eklenen iki defter satırından ikincisinin `created_at` değeri daha ileridir | pgTAP |
| 12 | İkinci bir "Dersler" ana kategorisi ve Dersler altında ikinci bir "Fizik" eklenemez; başka bir ana kategorinin altında "Fizik" eklenebilir | pgTAP |
| 13 | Konumu yalnız boşluk olan `in_person` ilan, `held` iken `fee_amount` dolu emanet ve `resolved_by` dolu, gerekçesi boş emanet eklenemez | pgTAP |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-016, D-018 | İtirazı admin de çözer; `avatar_url` dosya yoludur |
| 3 | 2026-12-23 | D-024, D-025 | `games.is_active` ve `escrows.resolved_by` alanlarının açıklaması |
| 4 | 2026-12-25 | — | Bildirim türleri ve payload alanları |
| 5 | 2026-12-25 | D-26, D-29, D-30 | İlan bütünlüğü, oyun sonuç alanı ve mesaj okuma sınırı |
| 6 | 2026-12-26 | D-034, D-035, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-26 | D-051, D-052, D-053 | Defter satırının saati; kategori benzersizliği; zorunlu metin ve emanet kısıtları |
| 9 | 2026-12-26 | D-054, D-055 | Kredi tablolarının yazma izni; bildirim içeriğinin denetimi |
| 10 | 2026-12-28 | D-071 | Fotoğraf yolunun biçimi |
| 11 | 2026-12-30 | D-079 | Kapasitenin üst sınırı |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-26 — rev 8 (geri yazmadan sonra rev 9) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261227000100_tables.sql`, `supabase/migrations/20261227000200_seed.sql`, `supabase/tests/010_tables.sql`
- **Doğrulama:** `db reset` iki migration'ı hatasız uyguladı · pgTAP: 186/186 geçti · `frontend/` değişmediği için Flutter analizi ve testleri çalıştırılmadı. Alanların türü, zorunluluğu ve varsayılanı ile bölüm listesi prompttan okunup veritabanıyla karşılaştırıldı; fark yok (24 tablo, 126 alan, 70 bölüm). Kurallar 204 ayrı biçimde geçici olarak bozuldu; testler hepsinde düştü. İlk veri dosyası ikinci kez çalıştırıldı; satır eklenmedi.
- **Kabul kontrolü:** 13/13
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Kredi tablolarının yazma izninin hangi adımda kapatılacağı yazmıyordu (ne) → D-054. Bildirim içeriğini kimin denetlediği açık değildi (ne) → D-055. `supabase start`, buluttaki PostgREST sürümünün imajı yayımlanmadığı için tamamlanmadı (ne) → D-056. Ondalıklı fiyat testte, API'deki gibi JSON'dan çevrilerek denenir; SQL içinde yazılan 10.5 değerini Postgres 11'e yuvarlar (nasıl). Queensguard testi, P-19'un `20261231000400` numaralı migration'ı uygulanana kadar oyunun pasif olmasını bekler (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

### 2026-12-26 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; iki migration bulut projesine (Postgres 17.12) hatasız uygulandı. Buluttaki sütunlar, kısıtlar, indeksler ve ilk veriler yereldekiyle aynı. Kredi tablolarında bağlantı rollerinin yazma izni yok; herkese açık anahtarla hiçbir satır okunamıyor.
- **Kabul kontrolü:** 13/13
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

### 2026-12-28 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-07 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; `avatar_url` kısıtı P-07'nin `20261228000300_profiles.sql` dosyasındadır.
- **Doğrulama:** pgTAP 564/564 geçti; kısıt `050_profiles.sql` ile denetlenir (D-071).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

### 2026-12-30 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; kapasitenin üst sınırı P-09'un `20261229000200_listings.sql` dosyasındadır.
- **Doğrulama:** pgTAP 957/957 geçti; kısıt `070_listings.sql` ile denetlenir (D-079).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
