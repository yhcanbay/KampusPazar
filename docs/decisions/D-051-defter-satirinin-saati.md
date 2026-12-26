---
id: D-051
baslik: Defter satırının saati yazıldığı andır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: P-03 incelemesi 2026-12-26
etkilenen_idler: [DM-POINT-LEDGER]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 16 -> 17
yerine_gectigi: null
yerine_gecen: null
---

# D-051 — Defter satırının saati yazıldığı andır

## Bağlam

Seriyi tamamlayan bulmaca kazanılınca deftere aynı işlemde iki satır yazılır: günlük ödül ve seri bonusu.

## Önceki durum

Her tabloda `created_at` varsayılanı `now()` idi. `now()` işlem boyunca aynı değeri verdiği için iki satırın saati eşit olur, "en yeni üstte" sıralamasında yerleri belirsiz kalırdı.

## Karar

`point_ledger.created_at` varsayılanı `clock_timestamp()`'tır. Saat, satırın yazıldığı andır.

## Gerekçe

Defter satırı cüzdan kilidi altında yazılır. Yazılma anı bu yüzden `balance_after` sırasıyla aynıdır ve ekrandaki bakiyeler doğru sırada görünür.

## Değerlendirilen seçenekler

- **Artan sıra numarası sütunu:** Ek sütun ister, P-06'daki sıralamayı da değiştirir.
- **`clock_timestamp()` (seçilen).**

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-POINT-LEDGER, 3. Ortak kurallar.
- **Promptlar:** P-03 (7 → 8). P-06'nın `created_at` sıralaması değişmez.
- **Kod:** yok; P-03 daha kodlanmadı.
