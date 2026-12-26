---
id: D-059
baslik: Sunucu rolünün tablo izinleri açıkça verilir
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-04 (2026-12-26)
etkilenen_idler: [FR-022, SEC-100]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 23 -> 24
yerine_gectigi: null
yerine_gecen: null
---

# D-059 — Sunucu rolünün tablo izinleri açıkça verilir

## Bağlam

Kurulum betiği rolleri, bulmaca görevi de bulmacaları `service_role` ile yazar. P-04 çalıştırılırken bu rolün tablo izinlerinin Supabase'in varsayılanına bırakıldığı görüldü.

## Önceki durum

`service_role` rolünün kredi tablolarına yazamayacağı yazılıydı; öteki tablolarda "izinlerini korur" deniyordu, hangi izinler olduğu yazmıyordu.

## Karar

`service_role` rolüne `wallets`, `point_ledger` ve `escrows` dışındaki bütün `public` tablolarında `select`, `insert`, `update` ve `delete`, bu üç tabloda yalnız `select` izni migration'da açıkça verilir.

## Gerekçe

Supabase yeni tablolara verdiği varsayılan izinleri değiştirebilir. Açık yazılan izin yerelde ve bulutta aynı sonucu verir.

## Değerlendirilen seçenekler

- **Varsayılan izinleri kullanmak:** Yerel ile bulut farklı davranabilir ve fark ancak işlem reddedilince anlaşılır.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 3. Ortak kurallar.
- **Promptlar:** P-04 (6 → 7). Öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-04'ün kodu karara uygundur.
