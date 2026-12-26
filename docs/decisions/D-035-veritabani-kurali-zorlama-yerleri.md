---
id: D-035
baslik: Satır ve tablolar arası zorlama yerlerini belirle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [DM-ESCROWS, DM-REVIEWS, DM-DAILY-PUZZLES, SEC-020]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 13 -> 14
yerine_gectigi: null
yerine_gecen: null
---

# D-035 — Satır ve tablolar arası zorlama yerlerini belirle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

`CHECK` yalnız kendi satırındaki değerler için kullanılır. Emanet tutarının fiyat anlık değerine eşitliğini rezervasyon fonksiyonları, tamamlanmamış rezervasyona değerlendirme yazılmamasını `reviews` ekleme RLS politikası, `expert` zorluğunun yalnız Queensguard verisinde kullanılmasını bulmaca dosyası doğrulaması zorlar.

## Gerekçe

Her kural için yazmaya izin verilen yerde tek bir zorlama sorumlusu tanımlanır.

## Etkiler

- [04-database-design.md](../04-database-design.md) rev 13 → 14.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
