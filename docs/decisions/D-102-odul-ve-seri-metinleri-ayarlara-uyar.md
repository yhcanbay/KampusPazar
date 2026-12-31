---
id: D-102
baslik: Verilmeyecek kredi metinlerde geçmez
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-063, FR-064, SCR-015, SCR-016, SCR-017, SCR-028]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 59 -> 60
yerine_gectigi: null
yerine_gecen: null
---

# D-102 — Verilmeyecek kredi metinlerde geçmez

## Bağlam

Ödül ve seri tutarları admin ayarlarından gelir ve 0 olabilir. Günlük ödül sınırı da dolmuş olabilir. Bu durumlarda ekranlar verilmeyecek krediyi vadederdi. Seri uzunluğu kullanıcının serisinin altına indirilince kalan gün 0 ya da eksi çıkardı.

## Önceki durum

Metinler yalnız başlangıç ayarlarına göre yazılıydı; Defter'deki "Günün bulmacası" satırı dışında 0 durumu yoktu.

## Karar

- Bulmacadan ödül alınmayacaksa (`game_reward` 0 ya da bugünün ödül sınırı dolmuş) oyun satırında ve bulmaca ekranının üst çubuğunda yalnız zorluk yazar: "Orta".
- `streak_bonus` 0 ise seri cümlelerinde kredi geçmez: "2 gün daha oyna, serini tamamla.", "7 gün üst üste oyna, serini tamamla.", "7 günlük seri tamam!" Kural Oyunlar, kazanma penceresi ve Defter için aynıdır.
- Seri uzunluğu kullanıcının serisine eşit ya da ondan küçükse kalan gün 1 yazar ve serinin son karesi boş kalır; seri, kazanılan sonraki bulmacada tamamlanır.

## Gerekçe

Ekran, sunucunun gerçekten yapacağı şeyi söyler. Kalan günün 1 olması da doğrudur: sayaç ayara ulaştığı ilk kazanmada seri tamamlanır.

## Değerlendirilen seçenekler

- **Ayarları 0 yapmayı yasaklamak:** FR-023'ün aralıkları 0'a izin verir; admin ödülü kapatabilmelidir.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-015, SCR-016, SCR-017, kazanma penceresi, SCR-028.
- **Promptlar:** P-12 (9 → 10), P-13 (7 → 8), P-19 (8 → 9).
- **Kod:** `games_screen.dart`, `sudoku_screen.dart`, `win_sheet.dart`; Defter P-13 ile, Queensguard P-19 ile yazılır.
