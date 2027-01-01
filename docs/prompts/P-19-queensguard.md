---
id: P-19
baslik: Queensguard ekranı
durum: aktif
rev: 10
kod_rev: 10
son_karar: D-128
kaynaklar:
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/02-functional-requirements.md@33
  - docs/05-ui-ux-guidelines.md@85
  - docs/modules/games.md@5
kapsar: [MOD-GAMES, FR-062, FR-063, SCR-017, ARCH-013]
onkosul: [P-12]
cikti_dosyalari:
  - frontend/lib/models/daily_puzzle.dart
  - frontend/lib/models/puzzle_board.dart
  - frontend/lib/models/queensguard_board.dart
  - frontend/lib/models/sudoku_board.dart
  - frontend/lib/screens/games/games_screen.dart
  - frontend/lib/screens/games/puzzle_screen.dart
  - frontend/lib/screens/games/queensguard_board_view.dart
  - frontend/lib/screens/games/queensguard_screen.dart
  - frontend/lib/screens/games/sudoku_screen.dart
  - frontend/lib/services/game_service.dart
  - frontend/lib/widgets/crown_icon.dart
  - frontend/test/models/daily_puzzle_test.dart
  - frontend/test/models/queensguard_board_test.dart
  - frontend/test/screens/games/games_screen_test.dart
  - frontend/test/screens/games/queensguard_board_view_test.dart
  - frontend/test/screens/games/queensguard_screen_test.dart
  - frontend/test/screens/games/sudoku_screen_test.dart
  - frontend/test/screens/home/home_screen_test.dart
  - frontend/test/support/fake_game_service.dart
  - frontend/test/widgets/crown_icon_test.dart
  - supabase/migrations/20261231000400_enable_queensguard.sql
  - supabase/tests/090_games.sql
  - supabase/tests/150_queensguard.sql
---

# P-19 — Queensguard ekranı

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Queensguard oyununun ekranını, tahta kurallarını ve çizilen taç simgesini yaz; oyunu Oyunlar ekranına ekle. Bulmacanın çekilmesi, `submit_game`, kazanma penceresi ve yarım tahtanın saklanması P-12'de hazırdır.

## 2. Bağlam

**[MOD-GAMES]** Queensguard, renkli bölgelere ayrılmış bir tahtaya taç yerleştirme oyunudur. Ödülü ve seriye etkisi Sudoku ile aynıdır.

## 3. Veri modeli

Bulmaca verisi: `{"size": n, "regions": […]}`; `n` 5–12, `regions` `n × n` uzunluğunda düz dizi (sıra = satır × n + sütun), aynı sayı aynı bölgedir.

- Gönderilen çözüm: `n` uzunluğunda dizi, `solution[satır]` = taç sütunu (0'dan başlar).
- Saklanan yarım tahta: `{"cells": […]}`; 0 boş, 1 çarpı, 2 taç. Anahtar P-12'deki gibidir.

## 4. İş kuralları

**[FR-062]** Kazanma kuralı: her satırda, her sütunda ve her bölgede tam bir taç vardır; hiçbir iki taç çapraz dahil komşu değildir. Süre, deneme ve hata sayısı sonucu etkilemez; yanlış çözüm kayıt oluşturmaz. Yarım kalan tahta gün bitene kadar telefonda saklanır; açılmış bulmaca bağlantısız çözülebilir ve çözüm sonra yeniden gönderilir. Kazanılan bulmaca yeniden açılmaz.

**[FR-063]** Kazanılan bulmaca `game_reward` (2) kredi getirir; günde en çok `daily_game_reward_limit` (3) bulmaca ödüllüdür.

- **Hatalı taç:** aynı satırda, sütunda ya da bölgede birden çok taç varsa o taçların hepsi; çapraz dahil komşu taçların ikisi de.
- **Kendiliğinden gönderme:** taç sayısı `n` olunca ve hatalı taç yoksa.
- Çarpı yalnız oyuncunun notudur; doğruluğu etkilemez. Çarpılar kendiliğinden konmaz.

## 5. Ekranlar

**Sabit Queensguard girdisi.** Görsel 8 × 8’de satır ve sütun sıfır indeksli. Bölge satırları `00000011 / 00000111 / 00022211 / 00222333 / 44422333 / 44455566 / 44556666 / 77556666`; `(0,0)` çarpı, `(1,2)` taç. 10 × 10 çözüm testinde 100 hücreyi `region(row,column)=row` ile üret. Taç sütunları sıfır indeksli `[3,0,6,4,7,5,2,8,1,9]`. 5 ve 12 boyutları da satır bölgeli boş tahta ile sınanır.

### Queensguard (SCR-017)

- **Ölçü ve hizalama:** Tahta kare ve ortalıdır. 360 dp’de 8 × 8 örneğinde hücre 39 dp. Diğer boyutlar 316 dp dış çerçeveye eşit hücrelerle sığar; kullanılabilir alan darsa tahta küçülür. Her bölge ve tahta çizgisi aşağıdaki kendi 2 dp kuralına uyar. Tahta, açıklama, dokunma yönergesi ve temizleme düğmesi arasında 16 dp aralık bulunur. Kazanma penceresi CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Queensguard", sağda "Zor · 2 kredi" (ödül alınmayacaksa yalnız "Zor") · tahta · "Her satırda, her sütunda ve kalın çizgiyle ayrılan her bölgede bir taç olmalı. Taçlar çapraz da olsa yan yana gelemez." · "Bir kez dokun: çarpı. İki kez dokun: taç. Üçüncü dokunuş temizler." · ikincil [Tahtayı temizle].
- **Tahta:** bölgeler `color.primary` kalın çizgiyle ayrılır. Zeminleri `color.surface`, `color.grid`, `color.nav-border` ve `color.divider` tonlarındandır; komşu bölgeler farklı tondadır. Kareler tahta ekrana sığacak kadar küçülür (5–12 kare). Taç simgesi uygulamada çizilir.
- **Davranış:** Kurala uymayan taçlar kırmızı ve altı çizilidir. Taç sayısı tahta boyuna ulaşınca ve hata yoksa çözüm kendiliğinden gönderilir; gönderilemezse SCR-016'daki gibi [Tekrar gönder] görünür. Temizleme onayı: "Bütün taçlar ve çarpılar silinsin mi?" · [Temizle]. Tahta boşken [Tahtayı temizle] pasiftir.

- **Sınıf:** `QueensguardScreen(puzzle)`. Tahta, ekranın genişliğine sığan karedir; 12 karede her kare en az 26 birimdir.
- **Çizim:** Bitişik hücre sınırları 1 birim `color.divider`; `color.divider` zeminli bölgenin içinde `color.surface`. Farklı bölge sınırları ve dış çerçeve 2 birim `color.primary`. Komşuluk ortak kenardır. Bölge etiketleri sayısal artan sırayla, tonlar `color.surface`, `color.grid`, `color.nav-border`, `color.divider` sırasıyla denenir. İlk geçerli renk dizisi seçilir. Dört tonla geçerli dizi yoksa her bölgeye kendinden önce atanmış komşularda en az kullanılan ton verilir, eşitlikte listedeki ilk ton kullanılır. Taç hücre kenarının %60 genişliğindedir ve ortalanır; bu genişlik `24 × 24` çizim alanının kenarıdır. Alanda dolu, çerçevesiz yol noktaları sırayla `(3,7), (8,12), (12,4), (16,12), (21,7), (19,18), (5,18)` olur ve başlangıç noktasına kapanır. Normal taç `color.primary`, hatalı taç `color.note` ve altı çizilidir; çizgi taç genişliğinde, tacın 2 birim altında, 2 birim kalınlığında ve `color.note` rengindedir.
- **Taç:** `CrownIcon(size, color)` taç yolunu `CustomPainter` ile, verilen boyuta ölçekleyerek çizer. Çarpı, hücrenin merkezinde `color.text-secondary` renginde 1 birim kalınlıklı iki çizgidir. Çizgiler hücrenin yatay ve dikey uzunluğunun %35 ile %65 konumları arasındadır.
- **Ekran okuyucu:** Kare; konumu, bölgesi ve durumuyla okunur: "3. satır, 5. sütun, 2. bölge, taç". Durum "boş", "çarpı" ya da "taç"tır; kurala uymayan taca ", hatalı" eklenir. Bölgeler, etiketlerinin artan sırasıyla 1'den numaralanır.
- Gönderme sırasında tahtanın ve geri tuşunun kilitlenmesi, gece yarısı, gönderme hatası ve gönderilememiş tahtaya dönüş davranışı P-12'deki Sudoku ekranıyla aynıdır. [Tekrar gönder] tahtanın hemen altındadır. Çözüm, bir dokunuş taç koyunca ya da kaldırınca tahta tamamlandıysa kendiliğinden gönderilir; çarpı koyan dokunuş gönderme başlatmaz. Kazanma penceresi P-12'deki bileşendir.
- İstemci ile sunucu aynı kuralları denetlediği için sunucunun "yanlış" yanıtı beklenmez; gelirse UX-007'deki beklenmeyen hata gösterilir ve tahta yeniden açılır.

**Oyunlar ekranı (SCR-015):** üçüncü satır olarak Queensguard eklenir; simgesi `CrownIcon`'dur, metni ve durumları öteki satırlarla aynıdır.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-017 | 8 × 8 tahta, (0,0) çarpı, (1,2) taç; 10 × 10 doğrulama örneği; ayrı temizleme ve kazanma pencereleri |

## 6. Yetkilendirme

Yeni yetki kuralı yok; `submit_game` denetimleri P-12'dedir.

## 7. Backend iletişimi

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

`GameService.submit(puzzleId, solution)`. Yeni istemci sorgusu yok. `20261231000400_enable_queensguard.sql` migration dosyası `games.code = 'queensguard'` satırında `is_active = true` yapar. Oyun, sunucuda etkinleştirildikten ve günün dosyası geldikten sonra oynanır.

## 8. Kısıtlar

Gün ve teslim sınırları üretimde `private.clock_now()` ile hesaplanır. PgTAP sabit saatleri ve yerel transaction kuralı P-00’daki ortak kabul saatine uyar.

- **Kullanılacak paketler:** yeni paket yok. Taç için simge paketi ya da resim dosyası eklenmez.
- Kurallar ekrandan ayrı `lib/models/queensguard_board.dart` dosyasındadır.
- İki bulmaca ekranının ortak davranışı (saklama, kendiliğinden gönderme, kilit, [Tekrar gönder], gün değişimi, kazanma penceresi) tek yerdedir: `lib/screens/games/puzzle_screen.dart`. Sudoku ve Queensguard ekranları buradan türer; iki tahta `lib/models/puzzle_board.dart` arayüzünü uygular. `DailyPuzzle`, `SudokuPuzzle` ve `QueensguardPuzzle` olarak ikiye ayrılır. Sudoku ekranının davranışı değişmez.
- Etkinleştirme migration dosyası, tamamlanmış Queensguard ekranıyla birlikte uygulanır.

## 9. Kapsam dışı

- Süre, ipucu, geri alma, sürükleyerek çarpı koyma.

## 10. Çıktı

- `supabase/migrations/20261231000400_enable_queensguard.sql`, `supabase/tests/150_queensguard.sql`; `090_games.sql`, etkin olmayan oyun örneği için Queensguard'ı başta pasif yapar
- `lib/models/queensguard_board.dart`, `lib/models/puzzle_board.dart`, `lib/screens/games/queensguard_screen.dart`, `lib/screens/games/queensguard_board_view.dart`, `lib/screens/games/puzzle_screen.dart`, `lib/widgets/crown_icon.dart`; güncellenmiş `games_screen.dart`, `sudoku_screen.dart`, `sudoku_board.dart`, `daily_puzzle.dart`, `game_service.dart`
- Testler: `test/models/queensguard_board_test.dart`, `test/models/daily_puzzle_test.dart`, `test/screens/games/queensguard_screen_test.dart`, `test/screens/games/queensguard_board_view_test.dart` (çizim, nokta nokta), `test/widgets/crown_icon_test.dart`; üçüncü oyuna göre güncellenmiş Oyunlar ve Defter testleri
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince**

1. Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.
2. Bugünün Queensguard bulmacasını iste; panelin SQL düzenleyicisinde çalıştır: `select private.request_puzzles((now() at time zone 'Europe/Istanbul')::date);` Bugün kaydı olan Sudoku bulmacaları yeniden çekilmez.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-062 AC2] Çapraz komşu iki taç içeren Queensguard çözümü kabul edilmez. | birim testi, pgTAP (P-12) |
| 2 | [FR-062 AC4] Yarım bırakılan bulmaca, uygulama kapatılıp aynı gün açıldığında dolu hücreleriyle gelir; ertesi gün yeni bulmaca boş gelir. | widget testi, elle |
| 3 | Boş kareye bir dokunuş çarpı, ikinci dokunuş taç koyar, üçüncü dokunuş temizler | widget testi |
| 4 | Çapraz komşu iki taç kırmızı ve altı çizili görünür ve çözüm gönderilmez | widget testi |
| 5 | 10 karelik örnek bulmacada `[3,0,6,4,7,5,2,8,1,9]` dizilişi gönderilir ve kazanma penceresi açılır | widget testi |
| 6 | 5 ve 12 karelik tahtalar 360 birim genişlikte taşmadan çizilir | widget testi |
| 7 | Aynı bölge verisinde renk sırası, dış çizgi kalınlığı ve taç yolu SCR-017 tarifine eşittir. 360 × 800 görünüm %100 ve %130 yazı ölçeğiyle kontrol edilir. | widget testi |
| 8 | İlk veri Queensguard'ı pasif ekler. Ekranla gelen migration uygulandığında yalnız Queensguard satırının etkinliği `true` olur. | pgTAP |
| 9 | `color.divider` zeminli bölgenin içindeki hücre çizgileri beyazdır, öteki bölgelerde `color.divider` rengindedir | widget testi |
| 10 | Ekran okuyucu kareyi "3. satır, 5. sütun, 2. bölge, taç" biçiminde okur; kurala uymayan taca ", hatalı" eklenir | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-010 | Temizleme onayının düğmesi ve boş tahta; kural ekran tanımında |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-29, D-31 | Etkinleştirme ve ölçülü tahta çizimi |
| 5 | 2026-12-26 | D-033, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-041 | Etkinleştirilen günün bulmacasını isteme adımı |
| 8 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 9 | 2026-12-31 | D-102, D-104, D-105 | Ödül alınmayacakken üst çubuk; gönderme sırasında ve sonrasında Sudoku ile aynı davranış |
| 10 | 2027-01-01 | D-127, D-128 | En koyu bölgenin çizgisi, hatalı tacın alt çizgisi, karenin bölgesiyle okunması; kendiliğinden göndermenin anı |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000400_enable_queensguard.sql`, `supabase/tests/` (`150_queensguard.sql`, `090_games.sql`), `frontend/lib/` (`models/queensguard_board.dart`, `models/puzzle_board.dart`, `models/daily_puzzle.dart`, `models/sudoku_board.dart`, `screens/games/` altında beş dosya, `services/game_service.dart`, `widgets/crown_icon.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** pgTAP: 1436/1436 geçti (P-19 6) · `flutter analyze` temiz, `flutter test` 1029/1029 · yayın APK'sı derlendi. Dart kodu 36 ayrı yerde geçici olarak bozuldu, hepsi yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth ve geçici PostgREST (v16.6) ile, 1 Ocak 2027'nin gerçek 9 × 9 bulmacasıyla denendi: çarpı, taç ve hatalı taç, koyu bölgenin beyaz çizgileri, geri dönünce ve uygulama kapatılıp açılınca yarım tahta, temizleme, bağlantı yokken [Tekrar gönder], kazanma ve deftere geçen 2 kredi, %130 yazı boyutu. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi; migration buluta gönderilmedi.
- **Kabul kontrolü:** 10/10. 2. maddenin ertesi gün bölümü yalnız widget testiyle doğrulandı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Eksikler kodlamadan önce kullanıcıya soruldu (ne) → D-127, D-128. Gövdeye işlenen ayrıntılar (nasıl): Sudoku ekranıyla ortak davranış `puzzle_screen.dart`'a alındı, Sudoku testlerinin beklentileri değişmedi; fazla taç kaldırılınca tamamlanan tahta da gönderilir. Queensguard etkin olduğu için `090_games.sql` onu baştan pasif yapar, Defter'in "bitirdin" cümlesi üç oyunu bekler.

### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** buluta alma ("Geliştiricinin yapacakları", "Bitince" 1 ve 2)
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000400_enable_queensguard.sql` bulut projesine hatasız uygulandı, üç oyun da etkin. Günün bulmacası istendi (yanıt 200): 1 Ocak 2027'nin 9 × 9 Queensguard'ı 81 kare ve 9 bölgeyle kaydedildi. Çözüm yalnız `private.puzzle_solutions` tablosundadır, istemci rolleri okuyamaz. Telefondaki eski sürüm yalnız kendi bildiği iki oyunu okuduğu için etkilenmez (koddan görüldü). Queensguard ekranı bulutla denenmedi.
- **Kabul kontrolü:** değişmedi (10/10)
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
