---
id: P-12
baslik: Günlük oyunlar ve Sudoku
durum: aktif
rev: 10
kod_rev: 10
son_karar: D-111
kaynaklar:
  - docs/02-functional-requirements.md@31
  - docs/03-technical-architecture.md@23
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@69
  - docs/06-authentication-authorization.md@8
  - docs/modules/games.md@5
kapsar: [MOD-GAMES, FR-060, FR-061, FR-062, FR-063, FR-064, SCR-015, SCR-016, SEC-013, SEC-024, ARCH-003, NFR-003, ARCH-013]
onkosul: [P-06]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/models/daily_puzzle.dart
  - frontend/lib/models/game_result.dart
  - frontend/lib/models/profile.dart
  - frontend/lib/models/sudoku_board.dart
  - frontend/lib/screens/games/games_screen.dart
  - frontend/lib/screens/games/sudoku_board_view.dart
  - frontend/lib/screens/games/sudoku_screen.dart
  - frontend/lib/screens/games/win_sheet.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/game_service.dart
  - frontend/lib/services/puzzle_store.dart
  - frontend/lib/widgets/format.dart
  - frontend/test/models/sudoku_board_test.dart
  - frontend/test/screens/games/games_screen_test.dart
  - frontend/test/screens/games/sudoku_screen_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_game_service.dart
  - frontend/test/support/pump_app.dart
  - supabase/config.toml
  - supabase/functions/fetch-daily-puzzles/index.ts
  - supabase/migrations/20261230000200_games.sql
  - supabase/tests/090_games.sql
---

# P-12 — Günlük oyunlar ve Sudoku

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Günün bulmacalarını çeken Edge Function'ı ve zamanlamasını, çözümü doğrulayan `submit_game` fonksiyonunu, Oyunlar ekranını ve Sudoku ekranını (9×9 ve 6×6) yaz. `submit_game` üç oyunu da doğrular; Queensguard'ın ekranı P-19'dadır.

## 2. Bağlam

**[MOD-GAMES]** Amaç, öğrencinin her gün uygulamaya girip kısa bir bulmaca çözmesidir: gir, oyna, çık. Kaybetme, süre baskısı ve deneme sınırı yoktur. Günlük ödül küçüktür; asıl ödül seri bonusudur. Bulmacalar Coronet'in (`https://playcoronet.com`) herkese açık günlük dosyalarından gelir. Oyunlar ekranına Defter'deki bulmaca satırından (P-13) girilir.

## 3. Veri modeli

Tablolar P-03'tedir: `games`, `daily_puzzles`, `private.puzzle_solutions`, `game_plays`, `profiles.current_streak`, `profiles.last_play_date`.

**Kaynak dosyalar** (adres = `https://playcoronet.com` + `games.source_path`, `{tarih}` yerine `2026-12-20` biçiminde tarih). Anahtar istemez; bilinmeyen alanlar yok sayılır.

| Oyun | Örnek |
|---|---|
| `sudoku` | `{"id":"sudoku-daily-2026-12-20","difficulty":"medium","givens":[81 sayı; 0 = boş],"solution":[81 sayı], …}` |
| `sudoku_mini` | `{"id":"sudoku-mini-daily-2026-12-20","givens":[36 sayı],"solution":[36 sayı],"difficulty":"easy", …}` |
| `queensguard` | `{"id":"daily-2026-12-20","size":10,"regions":[100 sayı],"solution":[3,0,6,4,7,5,2,8,1,9],"difficulty":"easy", …}` |

- Tahta dizileri düz ve satır satırdır: sıra = satır × boyut + sütun. Queensguard'da `solution[satır]` = taç sütunudur.
- `puzzle_data`: Sudoku'larda `{"givens": […]}`, Queensguard'da `{"size": n, "regions": […]}`. `solution` yalnız `private.puzzle_solutions`'a yazılır.
- Kaydetmeden önce denetlenir: dizi uzunlukları (81, 36 ya da `size`²), `size` 5–12, `givens` rakamları 0–9 (mini 0–6), Sudoku'larda çözümün rakamları 1–9 (mini 1–6) ve `givens` ile uyumlu, Queensguard'da taç sütunları 0 ile `size` − 1 arası, `difficulty` Sudoku ve Mini Sudoku için `easy`, `medium` ya da `hard`, Queensguard için bu üç değerden biri ya da `expert`. Uymayan dosya, alınamamış sayılır.

**Telefonda saklanan yarım tahta** (`shared_preferences`): anahtar `puzzle_{kullanıcı kimliği}_{bulmaca kimliği}`, değer JSON: `{"cells": […], "notes": [[…], …], "rejected": true}`. `rejected` yalnız sunucunun yanlış bulduğu, bir hücresi henüz değişmemiş tahtada bulunur.

## 4. İş kuralları

### [FR-060] Bulmaca sunucuda çekilir ve gece yarısı yenilenir

Sunucu etkin oyunların bulmacalarını alır ve Türkiye saatiyle 00:00'da yeniler.

- Coronet her tarih için ayrı bir bulmaca yayımlar ve oyuncuya kendi takvim gününün bulmacasını gösterir. Uygulama da aynı düzeni izler: gün, Türkiye saatine göre takvim günüdür.
- Zamanlanmış bir Edge Function her gün 23:00'te ertesi günün etkin oyun dosyalarını çekip `daily_puzzles`'a yazar. (Dosyalar bir önceki gün 13:00'ten beri yayındadır.) 00:05'ten başlayarak her saatin 5. dakikasında, bugünün yalnız eksik bulmacaları yeniden istenir; eksik yoksa istek gönderilmez.
- Ertesi günün bulmacası 00:00'dan önce istemciye görünmez.
- Yalnız bugünün bulmacası oynanır. 00:00'dan sonra önceki günün bulmacası için gönderilen çözüm kabul edilmez; kullanıcı yeni bulmacaya yönlendirilir.
- İstemci Coronet API'sini hiçbir zaman doğrudan çağırmaz.
- Dosya yoksa (404) o oyun, dosya alınana kadar oynanamaz.
- Beklenen biçimde olmayan dosya alınamamış sayılır. Sudoku ve Mini Sudoku'da çözümünde boş hücre bulunan ya da çözümü `givens` ile uyuşmayan dosya da böyledir.
- Yalnız etkin (`games.is_active = true`) oyunların dosyaları çekilir ve bu oyunlar Oyunlar ile Defter hesaplarında kullanılır. İlk verilerde Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. Queensguard ekranı teslim edilince onun migration dosyası oyunu etkinleştirir.

### [FR-061] Çözüm gizli

Bulmacanın çözümü istemciye gönderilmez.

- Çözüm, istemcinin okuyamadığı ayrı bir şemada tutulur.
- İstemciye yalnız `givens` ya da `size` + `regions` ile zorluk bilgisi gider.
- Kaynak dosyalar herkese açıktır. Çözümün uygulama dışından görülebilmesi kabul edilen bir risktir; buna karşı ek önlem alınmaz.

### [FR-062] Oynama ve doğrulama

Kullanıcı bulmacayı doğru çözene kadar oynar; kaybetme yoktur. Doğru çözüm sunucuda doğrulanır.

- Süre, deneme sayısı ve hata sayısı sonucu etkilemez ve saklanmaz.
- Yanlış çözüm hiçbir kayıt oluşturmaz; kullanıcı kaldığı yerden devam eder.
- Yarım kalan bulmaca telefonda saklanır; kullanıcı gün bitene kadar kaldığı yerden devam eder. Gün değişince silinir. Başka telefona taşınmaz.
- Tahta kurallara uygun biçimde dolunca çözüm kendiliğinden gönderilir; ayrı bir gönderme düğmesi yoktur.
- Açılmış bulmaca bağlantısız da çözülebilir. Çözüm herhangi bir hatayla gönderilemezse tahta korunur ve kullanıcı yeniden gönderir. Gönderilememiş dolu tahta, yeniden açılınca kendiliğinden gönderilmez.
- Sunucunun yanlış bulduğu dolu Sudoku tahtası, kullanıcı bir hücreyi değiştirmeden yeniden gönderilmez; ekrandan çıkıp dönünce de böyledir.
- Kazanılan bulmaca yeniden açılmaz.
- Doğru çözüm gönderilince kullanıcı o bulmacayı kazanmış olur ve `game_plays`'e tek bir satır yazılır.
- İlk başarılı gönderimde kullanıcıya dönen sonuç `game_plays.result_snapshot` alanına aynı transaction içinde yazılır. Aynı Türkiye gününde aynı kullanıcı ve bulmaca için yeniden gönderim bu JSON nesnesini döner. Ayarlar veya seri daha sonra değişse de ilk yanıtın değerleri korunur. Önceki günün gönderimi, kazanılmış olsa da `puzzle_expired` ile reddedilir.
- Sudoku ve Mini Sudoku: gönderilen dizi `solution` ile aynıdır ve bütün `givens` korunmuştur.
- Queensguard: her satırda, her sütunda ve her bölgede tam bir taç vardır; hiçbir iki taç çapraz dahil komşu değildir.

### [FR-063] Günlük ödül

Kazanılan her bulmaca küçük bir ödül, `game_reward` (2) kredi getirir.

- Bir kullanıcı bir bulmacadan bir kez ödül alır.
- Günde en çok `daily_game_reward_limit` (3) bulmaca ödül getirir. Sınır dolduktan sonra oynanabilir, ödül yazılmaz.
- Çözüm süresi ödülü etkilemez.

### [FR-064] Seri

En az bir bulmaca kazanılan ardışık günler seriyi oluşturur. Seri bonusu oyunların asıl ödülüdür; kullanıcıyı her gün gelip oynamaya özendirir.

- Günün ilk kazanılan bulmacası seriyi bir artırır; süre ve günlük ödül sınırı seriyi etkilemez.
- Seri `streak_days` (7) güne ulaştığında `streak_bonus` (50) kredi yazılır ve sayaç sıfırlanır.
- Bir gün hiç bulmaca kazanılmazsa seri bozulur; sonraki kazanılan bulmaca yeni serinin ilk günüdür.

**Bulmacayı çekme**

| Parça | Davranış |
|---|---|
| `private.request_puzzles(p_date date)` | `net.http_post` ile Edge Function'ı çağırır; gövde `{"date": "2026-12-21"}`, başlık `x-cron-secret`. Proje adresi ve gizli değer Supabase Vault'tan okunur (`project_url`, `cron_secret`); değerler girilmemişse ya da etkin oyunların hepsinin o tarihte bulmacası varsa istek göndermeden biter. İstek 30 saniye beklenir |
| `pg_cron` 23.00 (Türkiye) | `0 20 * * *` (UTC): yarının tarihiyle |
| `pg_cron`, her saatin 5. dakikası | `5 * * * *`: bugünün (Türkiye) tarihiyle; yalnız eksik kalanlar çekilir |
| Edge Function `fetch-daily-puzzles` | `x-cron-secret` başlığı `CRON_SECRET` ortam değeriyle aynı değilse 401. Etkin oyunlardan o tarihte kaydı olmayanların dosyasını çeker (oyun başına tek istek, 10 saniye sınır); geçerliyse `store_daily_puzzle` çağırır. Bir oyunun hatası ötekini durdurmaz. Yanıt: `{"stored": […], "failed": […]}` |
| `public.store_daily_puzzle(p_code, p_date, p_external_id, p_difficulty, p_puzzle_data, p_solution)` | Yalnız `service_role` çağırır. Bulmacayı ve çözümünü aynı işlemde ekler; kayıt varsa hiçbir şey değiştirmez |

Edge Function TypeScript'tir, paket kullanmaz (`fetch` yeter) ve veritabanına REST ile yazar. Supabase'in fonksiyon ortamına kendiliğinden koyduğu gizli anahtar kullanılır; `sb_secret_` ile başlıyorsa yalnız `apikey`, değilse ayrıca `Authorization: Bearer` başlığıyla gönderilir. `config.toml`: `[functions.fetch-daily-puzzles] verify_jwt = false`.

**`public.submit_game(p_puzzle_id uuid, p_solution jsonb)` → jsonb**

1. Bulmaca yoksa `forbidden`, `puzzle_date` değeri `(private.clock_now() AT TIME ZONE 'Europe/Istanbul')::date` ile aynı değilse `puzzle_expired`. Beklenen çözüm biçimi her satır için tam sayı dizisidir.
2. Çağıranın `profiles` satırı kilitlenir. Bulmaca bugün kazanılmışsa saklanan `result_snapshot` aynen döner. Yeni çözümde oyun pasifse `forbidden`; gönderilen dizi doğru uzunlukta ve tam sayı değilse `invalid_input`.
3. Çözüm denetlenir. Sudoku'lar: dizi `solution` ile aynı ve bütün `givens` korunmuş. Queensguard: gönderilen dizi satır başına taç sütunudur; her satır, sütun ve bölgede tam bir taç, çapraz dahil komşu taç yok. Yanlışsa `{"correct": false}` döner ve kayıt oluşmaz.
4. Doğruysa yeni `game_plays.id` üret. Günlük ödüllü satır sayısı sınırdan az ve `game_reward` 0'dan büyükse ödülü bu kimlikle ilişkilendir ve dönen `ledger_id` değerini al. `rewarded` ancak günlük ödül defter satırı oluştuysa doğrudur, aksi halde `ledger_id` boştur. `limit_reached`, bu işlemden önceki ödüllü kayıt sayısı sınır kadar veya daha fazlaysa doğrudur.
5. Seri: `last_play_date` bugünse değişmez; dünse `current_streak + 1`; değilse 1. `last_play_date` bugün olur. Seri `streak_days`'e ulaştıysa `streak_bonus` yazılır (0 ise defter satırı yazılmaz), `current_streak` 0 olur ve `streak_bonus` bildirimi eklenir: `{"days": 7, "amount": 50}` (bonus 0 ise bildirim yok).
6. İlk başarı nesnesini oluştur: `{"correct": true, "rewarded": bool, "reward_amount": int, "limit_reached": bool, "streak": int, "streak_completed": bool, "streak_bonus": int, "streak_days": int}`. Ödül veya seri bonusu yazılmadıysa ilgili tutar 0, `streak` işlem sonrası sayaç, `streak_days` kazanma anındaki ayardır. Hesaplanan kayıt ve bu nesneyi `game_plays.result_snapshot` alanına aynı transaction içinde yaz ve nesneyi döndür. Çözüm dizisi sonuç nesnesine konmaz.

**Serinin gösterilmesi:** `last_play_date` dünden eskiyse `current_streak` ekranda 0 sayılır (seri bozulmuştur; sayaç bir sonraki kazanmada düzelir).

**İstemci**

- Gün `turkeyToday()` ile hesaplanır; yalnız bugünün bulmacaları istenir.
- Yarım tahta her değişiklikten sonra saklanır. Oyunlar ekranı açılınca bugünün bulmacalarına ait olmayan bütün `puzzle_` anahtarları silinir. Kazanılan bulmacanın anahtarı da silinir.
- Gönderim herhangi bir hatayla başarısız olursa tahta korunur ve [Tekrar gönder] aynı çözümü gönderir.
- Sunucu tahtayı yanlış bulursa `rejected` ile saklanır; bir hücrenin rakamı değişince bu bilgi silinir. Yeniden açılan dolu ve tekrarsız tahta `rejected` ise gönderilmez ve düğme görünmez, değilse [Tekrar gönder] görünür; kendiliğinden gönderilmez.

## 5. Ekranlar

### Oyunlar (SCR-015)

- **Ölçü ve hizalama:** Seri başlığı, açıklaması ve kareler blok halinde. Kareler 40 × 40 ve bitişiktir; ortak kenarları üst üste biner. Oyun satırları tam içerik genişliğinde, üstlerinde ve listenin sonunda 1 dp `color.divider` çizgi. Satırın solunda 44 × 44, `color.nav-border` zeminli ve `radius.sm` köşeli kutuda `color.primary` simge; ortada oyun adı (`text.item` `color.primary`) ve 2 dp altında durum (`text.secondary` `color.text-secondary`); sağında ok. Gün yenilenme metni (`text.secondary` `color.text-secondary`) liste bitiminin 16 dp altında ortalıdır.

- **Yerleşim:** Üst çubuk "Günün bulmacaları" · seri başlığı (`text.title` `color.primary`) ve açıklaması · seri kareleri · Sudoku, Mini Sudoku, Queensguard satırları · "Yeni bulmacalar her gece 00.00'da gelir."

| Seri | Başlık | Açıklama | Dolu kareler |
|---|---|---|---|
| sürüyor | "Serin 5 gün" | "2 gün daha oyna, 50 kredi kazan." | serideki gün sayısı kadar |
| bugün tamamlandı (`last_play_date` bugün, `current_streak` 0) | "Serini tamamladın" | "Yarın yeni bir seriye başlayabilirsin." | hepsi |
| yok | "Serin yok" | "7 gün üst üste oyna, 50 kredi kazan." | hiçbiri |

- **Ayarların etkisi:** `streak_bonus` 0 ise açıklamalar "2 gün daha oyna, serini tamamla." ve "7 gün üst üste oyna, serini tamamla." olur. Seri uzunluğu kullanıcının serisine eşit ya da ondan küçükse kalan gün 1 yazar ve son kare boş kalır.
- **Seri kareleri:** `streak_days` kadar kare, `color.primary` 1 dp çerçeve. Dolu kareler `color.primary` zemin ve `color.on-primary` onay simgesi, ötekiler `color.surface` zemin ve gün sayısı (`text.secondary` `color.text-secondary`). Sığmayan kareler alt satıra geçer.
- **Oyun satırı:** simge, ad, "Orta · 2 kredi" ya da "Orta · Yarım kaldı" ya da "Orta · Çözüldü". Bulmacadan ödül alınmayacaksa (`game_reward` 0 ya da bugünün ödül sınırı dolmuş) kredi yerine yalnız "Orta" yazar. Zorluk adları: "Kolay" (`easy`), "Orta" (`medium`), "Zor" (`hard`), "Uzman" (`expert`). Çözülen bulmacada okun yerinde `check_circle` (`color.primary`) bulunur.
- **Davranış:** Çözülen bulmaca yeniden açılmaz. Günün dosyası olmayan oyunun satırı pasiftir: "Bugün bu bulmaca yok."; simgesi ve adı `color.text-secondary` rengindedir, sağı boştur. Etkin olmayan oyunun (`is_active = false`) satırı görünmez. Etkin oyun yoksa satırların yerinde boş durum görünür: `extension_outlined` ve "Şu an oynanacak bulmaca yok."
- **Gün değişimi:** Satıra dokunulduğunda Türkiye'de gün değişmişse bulmaca açılmaz, ekran yeni günün bulmacalarıyla yenilenir.

- **Sınıf:** `GamesScreen`. Oyunların sırası: Sudoku, Mini Sudoku, Queensguard. Simgeler: Sudoku `grid_on`, Mini Sudoku `grid_view`, satırın oku `chevron_right`, dolu kare `check`. Queensguard ilk veride pasiftir ve P-19 ekranının migration dosyasıyla etkinleşir.
- Tutar `game_reward`, gün `streak_days`, bonus `streak_bonus` ayarından gelir. "Yarım kaldı": saklanan tahtada kullanıcının en az bir rakamı ya da notu vardır. Bugünün ödül sınırı: kullanıcının bugün `rewarded` olan `game_plays` satırlarının sayısı `daily_game_reward_limit`'e ulaşmışsa dolmuştur.
- Seri kareleri 1'den başlar; dolu kareler ilk karelerdir. Ekran okuyucu kareleri okumaz; başlık ve açıklama aynı bilgiyi verir.
- Yüklenirken, hata olunca ve yenilerken ortak ekran durumları uygulanır; içerik aşağı çekilince ve ekrana geri dönülünce yenilenir.

### Sudoku ve Mini Sudoku (SCR-016)

**Sabit Sudoku girdileri.** Diziler satır sırasıyla, 0 boş. Sol üstten itibaren ilk boş seçili. 9 × 9 başlangıç `530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / 060000280 / 000419005 / 000080079`; çözüm `534678912 / 672195348 / 198342567 / 859761423 / 426853791 / 713924856 / 961537284 / 287419635 / 345286179`. 6 × 6 başlangıç `100406 / 050120 / 204060 / 060200 / 305010 / 012045`; çözüm `123456 / 456123 / 234561 / 561234 / 345612 / 612345`. Çözümler yalnız yerel veritabanı testi ve sahte servis girdisindedir.

- **Ölçü ve hizalama:** Tahta ortalı ve kare. 360 dp’de 9 × 9 tahta hücreleri 35 dp; daha dar kullanılabilir alanda, dış çizgileri de alana sığdıracak biçimde hücreler eşit küçülür. 6 × 6 aynı dış tahta genişliğini paylaşır. Dış çizgi ve kutular arası çizgi 2 dp, diğer hücre çizgileri 1 dp. Rakam ortalı 20 dp. Notlar hücrede artan sıra ile eşit sütunlara yerleşir, en çok 10 dp. Tahta, mod seçici ve tuş takımı dikey 16 dp aralıklıdır. Tuşlar en çok beş sütunda, 8 dp aralıkla, sağa ve aşağı artan sırada; 48 dp yüksek, `color.surface` zemin, 1 dp `color.divider` çerçeve, `radius.sm` köşe, rakam 20 dp 700 `color.primary`. Kazanma penceresi CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk oyunun adı, sağda "Orta · 2 kredi" (`text.secondary` `color.text-secondary`; ödül alınmayacaksa Oyunlar'daki gibi yalnız "Orta") · tahta · CMP-SEGMENT: Rakam / Not · 1–9 ve silme tuşları (5 sütun) · "Her satırda, sütunda ve kutuda 1–9 birer kez bulunur."
- **Tahta:** kutu çizgileri `color.primary` kalın, hücre çizgileri `color.divider`. Verilen rakamlar `color.text` 700 ve değişmez; kullanıcının rakamları `color.primary`. Seçili hücre `color.divider`, aynı satır, sütun ve kutu `color.grid` zemin.
- **Davranış:** Aynı satır, sütun ya da kutuda tekrar eden rakam kırmızı ve altı çizilidir. Not seçiliyken hücreye küçük aday rakamlar yazılır. Hücredeki rakamın tuşuna yeniden basınca rakam silinir. Süre, ipucu ve geri alma yoktur.
- **Gönderme:** Tahta dolunca ve tekrar eden rakam yoksa çözüm kendiliğinden gönderilir. Sunucu kabul etmezse mesaj: "Henüz doğru değil. Rakamlarını kontrol et." Bu tahta, bir hücresi değişmeden yeniden gönderilmez; ekrandan çıkıp dönünce de böyledir. Çözüm bağlantı ya da başka bir hata yüzünden gönderilemezse UX-007'deki mesaj çıkar, tahta korunur ve altında ikincil [Tekrar gönder] görünür. Gönderilememiş dolu tahta yeniden açılınca kendiliğinden gönderilmez, [Tekrar gönder] ile gelir.
- **Gönderme sürerken:** Tahta kilitlidir, üst çubuğun altında ince ilerleme çizgisi görünür ve geri tuşu yanıt gelene kadar (en çok 10 saniye) çalışmaz.
- **Ekran okuyucu ve yazı boyutu:** Hücre konumu ve içeriğiyle okunur: "3. satır, 5. sütun, 7"; boşsa "boş", notluysa "notlar 1, 7"; tekrar eden rakama ", hatalı" eklenir. Silme tuşunun adı "Sil"dir. Tahtadaki rakamlar ve notlar telefonun yazı boyutuyla büyümez, öteki metinler büyür.
- **Mini Sudoku:** 6 × 6 tahta, 1–6 tuşları, 3 sütun × 2 satır kutular; metinde "1–6".

- **Sınıf:** `SudokuScreen(puzzle)`; boyut `givens` uzunluğundan anlaşılır (81 → 9, kutu 3×3; 36 → 6, kutu 3 sütun × 2 satır).
- Tahta ekranın genişliğine sığan karedir. Rakam boyutu hücreyle orantılıdır. Verilen hücre seçilebilir ama değiştirilemez; aynı rakamların ayrıca vurgulanması yoktur.
- Rakam tuşu: Rakam kipinde hücreye yazar ve o hücrenin notlarını siler; hücrede aynı rakam varsa siler. Not kipinde aday rakamı ekler ya da kaldırır; hücrede rakam varken not yazılmaz. Silme tuşu hücrenin rakamını ve notlarını siler. Tuşlar en az 48 × 48 birimdir.
- Silme tuşunun simgesi `backspace_outlined`'dır. Üst çubuktaki geri simgesi, gönderme sürerken geri tuşu gibi çalışmaz. "Henüz doğru değil…" mesajından sonra tahta yeniden açılır.

### Kazanma penceresi (SCR-016 ve SCR-017)

- **Yerleşim:** "Çözdün!" (`text.item` `color.primary`) · solda "+2" dairesi, 14 dp sağında alt alta "2 kredi hesabına geçti." ve "Serin 5 gün. 2 gün daha oyna, 50 kredi kazan." · tam genişlikte birincil [Diğer bulmacalar] (SCR-015).
- **Durumlar:** seri tamamlandıysa "7 günlük seri tamam! 50 kredi daha kazandın."; günlük ödül sınırı dolduysa "Bugünün ödül sınırı doldu, ama serin sürüyor." Serinin tamamlandığı gün sınır metni "Bugünün ödül sınırı doldu." olur ve o gün kazanılan sonraki bulmacalarda seri cümlesi yazmaz. Ödül yazılmadıysa kredi dairesi ve "hesabına geçti" cümlesi yoktur. `streak_bonus` 0 ise seri cümleleri "Serin 5 gün. 2 gün daha oyna, serini tamamla." ve "7 günlük seri tamam!" olur; kalan gün en az 1'dir.
- **Gece yarısı geçtiyse** kazanma yerine: "Yeni gün başladı. Bu bulmacanın süresi doldu." ve [Yeni bulmacalar].

- CMP-SHEET olarak açılır; geri tuşuyla kapatılırsa SCR-015'e dönülür. "+2" dairesi CMP-CREDIT'tir.
- Ödül yazılmadıysa daire ve "hesabına geçti" cümlesi yoktur; `limit_reached` ise sınır cümlesi yazar: `streak_completed` true ya da `streak` 0 ise "Bugünün ödül sınırı doldu.", değilse "Bugünün ödül sınırı doldu, ama serin sürüyor." Seri tamamlandıysa seri cümlesinin yerine "7 günlük seri tamam! 50 kredi daha kazandın." yazar; yanıttaki `streak_bonus` 0 ise yalnız "7 günlük seri tamam!". Süren serinin kalan günü yanıttaki `streak_days` ve `streak` ile, bonus tutarı ekonomi ayarıyla yazılır. `streak_completed` false ve `streak` 0 ise seri o gün daha önce tamamlanmıştır; seri cümlesi yazmaz.
- `puzzle_expired` gelirse ya da oyun açıkken gün değişip gönderim reddedilirse aynı pencerede gece yarısı metni ve [Yeni bulmacalar] görünür; düğme SCR-015'i yeniden yükler, eski tahta silinir.
- Kazanınca `AppState` bakiyeyi ve profili yeniler.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-015 | Seri 5 gün ve üç etkin oyun; Sudoku yarım, Mini Sudoku tamam, Queensguard açık; ayrı eksik dosya ve boş etkin oyun kümesi |
| SCR-016 | Sabit 9 × 9 ve 6 × 6 tahta, sol üst ilk boş hücre seçili; not, doğrulama hatası ve kazanma penceresi |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-013] Bulmaca çözümü okuma | ✗ | ✗ | ✗ |
| [SEC-024] Oyun oynama | yalnız kendi adına | yalnız kendi adına | yalnız kendi adına |

- **Backend (zorunlu):** çözüm `private` şemasındadır; ödül ve seriyi yalnız `submit_game` yazar; `store_daily_puzzle` istemciye kapalıdır; yarının bulmacasını P-04'teki `daily_puzzles` politikası gizler.
- **[ARCH-003]** İstemci Coronet'e hiçbir zaman bağlanmaz.

## 7. Backend iletişimi

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

Dosya doğrulaması `expert` zorluğuna yalnız Queensguard’da izin verir. `daily_puzzles` tablosunda türler arası kısıt, yalnız o satırdaki verileri okuyan `CHECK` ile sınırlıdır.

`GameService` (`lib/services/game_service.dart`):

| İşlem | Çağrı / sorgu |
|---|---|
| `fetchToday()` | `games` (etkin) + bugünün `daily_puzzles` satırları + bugünün bulmacaları için kendi `game_plays` satırları |
| `submit(puzzleId, solution)` | `rpc submit_game` |

Ödül, seri ve sınır ayarları P-06'daki `EconomyService.fetchSettings()` ile, seri P-05'teki profil alanlarıyla okunur.

`PuzzleStore` (`lib/services/puzzle_store.dart`): `load`, `save`, `remove`, `removeOthers(todayIds)`; `shared_preferences` kullanır.

## 8. Kısıtlar

Gün ve teslim sınırları üretimde `private.clock_now()` ile hesaplanır. PgTAP sabit saatleri ve yerel transaction kuralı P-00’daki ortak kabul saatine uyar.

- **Kullanılacak paketler:** `supabase_flutter`; `shared_preferences` (yarım tahta).
- Migration dosyası: `20261230000200_games.sql`. Postgres eklentileri: `pg_cron`, `pg_net`; Vault Supabase'de hazır gelir.
- Sudoku kuralları (tekrar denetimi, dolu tahta, not silme) ekrandan ayrı `lib/models/sudoku_board.dart` dosyasındadır.
- `CRON_SECRET` ve Vault değerleri depoya yazılmaz.

## 9. Kapsam dışı

- Süre, ipucu, geri alma, sıralama tablosu, geçmiş günlerin bulmacaları.
- Queensguard ekranı ve tacı (P-19), Defter'deki bulmaca satırı (P-13).

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/games/games_screen_test.dart`, `frontend/test/screens/games/sudoku_screen_test.dart`.

- `supabase/functions/fetch-daily-puzzles/index.ts`, `supabase/migrations/20261230000200_games.sql`, `supabase/tests/090_games.sql`, güncellenmiş `supabase/config.toml`
- `lib/models/daily_puzzle.dart`, `game_result.dart`, `sudoku_board.dart`; `lib/services/game_service.dart`, `puzzle_store.dart`; `lib/screens/games/` (`games_screen.dart`, `sudoku_screen.dart`, `sudoku_board_view.dart`, `win_sheet.dart`); güncellenmiş `app_services.dart`, `main.dart`, `models/profile.dart` (serinin bugünkü durumu), `widgets/format.dart` (seri cümlesi)
- Testler: `test/models/sudoku_board_test.dart`, `test/screens/games/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince**

1. Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.
2. Bir gizli değer belirle. Supabase panelinde bu değeri Edge Function ortamına `CRON_SECRET`, Vault'a `cron_secret` adıyla gir. Proje adresini Vault'a `project_url` adıyla gir.
3. Edge Function'ı yayımla: `npx --yes supabase@2.122.1 functions deploy fetch-daily-puzzles`.
4. İlk günün bulmacasını iste; panelin SQL düzenleyicisinde çalıştır: `select private.request_puzzles((now() at time zone 'Europe/Istanbul')::date);`

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-060 AC1] Görev aynı gün iki kez çalışırsa oyun başına tek bulmaca kaydı bulunur. | pgTAP (`store_daily_puzzle`) |
| 2 | [FR-060 AC2] Bir dosya 404 dönerse diğer iki oyunun bulmacası yine kaydedilir. | elle (Edge Function, yanlış adresle) |
| 3 | [FR-060 AC3] 23:30'da istemci ertesi günün bulmacasını okuyamaz; 00:00'da okuyabilir. | pgTAP |
| 4 | [FR-060 AC4] 20 Aralık bulmacası için 21 Aralık 00:01'de gönderilen doğru çözüm reddedilir; ödül yazılmaz ve seri ilerlemez. | pgTAP |
| 5 | [FR-061 AC1] İstemcinin aldığı bulmaca verisinde `solution` alanı yoktur. | pgTAP |
| 6 | [FR-061 AC2] Admin dahil hiçbir rol çözüm tablosunu istemciden okuyamaz. | pgTAP |
| 7 | [FR-062 AC1] Tek hücresi yanlış Sudoku çözümü kabul edilmez ve `game_plays`'te satır oluşmaz. | pgTAP |
| 8 | [FR-062 AC2] Çapraz komşu iki taç içeren Queensguard çözümü kabul edilmez. | pgTAP |
| 9 | [FR-062 AC3] Önce yanlış, ardından doğru çözüm gönderen kullanıcı bulmacayı kazanır ve ödülü tam alır. | pgTAP |
| 10 | [FR-062 AC4] Yarım bırakılan bulmaca, uygulama kapatılıp aynı gün açıldığında dolu hücreleriyle gelir; ertesi gün yeni bulmaca boş gelir. | widget testi, elle |
| 11 | [FR-062 AC5] Bağlantı yokken tamamlanan doğru çözüm, bağlantı gelince yeniden gönderildiğinde kabul edilir ve ödül yazılır. | widget testi, elle |
| 12 | [FR-063 AC1] 10 saniyede de 40 dakikada da kazanılan bulmaca 2 kredi yazar. | pgTAP |
| 13 | [FR-063 AC2] Sınır 2 iken günün üçüncü bulmacasını kazanan kullanıcıya ödül yazılmaz; `rewarded = false` kaydedilir. | pgTAP |
| 14 | [FR-063 AC3] Kazanılmış bulmaca için yeniden gönderilen çözüm ödül yazmaz. | pgTAP |
| 15 | [FR-064 AC1] Yedinci ardışık günün ilk kazanılan bulmacasında 2 kredi ödül ile 50 kredi bonus ayrı defter satırları olarak yazılır ve `current_streak` 0 olur. | pgTAP |
| 16 | [FR-064 AC2] Aynı gün kazanılan ikinci bulmaca seriyi artırmaz. | pgTAP |
| 17 | [FR-064 AC3] Serisi 4 olan kullanıcı bir gün oynamayıp ertesi gün kazanırsa serisi 1 olur. | pgTAP |
| 18 | [T11] ROLE-ADMIN: Bulmaca çözümünü istemciden okur → reddedilir | pgTAP |
| 19 | Kazanılmış bulmaca için ikinci `submit_game` çağrısı ilk sonucu döner; bakiye ve seri değişmez | pgTAP |
| 20 | Aynı satırdaki iki 5 kırmızı ve altı çizili görünür; tekrar varken dolu tahta gönderilmez | birim testi, widget testi |
| 21 | Yanlış `x-cron-secret` ile çağrılan Edge Function 401 döner | elle |
| 22 | Serisi 4 olup iki gündür oynamayan kullanıcıda "Serin yok" yazar | widget testi |
| 23 | Serinin tamamlandığı gün kazanılan ikinci bulmacada pencere "2 kredi hesabına geçti." yazar, seri cümlesi göstermez | widget testi |
| 24 | Ödül sınırı dolmuşken pencere, serinin tamamlandığı gün "Bugünün ödül sınırı doldu.", serisi süren kullanıcıda "Bugünün ödül sınırı doldu, ama serin sürüyor." yazar | widget testi |
| 25 | [FR-023 AC1] `game_reward` 2'den 3'e çıkarıldığında sonraki kazanılan bulmaca 3 kredi yazar; eski defter satırları değişmez. İlk bulmacanın ödülünden sonra admin ayarı değiştirir. Aynı kullanıcı aynı gün farklı bir bulmacayı kazanır, günlük sınır dolmamıştır. Yeni ödülün defter tutarı 3'tür ve değişiklikten önceki defter satırları aynıdır. | pgTAP |
| 26 | `expert` zorluğunda bir Sudoku veya Mini Sudoku dosyası reddedilir. Aynı zorluktaki, diğer alanları geçerli olan Queensguard dosyası kaydedilir. | elle (Edge Function) |
| 27 | [FR-060 AC5] Etkin olmayan oyun için dosya isteği gönderilmez. Oyun listede, doğrudan oynama işleminde ve Defter tamamlanma hesabında yer almaz. | pgTAP, widget testi, Edge Function denemesi |
| 28 | [FR-062 AC6] İlk yanıt kaybolduktan sonra aynı gün yeniden gönderim, arada başka oyun kazanılsa ve ayarlar değişse bile ilk başarı yanıtını aynen döndürür. Yeni kazanma, ödül veya seri hareketi yazılmaz. | pgTAP |
| 29 | [FR-060 AC6] 00:05'te alınamayan dosya için sonraki saatin 5. dakikasında yeniden istek gönderilir. Etkin oyunların hepsinin bulmacası varken istek gönderilmez. | pgTAP |
| 30 | Çözümünde 0 bulunan ve çözümü `givens` ile uyuşmayan Sudoku dosyaları kaydedilmez; aynı istekteki geçerli dosya kaydedilir | elle (Edge Function) |
| 31 | Serinin tamamlandığı gün Oyunlar ekranı "Serini tamamladın" yazar ve bütün kareler doludur; ertesi gün "Serin yok" yazar | widget testi |
| 32 | Ödül 0 iken ya da bugünün ödül sınırı dolmuşken satırda ve üst çubukta yalnız "Orta" yazar. Bonus 0 iken seri cümlelerinde kredi geçmez. Seri uzunluğu kullanıcının serisinden küçükken kalan gün 1'dir ve son kare boştur | widget testi |
| 33 | Oyunlar ekranı açıkken Türkiye'de gün değişirse satıra dokunmak bulmacayı açmaz, yeni günün bulmacalarını yükler | widget testi |
| 34 | Etkin oyun yokken "Şu an oynanacak bulmaca yok." yazar ve seri bölümü görünür | widget testi |
| 35 | Yanlış bulunan tahta çıkıp dönünce gönderilmez; bir hücresi değişip yeniden dolunca gönderilir. Gönderilememiş dolu tahta [Tekrar gönder] ile gelir ve kendiliğinden gönderilmez | widget testi |
| 36 | Çözüm gönderilirken geri tuşu ekranı kapatmaz; yanıt gelince kazanma penceresi açılır | widget testi |
| 37 | Ekran okuyucu hücreyi konumu ve içeriğiyle okur. %130 yazı boyutunda tahtadaki rakamlar büyümez, öteki metinler kesilmez | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Rakam tuşuna yeniden basma, yanlış tahtanın yeniden gönderilmemesi |
| 3 | 2026-12-22 | D-013 | Serinin tamamlandığı gün sonraki bulmacada seri cümlesi yazmaz |
| 4 | 2026-12-22 | D-020 | Serinin tamamlandığı gün ödül sınırı metni seriden söz etmez |
| 5 | 2026-12-25 | — | Modül kimliği, onaylı zorluk sınırı ve ödül değişikliğinin kabul testi |
| 6 | 2026-12-25 | D-29 | Etkin oyun sözleşmesi ve değişmez ilk kazanma yanıtı |
| 7 | 2026-12-26 | D-033, D-035, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2026-12-31 | D-098, D-099, D-100, D-101, D-102, D-103, D-104, D-105, D-106 | Saatlik yeniden deneme, bozuk çözüm denetimi, gün değişimi, seri ve ödül metinleri, dolu tahtaya dönüş, geri tuşu, erişilebilirlik ve çizim ölçüleri |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-31 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261230000200_games.sql`, `supabase/functions/fetch-daily-puzzles/index.ts`, `supabase/tests/090_games.sql`, `supabase/config.toml`, `frontend/lib/` (`models/`, `services/`, `screens/games/`, `widgets/format.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on migration'ı hatasız uyguladı · pgTAP: 1115/1115 geçti (P-12 77) · `flutter analyze` temiz, `flutter test` 664/664. SQL 40, Dart kodu 35 ayrı yerde geçici olarak bozuldu; ilk denemede SQL'de dört, Dart'ta bir bozma kaçtı, testler güçlendirildi ve hepsi yakalandı. Edge Function yerelde gerçek kaynak dosyalarıyla ve sahte yanıtlarla denendi: 401 ve 400 yanıtları, ikinci çağrıda yeniden istek gitmemesi, bir adres bozukken ötekilerin kaydedilmesi, `expert` zorluk, çözümünde 0 bulunan ve `givens` ile uyuşmayan dosya, Vault ile `request_puzzles` üzerinden bütün zincir. `GameService` yerel Auth ve geçici PostgREST ile denendi: yanlış ve doğru çözüm, bağlantı kopunca yeniden gönderme, dünün bulmacası, ertesi günün ve çözümün görünmemesi, kapatılan oyun. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla oynandı: iki bulmacanın çözülmesi, not, tekrar eden rakam, uygulama kapatılıp yarım tahtaya dönüş, bağlantı kesikken gönderme, serinin tamamlandığı gün, eksik bulmaca, 360 birim genişlik ve %130 yazı ölçeği. Oyunlar ekranına Defter'den giriş P-13'te geldiğinden ekran geçici bir başlangıç dosyasıyla açıldı; dosya silindi. Deneme verisi silindi. Migration buluta gönderilmedi, Edge Function yayımlanmadı, gerçek telefonda denenmedi.
- **Kabul kontrolü:** 37/37
- **Sonuç:** başarılı
- **Sapmalar ve düzeltmeler:** Öykünücüde ve görüntülerde bulunan üç kusur düzeltildi (nasıl): kutu çizgisi ince çizgilerle kesiştiği yerde çentikliydi; bulmaca çözülünce kazanma penceresinin arkasında [Tekrar gönder] beliriyordu; çözülen bulmaca saklanan tahtaların temizliğinde telefonu paylaşan öteki kullanıcının tahtasını da siliyordu. Promptta yazmayan teknik ayrıntılar (nasıl): uygulama yalnız ekranı olan oyunları listeler, Queensguard P-19'da eklenir; boş tahta saklanmaz, "Yarım kaldı" saklanan tahta varsa yazar; 9×9 hücresi tam sayı ölçüdedir ve geniş ekranda büyür, Mini Sudoku aynı dış ölçüyü paylaşır; notların hücredeki yeri sabittir; kazanma penceresindeki daireyi ekran okuyucu okumaz, tutarı cümle söyler. "Henüz doğru değil" mesajı, bulmacaların tek çözümü olduğu için gerçek bulmacalarla görülmez; widget testiyle doğrulandı. İstek sırasında kopan bağlantı (sunucuya ulaşıldıktan sonra kapanan) P-00'daki eşlemeye göre "Bir şeyler ters gitti. Tekrar dene." yazar; bağlantı hiç kurulamazsa bağlantı mesajı çıkar.

### 2026-12-31 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları ve telefonda deneme
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` ve `functions deploy` proje sahibinin isteğiyle çalıştırıldı; `20261230000200_games.sql` bulut projesine hatasız uygulandı. Buluttaki fonksiyonlar, çalıştırma izinleri, eklentiler, zamanlanmış görevler ve etkin oyunlar yereldekiyle aynı. Gizli değeri proje sahibi panelden girdi (`CRON_SECRET`, Vault `cron_secret`); proje adresi Vault'a `project_url` adıyla yazıldı. Gizli değer olmadan yapılan çağrı 401 döndü. `private.request_puzzles` ile 31 Aralık'ın Sudoku ve Mini Sudoku dosyaları indi, çözümleriyle kaydedildi. Uygulamanın yayın sürümü gerçek telefonda (Android 13, 360 birim genişlik) bulutla denendi: Oyunlar listesi, yarım bırakılan Mini Sudoku'nun uygulama kapatılıp açılınca aynen gelmesi, çözülünce kazanma penceresi; deftere 2 kredi `game_reward` yazıldı, bakiye 50'den 52'ye, seri 1'e çıktı. Zamanlanmış görevlerin kendiliğinden bulmaca getirmesi henüz görülmedi; ilki 23.00'te ertesi gün için çalışır.
- **Kabul kontrolü:** 37/37
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
