---
id: D-098
baslik: Eksik bulmaca gün içinde her saat yeniden denenir
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-060, MOD-GAMES]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 27 -> 28
  - docs/04-database-design.md: 30 -> 31
  - docs/modules/games.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-098 — Eksik bulmaca gün içinde her saat yeniden denenir

## Bağlam

Bulmaca dosyası gece iki kez istenir. İkisi de başarısız olursa o gün hiç oyun olmaz ve seri yapan kullanıcı serisini kaybeder.

## Önceki durum

Dosya 23.00'te istenir, alınamazsa yalnız 00.05'te bir kez daha denenirdi.

## Karar

00.05'ten başlayarak her saatin 5. dakikasında, bugünün yalnız eksik bulmacaları yeniden istenir. Eksik bulmaca yoksa istek gönderilmez.

## Gerekçe

Kaynak ya da bağlantı kısa süre kapansa da bulmaca gün içinde gelir; kimsenin elle bir şey yapması gerekmez. Bulmacalar tamamken dışarıya istek gitmez.

## Değerlendirilen seçenekler

- **Yalnız gece iki deneme:** Kaynak gece kapalıysa bütün gün oyunsuz geçer.
- **Daha sık denemek:** Kaynağa gereksiz yük bindirir; bir saatlik gecikme kabul edilir.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-060 (iş kuralları, AC6); [04-database-design.md](../04-database-design.md) → zamanlanmış görevler; [modules/games.md](../modules/games.md) → 4, 6, 8.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `20261230000200_games.sql`.
