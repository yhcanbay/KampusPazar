---
id: D-111
baslik: Okunmamış bildirim ekran okuyucuda da ayırt edilir
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-13'ün okunması
etkilenen_idler: [SCR-022, SCR-028]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 68 -> 69
yerine_gectigi: null
yerine_gecen: null
---

# D-111 — Okunmamış bildirim ekran okuyucuda da ayırt edilir

## Bağlam

Okunmamış bildirim yalnız renk ve yazı kalınlığıyla ayrılıyordu. Zilin ekran okuyucudaki adı da okunmamış sayısını söylemiyordu.

## Önceki durum

Ekran okuyucu iki satırı aynı biçimde okurdu; zil yalnız "Bildirimler" diye okunurdu.

## Karar

- Zil, okunmamış sayısıyla okunur: "Bildirimler, 2 okunmamış". Okunmamış bildirim yoksa "Bildirimler" denir.
- Okunmamış satır "Okunmamış: Yeni mesaj, Selin Koç", okunmuş satır "Yeni mesaj, Selin Koç" diye okunur.

## Gerekçe

Bilgi yalnız renk ya da kalınlıkla verilmez. Sohbet rozeti de sayısını söyler.

## Değerlendirilen seçenekler

- **Satırın sonuna durum eklemek:** Kullanıcı bütün satırı dinledikten sonra öğrenirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-022.
- **Promptlar:** P-13 (8 → 9).
- **Kod:** `notifications_screen.dart`, `notification_bell.dart`.
