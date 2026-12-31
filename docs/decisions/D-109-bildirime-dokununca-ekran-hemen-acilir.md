---
id: D-109
baslik: Bildirime dokununca ekran beklemeden açılır
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-13'ün okunması
etkilenen_idler: [SCR-022]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 66 -> 67
yerine_gectigi: null
yerine_gecen: null
---

# D-109 — Bildirime dokununca ekran beklemeden açılır

## Bağlam

Bildirime dokununca önce okundu bilgisi kaydediliyor, ekran ondan sonra açılıyordu. Yavaş bağlantıda dokunuş, istek süresi olan 10 saniyeye kadar yanıtsız kalırdı.

## Önceki durum

Önce okundu yapılır, sonra ekran açılırdı.

## Karar

İlgili ekran hemen açılır; bildirim aynı anda okundu işaretlenir. İşaretlenemezse hata gösterilmez, bildirim okunmamış kalır.

## Gerekçe

Kullanıcının istediği şey ekrandır; okundu bilgisi onu bekletmemelidir.

## Değerlendirilen seçenekler

- **Önce kaydetmek:** Dokunuş yanıtsız kalmış gibi görünür.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-022.
- **Promptlar:** P-13 (8 → 9).
- **Kod:** `notifications_screen.dart`.
