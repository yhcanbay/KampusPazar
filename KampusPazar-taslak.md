> GEÇERSİZ: Bu dosya ilk taslaktır, kuralları değişti. Kod yazarken kullanma; güncel kaynak docs/ klasörüdür.

# KampüsPazar — Taslak (01 · 02 · 04 · 06 için girdi)

> Bu dosya PDD dokümanlarının **taslak** girdisidir. Claude Code'da `pdd-init taslak` ile ilgili dokümanlara (`01`, `02`, `04`, `06`, `modules/`) dağıtılmak üzere hazırlanmıştır. Kimlikler (FR, DM, ROLE…) PDD şemasına uygundur. Sayısal değerler **başlangıç değeridir**; admin tarafından `economy_settings` üzerinden değiştirilir.

---

## A. Proje genel bakış (→ 01)

**Tek cümle:** KampüsPazar, üniversite öğrencilerinin birbirine ders, ödev ve benzeri konularda yardım ederek **kredi** kazandığı, kazandığı krediyle başkalarından yardım aldığı bir yardımlaşma ve sosyalleşme platformudur.

**Örnek akış:** 4. sınıf bir matematik öğrencisi "Calculus 1-2 eğitimi, 30 kredi" ilanı açar. A kişisi rezervasyon yapar, eğitimi alır ve onaylar. 30 kredi (kesinti düşülerek) matematik öğrencisine geçer. Matematik öğrencisi bu krediyle başka birinden yardım alır.

**Teknoloji:** Flutter / Dart (istemci), Supabase (Postgres, Auth, Realtime, Edge Functions). Ayrı bir uygulama sunucusu yoktur; iş kuralları Postgres fonksiyonlarında, yetki RLS politikalarında zorlanır.

**Kapsam içi**
- Okul e-postasıyla kayıt / giriş, e-posta doğrulaması, şifre sıfırlama
- Teklif ve talep ilanları, rezervasyon, emanetli kredi aktarımı, değerlendirme
- Rezervasyon üzerinden açılan birebir canlı sohbet
- Günlük minigame'ler (Sudoku, Mini Sudoku, Queensguard) ile kredi kazanma, seri bonusu
- Bildirimler, favoriler, engelleme, şikâyet ve moderasyon
- Admin: ekonomi ayarları, rol yönetimi, kullanıcı askıya alma

**Kapsam dışı**
- Gerçek para, ödeme sistemi, kredi kartı; kredinin paraya çevrilmesi veya paradan krediye çevrilmesi
- Google veya başka bir sağlayıcıyla giriş (ileride eklenebilir)
- İlan fiyatı için alt / üst sınır (absürt fiyatlar şikâyet yoluyla yönetilir)
- Rezervasyon olmadan başlatılan sohbet, grup sohbeti, dosya / görsel gönderme
- Görüntülü / sesli görüşme (eğitimin kendisi platform dışında yapılır)

---

## B. Roller (→ 01 özet, 06 ayrıntı)

| Rol | Kimlik | Kim | Temel yetki |
|---|---|---|---|
| Admin | ROLE-ADMIN | Sistem yöneticisi | Her şey; ekonomi ayarları, rol atama, kredi düzeltme |
| Moderatör | ROLE-MODERATOR | Güvenilir öğrenci / personel | Şikâyetleri ve anlaşmazlıkları çözer, ilan kaldırır, kullanıcı askıya alır |
| Öğrenci | ROLE-STUDENT | E-postası doğrulanmış kullanıcı | İlan, rezervasyon, sohbet, oyun, değerlendirme, şikâyet |

E-postasını henüz doğrulamamış kullanıcı giriş yapamaz (ayrı bir rol değildir).

---

## C. Kimlik doğrulama (→ 06, MOD-AUTH)

- **FR-001 — Okul e-postasıyla kayıt.** Ad soyad, e-posta, şifre, üniversite, bölüm, sınıf ile kayıt. E-posta, seçilen üniversitenin `email_domain` değeriyle bitmelidir (ör. `@ogr.ornekuni.edu.tr`).
- **FR-002 — Uzantı kontrolü backend'de.** Uzantı kontrolü istemcide yapılır ve **ayrıca** Supabase Auth tarafında (auth hook / `auth.users` trigger) zorlanır; uymayan kayıt reddedilir.
- **FR-003 — E-posta doğrulaması zorunlu.** Doğrulanmamış hesap giriş yapamaz; giriş denemesinde "E-postanı doğrula" ekranı ve "Tekrar gönder" seçeneği gösterilir.
- **FR-004 — Giriş / çıkış ve oturum.** E-posta + şifre ile giriş, oturumun cihazda korunması, çıkış.
- **FR-005 — Şifremi unuttum.** E-postaya sıfırlama bağlantısı; bağlantı uygulamada yeni şifre ekranını açar.
- **FR-006 — Başlangıç bonusu.** E-posta doğrulandıktan sonraki ilk girişte `signup_bonus` kadar kredi bir kez yüklenir.

---

## D. Kredi ekonomisi (→ 02, MOD-ECONOMY)

### Kaynaklar ve başlangıç değerleri (`economy_settings`)

| Anahtar | Başlangıç değeri | Anlamı |
|---|---|---|
| `signup_bonus` | 50 | Doğrulama sonrası tek seferlik bonus |
| `game_reward` | 5 | Geçerli çözülen her günlük bulmaca |
| `daily_game_reward_limit` | 3 | Günde ödül alınabilecek en çok bulmaca |
| `streak_days` | 7 | Seri bonusu için gereken ardışık gün |
| `streak_bonus` | 10 | Seri tamamlandığında ek kredi |
| `platform_fee_percent` | 10 | Tamamlanan işlemden yakılan oran (aşağı yuvarlanır) |
| `auto_complete_hours` | 48 | Teslimden sonra alıcı onaylamazsa otomatik tamamlanma süresi |
| `min_solve_seconds` | 20 | Bu süreden kısa sürede gönderilen çözüm ödül almaz |

### Değişmez kurallar

- **FR-020 — Negatif bakiye yok.** `profiles.balance >= 0` veritabanı kısıtıdır.
- **FR-021 — Defter.** Her kredi hareketi `point_ledger`'a yazılır; satırlar silinmez, değiştirilmez.
- **FR-022 — Yalnız fonksiyonlar.** Bakiye, defter ve emanet yalnız `SECURITY DEFINER` Postgres fonksiyonlarıyla değişir; istemcinin bu tablolara yazma izni yoktur.
- **FR-023 — Ayarlar dinamik.** `economy_settings` yalnız admin tarafından admin ekranından değiştirilir; değişiklik sonraki işlemlerden itibaren geçerlidir, geçmiş işlemleri etkilemez.
- **FR-024 — Denetim eşitliği.** Σ bakiyeler + Σ emanette tutulan = Σ üretilen − Σ yakılan. Testlerde ve admin istatistik ekranında doğrulanır.
- **FR-025 — Admin düzeltmesi.** Admin gerekçe yazarak bir kullanıcıya kredi ekleyip çıkarabilir (`admin_adjust`); gerekçe defterde saklanır.

---

## E. İlanlar ve rezervasyon (→ 02, MOD-LISTINGS, MOD-BOOKINGS)

### İlan türleri

| Tür | Örnek | İlan sahibi | Başvuran | Krediyi ödeyen (alıcı) | Krediyi kazanan (satıcı) |
|---|---|---|---|---|---|
| `offer` (teklif) | "Calculus 1-2 eğitimi veriyorum, 30 kredi" | Yardım eden | Yardım almak isteyen | Başvuran | İlan sahibi |
| `request` (talep) | "Fizik ödevime yardım arıyorum, 20 kredi" | Yardım isteyen | Yardım etmek isteyen | İlan sahibi | Başvuran |

Kural: **Rezervasyonu her zaman başvuran açar, ilan sahibi kabul ya da reddeder.** Alıcı ve satıcı ilan türünden belirlenir.

- **FR-030 — İlan oluşturma.** Başlık, açıklama, kategori, kredi, kapasite, yapılış şekli (`delivery_mode`: `online` uzaktan · `in_person` yüz yüze · `both` ikisi de), konum metni (yüz yüze ise).
- **FR-031 — Kapasite.** Teklif ilanında kapasite aynı anda kabul edilmiş (`accepted` + `delivered`) rezervasyon sayısının üst sınırıdır. Talep ilanında kapasite 1'dir; bir başvuru kabul edilince ilan `closed` olur.
- **FR-032 — Fiyat sınırı yok.** Kredi 1 veya daha büyük bir tam sayıdır; üst sınır yoktur.
- **FR-033 — Kendi ilanına başvuru yok.** Engellenmiş kullanıcılar birbirinin ilanını göremez ve başvuramaz.

### Rezervasyon durumları

```
requested ──(sahip kabul)──► accepted ──(satıcı "tamamlandı")──► delivered ──(alıcı onay ya da 48 saat)──► completed
   │                            │                                    │
   ├─(sahip ret)──► rejected     └─(herhangi bir taraf iptal)──►      └─(alıcı itiraz)──► disputed ──(moderatör)──► completed | refunded
   └─(başvuran vazgeçti)──► cancelled                  cancelled
```

- **FR-040 — Emanete alma anı: alıcı taahhüt ettiğinde.**
  - Teklif ilanında alıcı başvurandır → kredi **başvuru anında** alıcının bakiyesinden düşer ve emanete alınır. Bakiye yetmiyorsa başvuru yapılamaz.
  - Talep ilanında alıcı ilan sahibidir → kredi **ilan sahibi bir başvuruyu kabul ettiği anda** emanete alınır. Böylece beş kişi başvurduğunda kredi beş kez tutulmaz.
- **FR-041 — İade.** `rejected`, `cancelled`, `refunded` durumlarında emanetteki kredinin tamamı alıcıya döner (kesinti yok).
- **FR-042 — Aktarım alıcı onayıyla.** Satıcı "tamamlandı" der (`delivered`); kredi **alıcı "yardımı aldım" diye onayladığında** satıcıya geçer. Kesinti: `floor(fiyat × platform_fee_percent / 100)` yakılır, kalanı satıcıya yazılır.
- **FR-043 — Otomatik tamamlama.** `delivered` durumunda `auto_complete_hours` içinde alıcı onaylamaz ya da itiraz etmezse rezervasyon otomatik `completed` olur (zamanlanmış görev).
- **FR-044 — İtiraz.** Alıcı `delivered` durumunda itiraz edebilir; moderatör iki tarafın mesajlarını görerek `completed` ya da `refunded` kararı verir, gerekçe yazar.
- **FR-045 — Fiyat dondurma.** Rezervasyon açıldığında ilan fiyatı `price_snapshot` olarak saklanır; ilanın fiyatı sonradan değişse de bu rezervasyon etkilenmez.
- **FR-046 — Değerlendirme.** `completed` rezervasyonda iki taraf birbirini 1–5 yıldız ve isteğe bağlı yorumla bir kez değerlendirir. Profilde ortalama puan ve değerlendirme sayısı görünür.

---

## F. Sohbet (→ 02, MOD-CHAT)

- **FR-050 — Kişi çifti başına tek sohbet.** İki kullanıcı arasında en fazla bir sohbet vardır. İlk rezervasyonla (`requested` olduğu anda) açılır; sonraki rezervasyonlar aynı sohbeti kullanır.
- **FR-051 — Rezervasyon bağlamı.** Rezervasyon olayları sohbete **sistem mesajı** olarak düşer ve ilgili rezervasyona bağlanır: "Ali, *Calculus 1-2 eğitimi* için rezervasyon istedi.", "Rezervasyon kabul edildi.", "Mehmet eğitimi tamamlandı olarak işaretledi.", "Kredi aktarıldı." Sohbet ekranında rezervasyon kartına dokunulunca rezervasyon detayı açılır.
- **FR-052 — Kim yazabilir.** Yalnız sohbetin iki katılımcısı okur ve yazar; aralarında en az bir rezervasyon vardır (sohbet zaten ancak öyle açılır). Taraflardan biri diğerini engellerse sohbet salt okunur olur.
- **FR-053 — Canlı.** Yeni mesajlar Supabase Realtime (Postgres Changes, RLS'ye tabi) ile anında görünür.
- **FR-054 — Okunmamış.** Her katılımcının son okuma zamanı tutulur; sohbet listesinde okunmamış sayısı gösterilir.
- **FR-055 — Mesaj.** Yalnız metin, 1–2000 karakter. Gönderen kendi mesajını silebilir ("Bu mesaj silindi" görünür).

---

## G. Minigame'ler (→ 02, MOD-GAMES)

**Kaynak:** Coronet günlük bulmacaları (`playcoronet.com/developers`). Anahtar gerektirmez, ticari olmayan kullanım için ücretsizdir. Her gün oyun başına bir JSON dosyası; yanıtta **çözüm de vardır**.

| Oyun | Uç nokta | Veri |
|---|---|---|
| Sudoku 9×9 | `/games/sudoku/dailies/<YYYY-MM-DD>.json` | `givens` (0 = boş), `solution`, `difficulty` |
| Mini Sudoku 6×6 | `/games/sudoku/mini/dailies/<YYYY-MM-DD>.json` | aynı |
| Queensguard | `/games/queensguard/dailies/<YYYY-MM-DD>.json` | `size`, `regions`, `solution` (`solution[satır]` = taç sütunu), `difficulty` |

- **FR-060 — Bulmaca sunucuda çekilir.** Her gün Türkiye saatiyle 00:05'te zamanlanmış bir Edge Function üç dosyayı çekip `daily_puzzles`'a yazar. **İstemci bu API'yi hiçbir zaman doğrudan çağırmaz**; çağırırsa çözüm telefona iner ve hile önlenemez. Dosya yoksa (404) o oyun o gün oynanamaz.
- **FR-061 — Çözüm gizli.** `solution` istemcinin okuyamadığı ayrı bir şemada / tabloda tutulur. Oyun başlatma fonksiyonu yalnız `givens` / `size` + `regions` döndürür.
- **FR-062 — Doğrulama sunucuda.** İstemci çözümünü gönderir; Postgres fonksiyonu doğrular:
  - Sudoku: gönderilen dizi `solution` ile aynıdır ve bütün `givens` korunmuştur.
  - Queensguard: her satırda, her sütunda ve her bölgede tam bir taç vardır; hiçbir iki taç (çapraz dahil) komşu değildir.
- **FR-063 — Ödül kuralları.** Bulmaca başına kullanıcı başına bir ödül; günlük `daily_game_reward_limit` sınırı; `min_solve_seconds`'tan kısa çözüm geçerli sayılır ama ödül almaz. Sınır dolduktan sonra oynanabilir, ödül yazılmaz.
- **FR-064 — Seri.** En az bir geçerli çözüm yapılan ardışık günler seriyi oluşturur. Seri `streak_days`'e ulaştığında `streak_bonus` yazılır ve sayaç sıfırlanır.
- **Not:** API ticari olmayan kullanım için ücretsiz. Proje ticarileşirse Coronet ile iletişime geçilmeli.

---

## H. Diğer modüller (→ 02)

- **FR-070 — Bildirimler.** Rezervasyon olayları, yeni mesaj, değerlendirme, itiraz sonucu, seri bonusu; okundu işaretleme; okunmamış sayısı.
- **FR-071 — Favoriler.** Öğrenci ilanları favorilere ekler / çıkarır; favori listesi ekranı.
- **FR-072 — Engelleme.** Engellenen kullanıcı: engelleyenin ilanlarını göremez, başvuramaz, mesaj gönderemez. Açık rezervasyonlar etkilenmez; sohbet salt okunur olur.
- **FR-073 — Şikâyet.** Kullanıcı, ilan, mesaj ve değerlendirme şikâyet edilebilir; moderatör çözer, kaldırır ya da reddeder.
- **FR-074 — Moderasyon.** Moderatör ilanı `removed` yapabilir, kullanıcıyı `suspended` yapabilir; askıdaki kullanıcı giriş yapamaz.
- **FR-075 — Arama ve filtre.** İlanlar metin, kategori, tür, yapılış şekli, üniversite ve fiyat aralığına göre aranır.

---

## I. Veri modeli (→ 04)

21 tablo. Bütün tablolarda `id uuid` (aksi belirtilmedikçe), `created_at timestamptz default now()`.

### Kimlik ve kullanıcı

**DM-UNIVERSITIES** — `universities`
| Alan | Tür | Kural |
|---|---|---|
| name | text | benzersiz |
| email_domain | text | benzersiz, ör. `ogr.ornekuni.edu.tr` (başında `@` yok) |
| city | text | |
| is_active | bool | varsayılan true; pasif üniversiteye kayıt yapılamaz |

**DM-DEPARTMENTS** — `departments`: university_id → universities, name, faculty; unique(university_id, name)

**DM-PROFILES** — `profiles` (id = `auth.users.id`)
| Alan | Tür | Kural |
|---|---|---|
| university_id, department_id | uuid | zorunlu |
| full_name | text | 2–60 karakter |
| class_year | int | 1–6 (6 = yüksek lisans / diğer) |
| bio | text | en çok 300 karakter |
| avatar_url | text | Supabase Storage |
| balance | int | ≥ 0; yalnız fonksiyonlar yazar |
| signup_bonus_given | bool | varsayılan false |
| rating_avg, rating_count | numeric, int | değerlendirmeden trigger ile |
| current_streak, last_play_date | int, date | oyunlardan |
| status | enum | `active` \| `suspended` |

**DM-ROLES** — `roles`: code (`admin` \| `moderator` \| `student`), name
**DM-USER-ROLES** — `user_roles`: user_id, role_id, granted_by, granted_at; PK(user_id, role_id). Kayıtta `student` otomatik atanır.

### Pazar yeri

**DM-CATEGORIES** — `categories`: parent_id → categories (null = ana kategori), name, icon, sort_order

**DM-LISTINGS** — `listings`
| Alan | Tür | Kural |
|---|---|---|
| owner_id | uuid → profiles | |
| type | enum | `offer` \| `request` |
| category_id | uuid → categories | |
| title | text | 5–80 karakter |
| description | text | 20–2000 karakter |
| price | int | ≥ 1 |
| capacity | int | `offer`: ≥ 1 · `request`: 1 |
| delivery_mode | enum | `online` \| `in_person` \| `both` |
| location_text | text | `in_person` / `both` ise zorunlu, en çok 100 karakter |
| status | enum | `draft` \| `active` \| `paused` \| `closed` \| `removed` |

**DM-BOOKINGS** — `bookings`
| Alan | Tür | Kural |
|---|---|---|
| listing_id | uuid → listings | |
| applicant_id | uuid → profiles | rezervasyonu açan |
| buyer_id, seller_id | uuid → profiles | ilan türünden türetilir; buyer ≠ seller |
| price_snapshot | int | |
| status | enum | `requested` \| `accepted` \| `rejected` \| `cancelled` \| `delivered` \| `completed` \| `disputed` \| `refunded` |
| note | text | başvuru notu, en çok 500 karakter |
| accepted_at, delivered_at, completed_at, cancelled_at | timestamptz | |
| cancelled_by | uuid | |

Aynı başvuranın aynı ilanda açık (`requested`/`accepted`/`delivered`/`disputed`) birden fazla rezervasyonu olamaz.

**DM-ESCROWS** — `escrows`: booking_id (benzersiz), amount, status (`held` \| `released` \| `refunded`), resolved_by, resolution_note, resolved_at

**DM-REVIEWS** — `reviews`: booking_id, reviewer_id, reviewee_id, rating (1–5), comment (en çok 500); unique(booking_id, reviewer_id)

### Ekonomi

**DM-POINT-LEDGER** — `point_ledger`
| Alan | Tür | Kural |
|---|---|---|
| user_id | uuid → profiles | |
| amount | int | ≠ 0; artı giriş, eksi çıkış |
| balance_after | int | ≥ 0 |
| type | enum | `signup_bonus` \| `game_reward` \| `streak_bonus` \| `escrow_hold` \| `escrow_release` \| `escrow_refund` \| `admin_adjust` |
| ref_type, ref_id | text, uuid | ilgili rezervasyon / oyun |
| note | text | `admin_adjust` için zorunlu |

Kesinti kullanıcı defterine yazılmaz; satıcıya `escrow_release` olarak net tutar yazılır, yakılan tutar `escrows` ve istatistiklerde izlenir.

**DM-ECONOMY-SETTINGS** — `economy_settings`: key (PK), value (int), description, updated_by, updated_at

### Oyunlar

**DM-GAMES** — `games`: code (`sudoku` \| `sudoku_mini` \| `queensguard`), name, source_path, is_active
**DM-DAILY-PUZZLES** — `daily_puzzles`: game_id, puzzle_date, external_id, difficulty, puzzle_data (jsonb: givens veya size + regions); unique(game_id, puzzle_date). Çözüm ayrı ve istemciye kapalı: `private.puzzle_solutions(puzzle_id, solution jsonb)`.
**DM-GAME-PLAYS** — `game_plays`: user_id, puzzle_id, started_at, submitted_at, submitted_solution (jsonb), is_valid, rewarded (bool), ledger_id; unique(user_id, puzzle_id)

### Sohbet

**DM-CONVERSATIONS** — `conversations`
| Alan | Tür | Kural |
|---|---|---|
| user_a_id, user_b_id | uuid → profiles | `user_a_id < user_b_id`; unique(user_a_id, user_b_id) |
| user_a_last_read_at, user_b_last_read_at | timestamptz | |
| last_message_at | timestamptz | liste sıralaması |

**DM-MESSAGES** — `messages`
| Alan | Tür | Kural |
|---|---|---|
| conversation_id | uuid | |
| sender_id | uuid | `system` mesajında null |
| kind | enum | `text` \| `system` |
| body | text | `text`: 1–2000 karakter |
| booking_id | uuid | sistem mesajlarında ilgili rezervasyon |
| deleted_at | timestamptz | |

### Bildirim, moderasyon, kişisel listeler

**DM-NOTIFICATIONS** — `notifications`: user_id, type, payload (jsonb), read_at
**DM-REPORTS** — `reports`: reporter_id, target_type (`user` \| `listing` \| `message` \| `review`), target_id, reason (enum), details (en çok 500), status (`open` \| `resolved` \| `dismissed`), handled_by, handled_at, resolution_note
**DM-BLOCKS** — `blocks`: blocker_id, blocked_id; PK(blocker_id, blocked_id); kendi kendini engelleme yok
**DM-FAVORITES** — `favorites`: user_id, listing_id; PK(user_id, listing_id)

### İlişki diyagramı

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
    bookings ||--|| escrows : ""
    bookings ||--o{ reviews : ""
    profiles ||--o{ point_ledger : ""
    games ||--o{ daily_puzzles : ""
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

### Postgres fonksiyonları (istemcinin çağırdığı RPC'ler)

`apply_booking(listing_id, note)` · `accept_booking(id)` · `reject_booking(id)` · `cancel_booking(id)` · `mark_delivered(id)` · `confirm_received(id)` · `open_dispute(id, reason)` · `resolve_dispute(id, outcome, note)` *(moderatör)* · `start_game(puzzle_id)` · `submit_game(play_id, solution)` · `claim_signup_bonus()` · `admin_adjust_balance(user_id, amount, note)` *(admin)* · `update_economy_setting(key, value)` *(admin)*

Zamanlanmış görevler: günlük bulmaca çekme (Edge Function), otomatik tamamlama (her saat).

---

## J. Yetki özeti (→ 06)

| Kaynak / işlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| İlan oluştur / düzenle | ✓ | ✓ (kendi) | ✓ (kendi) |
| İlan kaldır (`removed`) | ✓ | ✓ | ✗ |
| Rezervasyon işlemleri | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu |
| İtiraz çözme | ✓ | ✓ | ✗ |
| Mesaj okuma | yalnız itirazlı rezervasyonun sohbeti | yalnız itirazlı rezervasyonun sohbeti | yalnız katılımcı olduğu |
| Bakiye / defter okuma | tümü | ✗ | kendi |
| Bakiye / defter / emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon |
| Ekonomi ayarları | ✓ | ✗ | ✗ |
| Rol atama | ✓ | ✗ | ✗ |
| Kullanıcı askıya alma | ✓ | ✓ | ✗ |
| Şikâyet oluşturma | ✓ | ✓ | ✓ |
| Şikâyet çözme | ✓ | ✓ | ✗ |
| Bulmaca çözümü okuma | ✗ (yalnız sunucu) | ✗ | ✗ |

**Backend zorlaması:** Her satır RLS politikasıyla, her durum geçişi fonksiyon içindeki kontrolle zorlanır. İstemcide buton gizlemek yalnız kullanıcı deneyimi içindir.

---

## K. Açık noktalar (taslak sırasında netleşecek)

- Kategori listesinin ilk hâli (ör. Dersler › Matematik / Fizik / Programlama…, Ödev, Proje, Dil, Sınav hazırlık, Diğer)
- Şikâyet nedenleri listesi
- Moderatörün itirazda sohbet mesajlarını görmesi kullanıcıya nasıl bildirilecek (kullanım koşullarına bir satır)
- Ekran listesi (15+ ekran) → `05`
