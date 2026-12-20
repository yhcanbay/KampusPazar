---
id: D-004
baslik: Form alanlarının ve seçim alanının görünümü
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [CMP-INPUT, CMP-SELECT, SCR-006, SCR-008]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-004 — Form alanlarının ve seçim alanının görünümü

## Bağlam

Formlarda alan adının yeri ve 70 bölümlük listeden nasıl seçim yapılacağı tanımlı değildi.

## Önceki durum

CMP-INPUT yalnız çerçeveyi ve durumları anlatıyordu; seçim alanı için bileşen yoktu.

## Karar

Alanın adı alanın üstünde durur. Seçim alanına dokununca alttan liste açılır; 10'dan uzun listede üstte arama alanı bulunur. Kontenjan hatası: "Kontenjan 1 ya da daha büyük bir tam sayı olmalı."

## Gerekçe

Üstte duran ad, alan doluyken de görünür. Alttan açılan liste uzun bölüm adlarını kesmeden gösterir.

## Değerlendirilen seçenekler

- **Material açılır menüsü —** hazır; 70 satırda aranamaz.
- **Alttan açılan aranabilir liste —** seçildi.

## Etkiler

- **Dokümanlar:** `05` CMP-INPUT, yeni CMP-SELECT, SCR-006 filtre penceresi, SCR-008 hataları.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
