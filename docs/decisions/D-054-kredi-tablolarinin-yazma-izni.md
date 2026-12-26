---
id: D-054
baslik: Kredi tablolarının yazma izni tablolarla birlikte kapatılır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-03 (2026-12-26)
etkilenen_idler: [DM-WALLETS, DM-POINT-LEDGER, DM-ESCROWS]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 19 -> 20
yerine_gectigi: null
yerine_gecen: null
---

# D-054 — Kredi tablolarının yazma izni tablolarla birlikte kapatılır

## Bağlam

Supabase, yeni tablolarda uygulama bağlantı rollerine yazma izni verir. P-03 çalıştırılırken bu iznin bakiye, defter ve emanet tablolarında hangi adımda kapatılacağının yazmadığı görüldü.

## Önceki durum

Bağlantı rollerinin bu tablolara doğrudan yazamayacağı yazılıydı; iznin nerede geri alınacağı yazmıyordu.

## Karar

`wallets`, `point_ledger` ve `escrows` tablolarında `anon`, `authenticated` ve `service_role` rollerinin `insert`, `update`, `delete` ve `truncate` izinleri, tabloları oluşturan migration'da geri alınır.

## Gerekçe

`service_role` RLS'i atlar, `truncate` RLS'e bağlı değildir; ikisini de yalnız izin durdurur. Tablolar korumasız hiçbir an yaşamaz.

## Değerlendirilen seçenekler

- **Yetki kurallarıyla birlikte P-04'te kapatmak:** P-03 ile P-04 arasında kredi tabloları `service_role` için yazılabilir kalır.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 3. Ortak kurallar.
- **Promptlar:** P-03 (8 → 9). `04`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-03'ün kodu karara uygundur.
