---
id: D-057
baslik: Bulmaca politikası Türkiye'deki günü yardımcı fonksiyondan alır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-04 (2026-12-26)
etkilenen_idler: [DM-DAILY-PUZZLES]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 21 -> 22
yerine_gectigi: null
yerine_gecen: null
---

# D-057 — Bulmaca politikası Türkiye'deki günü yardımcı fonksiyondan alır

## Bağlam

Yarının bulmacasını `daily_puzzles` okuma politikası gizler. Politika günü ortak saatten almalıdır, ama istemci rolleri `private.clock_now()` fonksiyonunu çalıştıramaz. P-04 çalıştırılırken politikanın bu günü nasıl öğreneceğinin yazmadığı görüldü.

## Önceki durum

İstemcinin yalnız bugünden ileri olmayan satırları okuduğu yazılıydı; günün nereden alındığı yazmıyordu.

## Karar

Politika Türkiye'deki günü, `private.clock_now()` değerinden hesaplayan `private.turkey_today()` fonksiyonundan alır. İstemci rolleri yalnız bu fonksiyonu çalıştırabilir; `private.clock_now()` onlara kapalı kalır.

## Gerekçe

Uygulama ve testler aynı saati kullanır, istemci rolleri saate dokunamaz.

## Değerlendirilen seçenekler

- **`private.clock_now()` iznini istemci rollerine açmak:** Saatin istemciye kapalı olması kuralını bozar.
- **Politikada `now()` kullanmak:** Gece yarısı sınırı testlerin sabit saatiyle sınanamaz.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-DAILY-PUZZLES.
- **Promptlar:** P-04 (6 → 7). Öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-04'ün kodu karara uygundur.
