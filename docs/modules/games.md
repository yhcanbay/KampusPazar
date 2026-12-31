---
tur: modul
id: MOD-GAMES
durum: onayli
rev: 5
son_karar: D-104
guncelleme: 2026-12-31
---

# MOD-GAMES — Günlük oyunlar

> Öğrencinin her gün uygulamaya girip kısa bir bulmaca çözmesini özendirir; kredisi olmayan öğrenciye de kredi kazandırır.

## 1. Amaç ve kapsam

- **Kapsam içi:** Sudoku, Mini Sudoku, Queensguard; günlük ödül, seri bonusu
- **Kapsam dışı:** istemcinin bulmaca kaynağına doğrudan bağlanması

**Tasarım ilkesi:** LinkedIn'in günlük oyunları gibi: gir, oyna, çık. Kaybetme, süre baskısı ve deneme sınırı yoktur. Günlük ödül küçüktür; asıl ödül seri bonusudur.

## 2. Gereksinimler

FR-060, FR-061, FR-062, FR-063, FR-064

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-GAMES | oyun listesi | R |
| DM-DAILY-PUZZLES | günün bulmacası | R; yazma yalnız zamanlanmış görevle |
| DM-PUZZLE-SOLUTIONS | doğrulama | yalnız sunucu |
| DM-GAME-PLAYS | kullanıcının kazandığı bulmacalar | R; yazma yalnız fonksiyonla |
| DM-PROFILES | `current_streak`, `last_play_date` | R; yazma yalnız fonksiyonla |

## 4. Ekranlar ve akış

1. Zamanlanmış görev her gün 23:00'te ertesi günün etkin oyun bulmacalarını kaydeder; bulmacalar 00:00'da (Türkiye saati) görünür olur. Alınamayan bulmaca 00:05'ten başlayarak her saat yeniden denenir.
2. Öğrenci oyunu açar; günün bulmacası çözümsüz gelir. Daha önce kazandıysa bulmaca kazanılmış görünür.
3. Öğrenci tahtayı tamamlar, çözüm gönderilir ve `submit_game` doğrular.
4. Yanlışsa kayıt oluşmaz, öğrenci devam eder. Doğruysa günlük ödül yazılır ve seri ilerler; seri 7 güne ulaştıysa seri bonusu da yazılır.

**Ekranlar:** SCR-015 Oyunlar ve seri · SCR-016 Sudoku (9×9 ve 6×6) · SCR-017 Queensguard

## 5. İş kuralları

- Kaynak dosyalar herkese açıktır; çözümün uygulama dışından görülebilmesi kabul edilen bir risktir.
- Süre, deneme sayısı ve hatalar ne ödülü ne seriyi etkiler; saklanmaz.
- Günlük ödül iki koşula bağlıdır: bulmacanın kazanılması ve günlük sınırın dolmamış olması. Seri yalnız kazanmaya bağlıdır.
- Yarım kalan bulmaca gün bitene kadar telefonda saklanır; kazanılan bulmaca yeniden açılmaz.
- Tahta kurallara uygun biçimde dolunca çözüm kendiliğinden gönderilir. Gönderilemezse tahta korunur ve kullanıcı yeniden gönderir; dolu tahta yeniden açılınca kendiliğinden gönderilmez.
- Sunucunun yanlış bulduğu tahta telefonda işaretlenir; bir hücresi değişmeden, ekrandan çıkıp dönünce de gönderilmez.
- Yalnız bugünün bulmacası oynanır; 00:00'dan sonra önceki günün çözümü kabul edilmez.
- Yalnız etkin (`games.is_active = true`) oyunların dosyaları çekilir ve bu oyunlar Oyunlar ile Defter hesaplarında kullanılır. İlk verilerde Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. Queensguard ekranı teslim edilince onun migration dosyası oyunu etkinleştirir.
- İlk başarılı gönderimde kullanıcıya dönen sonuç `game_plays.result_snapshot` alanına aynı transaction içinde yazılır. Aynı Türkiye gününde aynı kullanıcı ve bulmaca için yeniden gönderim bu JSON nesnesini döner. Ayarlar veya seri daha sonra değişse de ilk yanıtın değerleri korunur. Önceki günün gönderimi, kazanılmış olsa da `puzzle_expired` ile reddedilir.
- Tahta dizileri satır satır sıralanır: sıra = satır × boyut + sütun. Mini Sudoku'nun kutuları 3 sütun × 2 satırdır.

## 6. Backend iletişimi

- Edge Function: etkin oyun başına bir dosya isteği. Her saatin 5. dakikasındaki görev bugünün yalnız eksik dosyalarını yeniden dener, eksik yoksa istek göndermez. Kaynakta bilinmeyen alanlar yok sayılır. Sudoku'larda çözümün dolu olduğu ve `givens` ile uyuştuğu denetlenir.
- Okuma: günün bulmacası `daily_puzzles`'tan, RLS ile.
- Fonksiyon: `submit_game(puzzle_id, solution)`.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Bulmaca çözümü okuma | ✗ | ✗ | ✗ | SEC-013 |
| Oyun oynama | kendi adına | kendi adına | kendi adına | SEC-024 |
| Ödül yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon | SEC-007 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Günün dosyası yok (404), biçimi ya da çözümü bozuk | Dosya alınana kadar o oyun oynanamaz; diğerleri etkilenmez |
| Yanlış çözüm | Kayıt oluşmaz; kullanıcı devam eder |
| Çözüm gönderilemedi (bağlantı ya da başka hata) | Tahta korunur; kullanıcı yeniden gönderir |
| Gün değiştikten sonra gönderilen eski çözüm | Reddedilir; yeni bulmaca yüklenir |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-ECONOMY → oyun ödülü ve seri bonusu.
- MOD-NOTIFICATIONS → seri bonusu bildirimi.

## 10. Test senaryoları

- [ ] Mutlu yol: kazanılan bulmaca 2 kredi yazar ve seri 1 artar
- [ ] Yanlış çözüm kayıt oluşturmaz; ardından gönderilen doğru çözüm tam ödül alır
- [ ] İstemcinin aldığı bulmaca verisinde çözüm bulunmaz
- [ ] Yarım bırakılan bulmaca aynı gün kaldığı yerden açılır
- [ ] Aynı bulmacadan ikinci ödül alınamaz
- [ ] Önceki günün bulmacası 00:00'dan sonra kabul edilmez
- [ ] Yedinci ardışık günde 50 kredi seri bonusu yazılır
