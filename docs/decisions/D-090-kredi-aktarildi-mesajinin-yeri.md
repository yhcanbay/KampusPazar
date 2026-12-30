---
id: D-090
baslik: Kredi aktarıldı mesajı değerlendirme penceresinin içinde yazar
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-10'un çalıştırılması
etkilenen_idler: [SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 52 -> 53
yerine_gectigi: null
yerine_gecen: null
---

# D-090 — "Kredi aktarıldı." değerlendirme penceresinin içinde yazar

## Bağlam

[Yardımı aldım] onaylanınca hem kısa mesaj çıkıyor hem değerlendirme penceresi kendiliğinden açılıyordu. Pencere ekranın altından açıldığı için mesajı örtüyor, kullanıcı kredinin geçtiğini görmüyordu. Durum, uygulama öykünücüde denenirken ortaya çıktı.

## Önceki durum

"Kredi aktarıldı." öteki işlemlerdeki gibi CMP-MESSAGE ile gösteriliyordu.

## Karar

[Yardımı aldım]'dan sonra açılan değerlendirme penceresinde, sorunun üstünde "Kredi aktarıldı." yazar. CMP-MESSAGE gösterilmez. Pencere başka yoldan açılınca bu satır yoktur.

## Gerekçe

Sonuç, kullanıcının o anda baktığı yerde görünür. Mesajı pencere kapandıktan sonraya bırakmak, değerlendirme gönderilince çıkan "Değerlendirmen gönderildi." ile üst üste gelirdi.

## Değerlendirilen seçenekler

- **Pencere kapanınca kısa mesaj:** iki mesaj art arda çıkardı; sonuç da geç öğrenilirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-012.
- **Promptlar:** P-10 (10 → 11).
- **Kod:** `booking_detail_screen.dart`, `review_sheet.dart`.
