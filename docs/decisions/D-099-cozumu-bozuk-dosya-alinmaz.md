---
id: D-099
baslik: Çözümü bozuk bulmaca dosyası alınamamış sayılır
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-060, MOD-GAMES]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 28 -> 29
  - docs/modules/games.md: 3 -> 4
yerine_gectigi: null
yerine_gecen: null
---

# D-099 — Çözümü bozuk bulmaca dosyası alınamamış sayılır

## Bağlam

Dosyanın yalnız dizi uzunlukları ve rakam aralığı denetleniyordu. Çözümünde boş hücre olan ya da çözümü verilen rakamlarla uyuşmayan bir Sudoku kaydedilirse o bulmacayı kimse kazanamaz.

## Önceki durum

Çözümün verilen rakamlarla uyuşması denetlenmiyordu.

## Karar

Sudoku ve Mini Sudoku'da çözümünde boş hücre bulunan ya da çözümü verilen rakamlarla uyuşmayan dosya alınamamış sayılır ve sonraki denemede yeniden istenir.

## Gerekçe

Kullanıcı kazanılamayan bir bulmacayla uğraşmaz. Queensguard'da çözüm dizisiyle karşılaştırma yapılmadığı, tahta kurallarla doğrulandığı için ek denetim gerekmez.

## Değerlendirilen seçenekler

- **Denetlememek:** Son 45 günün dosyaları doğruydu, ama kaynak bizim elimizde değil.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-060; [modules/games.md](../modules/games.md) → 6, 8.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `supabase/functions/fetch-daily-puzzles/index.ts`.
