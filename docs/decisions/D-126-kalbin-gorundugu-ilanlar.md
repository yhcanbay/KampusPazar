---
id: D-126
baslik: Moderatörün kaldırdığı ilanda favori düğmesi yoktur
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-18'in okunması
etkilenen_idler: [SCR-007]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 82 -> 83
yerine_gectigi: null
yerine_gecen: null
---

# D-126 — Moderatörün kaldırdığı ilanda favori düğmesi yoktur

## Bağlam

Yayında olmayan ilanın detayını sahibi dışında yalnız rezervasyonun tarafı, moderatör ve admin açabilir. Duraklatılan ve kapatılan ilan yeniden yayınlanabilir; moderatörün kaldırdığı ilan geri gelmez.

## Önceki durum

Favori düğmesini yalnız ilan sahibinin görmediği yazıyordu. Yayında olmayan ilanda görünüp görünmediği yazılı değildi.

## Karar

- Moderatörün kaldırdığı ilanda favori düğmesi kimsede görünmez.
- Duraklatılmış ve kapalı ilanda görünür.

## Gerekçe

Duraklatılan ve kapatılan ilan favori listesine geri dönebilir; kişi onu favorisinden yalnız ilan detayında çıkarabilir. Kaldırılan ilan listede hiçbir zaman görünmeyeceği için düğmenin işi kalmaz; üç nokta menüsü de orada görünmez.

## Değerlendirilen seçenekler

- **Yalnız yayındaki ilanda göstermek:** Duraklatılan favori, yeniden yayınlanana kadar çıkarılamazdı.
- **Hepsinde göstermek:** Kaldırılan ilan favoriye eklenebilir, ama listede hiç görünmezdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-007.
- **Promptlar:** P-09 (14 → 15), P-18 (7 → 8).
- **Kod:** `listing_detail_screen.dart`.
