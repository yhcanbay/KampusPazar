---
id: D-079
baslik: Kontenjan 1–99 arasındadır
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, FR-031, DM-LISTINGS, SCR-008]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 24 -> 25
  - docs/04-database-design.md: 28 -> 29
  - docs/05-ui-ux-guidelines.md: 41 -> 42
  - docs/modules/listings.md: 5 -> 6
yerine_gectigi: null
yerine_gecen: null
---

# D-079 — Kontenjan 1–99 arasındadır

## Bağlam

Kontenjanın üst sınırı yoktu. Veritabanı türünü aşan bir sayı `22003` hatası veriyor, uygulama da bunu kredi hatası olarak gösteriyordu: "Kredi tutarı desteklenen sınırı aşıyor."

## Önceki durum

Teklif ilanında kapasite 1 ya da daha büyük bir tam sayıydı.

## Karar

Teklif ilanında kapasite 1–99 arasında bir tam sayıdır. Sınırı form ve veritabanı ayrı ayrı denetler. Formdaki hata: "Kontenjan 1–99 arasında bir tam sayı olmalı."

## Gerekçe

Bir öğrencinin aynı anda yüz kişiye yardım etmesi gerçekçi değildir. Yetki ve sınır backend'de zorlanır (SEC-100).

## Değerlendirilen seçenekler

- **Yalnız istemcide denetlemek:** Doğrudan yapılan istek sınırı atlar.
- **Üst sınırı veritabanı türünün sınırı yapmak:** Kullanıcı 2.147.483.647 kişilik ilan açabilir.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-031 (kural ve AC8). [04-database-design.md](../04-database-design.md) → 3: DM-LISTINGS. [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-008. [modules/listings.md](../modules/listings.md) → 5.
- **Promptlar:** P-03 (10 → 11), P-08 (9 → 10), P-09 (11 → 12).
- **Kod:** Kısıtı P-09'un migration'ı ekler; P-03'ün ve P-08'in migration'ları buluttadır ve değişmez.
