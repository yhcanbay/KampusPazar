---
id: D-021
baslik: Süren işi olan istek ilanında "Yeniden aç" pasiftir
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [SCR-007]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 15 -> 16
yerine_gectigi: null
yerine_gecen: null
---

# D-021 — Süren işi olan istek ilanında "Yeniden aç" pasiftir

## Bağlam

FR-031, `accepted` ya da `delivered` rezervasyonu olan istek ilanının yeniden açılamayacağını söyler. Üç nokta menüsündeki seçeneğin bu durumda nasıl görüneceği yalnız P-09'da yazıyordu.

## Önceki durum

SCR-007'de tanımlı değildi. Menü tablosunda yalnız "Kapat ya da Yeniden aç" yazıyordu.

## Karar

SCR-007'de, `accepted` ya da `delivered` rezervasyonu olan istek ilanında "Yeniden aç" seçeneği pasiftir. Seçeneğin yanında açıklama metni yoktur.

## Gerekçe

Sunucunun reddedeceği bir işlem kullanıcıya açık görünmez. Yetkiyi yine sunucu zorlar; pasif seçenek güvenlik sayılmaz (SEC-100).

## Değerlendirilen seçenekler

- **Yalnız pasif —** seçildi.
- **Pasif ve altında "Bu ilan için süren bir iş var." —** kullanıcı nedenini görürdü; tercih edilmedi.

## Etkiler

- **Dokümanlar:** `05` → İlan detayı (SCR-007).
- **Promptlar:** P-09 kuralı zaten içeriyordu; gövdesi ve rev'i (4) değişmedi. Promptlarda yalnız `kaynaklar` ve `son_karar` güncellendi.
- **Kod:** Henüz kod yok.
