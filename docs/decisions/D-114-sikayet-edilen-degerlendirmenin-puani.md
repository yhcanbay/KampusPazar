---
id: D-114
baslik: Şikâyet edilen değerlendirmede puan görünür
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-14'ün okunması
etkilenen_idler: [SCR-024]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 71 -> 72
yerine_gectigi: null
yerine_gecen: null
---

# D-114 — Şikâyet edilen değerlendirmede puan görünür

## Bağlam

Yorumsuz değerlendirme de şikâyet edilebilir. Kartta yalnız yorum metni gösterilince böyle bir değerlendirmede incelenecek bir şey kalmıyordu.

## Önceki durum

Değerlendirme kartında yalnız metin ve yazanın adı vardı.

## Karar

Değerlendirme kartında her zaman beş yıldızlık puan, altında varsa yorum ve yazanın adı bulunur.

## Gerekçe

Moderatör, kaldırınca ortalamadan çıkacak puanı görerek karar verir.

## Değerlendirilen seçenekler

- **Yalnız yorum ve ad:** Yorumsuz değerlendirmede kart boş kalırdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-024.
- **Promptlar:** P-14 (9 → 10).
- **Kod:** `report_review_screen.dart`.
