---
id: D-036
baslik: Kredi tutarı sınırlarını ve taşma hatasını sabitle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [FR-020, FR-021, FR-022, FR-024, FR-025, FR-032, FR-040, FR-042, FR-043, FR-044, FR-062, FR-063, DM-WALLETS, DM-POINT-LEDGER, DM-LISTINGS, DM-BOOKINGS, DM-ESCROWS, UX-007, SCR-008, SCR-027, MOD-LISTINGS, MOD-ECONOMY]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 17 -> 18
  - docs/04-database-design.md: 14 -> 15
  - docs/05-ui-ux-guidelines.md: 24 -> 25
  - docs/modules/listings.md: 3 -> 4
  - docs/modules/economy.md: 3 -> 4
yerine_gectigi: null
yerine_gecen: null
---

# D-036 — Kredi tutarı sınırlarını ve taşma hatasını sabitle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

İlan fiyatı 1–2.147.483.647 kredi arasındadır. Bakiye ve kayıtlı işlem tutarları Postgres `int` aralığına uyar. Ara hesaplar `bigint` ile yapılır. Üst sınırı aşan işlem atomik olarak `credit_limit_exceeded` koduyla reddedilir. İstemci “Kredi tutarı desteklenen sınırı aşıyor.” gösterir.

## Gerekçe

Alan türleri, aritmetik sınırları ve kullanıcıya dönen sonuç aynı kredi sözleşmesine bağlanır.

## Etkiler

- [02-functional-requirements.md](../02-functional-requirements.md) rev 17 → 18.
- [04-database-design.md](../04-database-design.md) rev 14 → 15.
- [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) rev 24 → 25.
- [listings.md](../modules/listings.md) rev 3 → 4.
- [economy.md](../modules/economy.md) rev 3 → 4.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
