---
id: D-037
baslik: Unicode metin ölçümünü eşitle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [ARCH-007, FR-001, FR-005, FR-007, FR-025, FR-030, FR-044, FR-046, FR-050, FR-073, CMP-INPUT, UX-002]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 9 -> 10
  - docs/04-database-design.md: 15 -> 16
  - docs/05-ui-ux-guidelines.md: 25 -> 26
yerine_gectigi: null
yerine_gecen: null
---

# D-037 — Unicode metin ölçümünü eşitle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

Sayaç, yazma ve yapıştırma sınırı, uygulama ve Postgres doğrulaması Unicode kod noktalarını kullanır. Uzunluk kuralına tabi metinlerin iki ucundan yalnız U+0020 temizlenir. Parola aynen iletilir ve uzunluğu kırpılmadan ölçülür. Birleşik karakter, emoji, boşluk ve yapıştırma ortak örneklerle sınanır.

## Gerekçe

Unicode dizileri Flutter varsayılan sayacı ve Postgres arasında aynı ölçüyle değerlendirilir.

## Etkiler

- [03-technical-architecture.md](../03-technical-architecture.md) rev 9 → 10.
- [04-database-design.md](../04-database-design.md) rev 15 → 16.
- [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) rev 25 → 26.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
