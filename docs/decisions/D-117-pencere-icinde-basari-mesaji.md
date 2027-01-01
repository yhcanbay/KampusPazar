---
id: D-117
baslik: Kullanıcı penceresinde başarı mesajı pencerenin içinde
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-15'in okunması
etkilenen_idler: [SCR-027]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 74 -> 75
yerine_gectigi: null
yerine_gecen: null
---

# D-117 — Kullanıcı penceresinde başarı mesajı pencerenin içinde

## Bağlam

Kullanıcı penceresi başarılı işlemden sonra güncel bilgiyle açık kalır. Kısa mesaj (CMP-MESSAGE) ekranın altında çıktığı için açık pencerenin arkasında kalır ve görünmez.

## Önceki durum

Mesaj metinleri yazıyordu; pencere açıkken nerede görünecekleri yazılı değildi.

## Karar

- Başarı mesajı kullanıcı penceresinin içinde, düğmelerin hemen üstünde, solunda onay simgesiyle yazar.
- Mesaj yeni işlem başlayınca kalkar.
- "Kredi düzeltildi." de düzeltme penceresi kapanınca burada yazar.

## Gerekçe

Kullanıcı sonucu, değişen satırların yanında görür ve aynı kişide başka işleme geçebilir. Açık penceredeki hatalar da aynı yerde yazar (UX-007).

## Değerlendirilen seçenekler

- **Pencereyi kapatıp mesajı listenin altında göstermek:** Yeni bakiyeyi görmek için kullanıcıyı yeniden açmak gerekirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-027.
- **Promptlar:** P-15 (8 → 9).
- **Kod:** `user_sheet.dart`.
