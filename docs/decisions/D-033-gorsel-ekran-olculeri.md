---
id: D-033
baslik: Görsel ekran ölçülerini sabitle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [NFR-002, UX-001, UX-004, CMP-TOP-BAR, CMP-BOTTOM-NAV, CMP-SHEET, SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SCR-006, SCR-007, SCR-008, SCR-009, SCR-010, SCR-011, SCR-012, SCR-013, SCR-014, SCR-015, SCR-016, SCR-017, SCR-018, SCR-019, SCR-020, SCR-021, SCR-022, SCR-023, SCR-024, SCR-025, SCR-026, SCR-027, SCR-028]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 23 -> 24
yerine_gectigi: null
yerine_gecen: null
---

# D-033 — Görsel ekran ölçülerini sabitle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

Üç HTML’nin mevcut ürün kurallarıyla uyumlu ekran yerleşimi ve ölçüleri uygulanır. KampüsMentör adı, 6 haneli kod akışı, 360 × 800 dp kabul tabanı, erişilebilirlik ölçüleri ve Queensguard’ta 2 dp sınırlar geçerlidir. Üst çubuk 56 dp, alt menü 64 dp, sohbet balonu 360 dp ekranda en çok 264 dp olur. Ortak ve ekran özelindeki ölçüler arayüz şartnamesi ile ilgili promptlara işlenir.

## Gerekçe

HTML paketleri ekran biçimlerini gösterir. Kabul için mobil ölçüler, yerleşimler ve işletim kuralları aynı şartnamede bulunur.

## Etkiler

- [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) rev 23 → 24.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
