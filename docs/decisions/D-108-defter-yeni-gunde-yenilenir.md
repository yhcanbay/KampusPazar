---
id: D-108
baslik: Defter, uygulama yeni bir günde öne gelince yenilenir
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-13'ün okunması
etkilenen_idler: [SCR-028]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 65 -> 66
yerine_gectigi: null
yerine_gecen: null
---

# D-108 — Defter, uygulama yeni bir günde öne gelince yenilenir

## Bağlam

Uygulama akşam arkada bırakılıp sabah öne getirilebilir. Defter dünün tarihini, ilanlarını ve çözülmüş bulmaca bilgisini göstermeyi sürdürürdü.

## Önceki durum

Uygulama öne gelince yalnız bakiye ve okunmamış sayıları yenilenirdi.

## Karar

Uygulama öne geldiğinde, ekran son yüklendiğinden beri Türkiye'de gün değişmişse Defter kendiliğinden yenilenir.

## Gerekçe

Defter günün özetidir; dünün bilgisiyle açılması yanıltır. Aynı gün içinde öne gelişte gereksiz istek gitmez.

## Değerlendirilen seçenekler

- **Her öne gelişte yenilemek:** Bütün ekranlar için geçerli yenileme kuralından (UX-008) ayrılırdı ve kısa geçişlerde boşuna istek gönderirdi.
- **Gece yarısında zamanlayıcıyla yenilemek:** Açık duran ekranda bulmaca satırı zaten yeni günün Oyunlar ekranını açar.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-028.
- **Promptlar:** P-13 (8 → 9).
- **Kod:** `home_screen.dart`.
