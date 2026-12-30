---
id: D-085
baslik: Pasif seçim düğmelerinin ve üç nokta menüsünün görünümü
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-09
etkilenen_idler: [CMP-SEGMENT, CMP-TOP-BAR, SCR-007, SCR-008]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 47 -> 48
yerine_gectigi: null
yerine_gecen: null
---

# D-085 — Pasif seçim düğmelerinin ve üç nokta menüsünün görünümü

## Bağlam

İlan düzenlenirken tür seçimi, kapalı istek ilanında süren iş varken menüdeki "Yeniden aç" pasiftir. İkisinin pasif görünüşü ve üç nokta düğmesinin ekran okuyucu adı yazılı değildi; P-09 kodlanırken varsayımla yapıldı.

## Önceki durum

Tanımlı değildi.

## Karar

- Pasif yan yana seçim düğmeleri %40 opaktır; seçim görünür ama değiştirilemez.
- Üç nokta menüsündeki pasif seçeneğin metni `color.text-secondary` rengindedir ve seçilemez.
- Üç nokta düğmesinin ekran okuyucu adı "Diğer seçenekler"dir.

## Gerekçe

Pasif ana ve ikincil düğme de %40 opaktır; seçenek listesindeki pasif seçenek de `color.text-secondary` rengindedir. Ad, menüde ne olduğunu söyler.

## Değerlendirilen seçenekler

Başka seçenek değerlendirilmedi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → CMP-SEGMENT, CMP-TOP-BAR.
- **Promptlar:** P-00 (15 → 16), P-02 (8 → 9).
- **Kod:** P-09 çalıştırılırken yazıldı; yeniden üretilecek kısım yoktur.
