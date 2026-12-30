---
id: D-084
baslik: İlan detayının başvuru başlığı ve değerlendirmesiz sahip metni
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, SCR-007]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 46 -> 47
yerine_gectigi: null
yerine_gecen: null
---

# D-084 — İlan detayının başvuru başlığı ve değerlendirmesiz sahip metni

## Bağlam

İlan detayında iki metin yazılı değildi: istek ilanında açılan başvuru penceresinin başlığı ve hiç değerlendirmesi olmayan ilan sahibinin satırı.

## Önceki durum

Teklifte başlık "Başvur: {başlık}" idi, istekte tanımlı değildi. Sahip satırı yalnız puanı olan kullanıcı için tanımlıydı.

## Karar

İstekte de pencerenin başlığı "Başvur: {başlık}" olur. Hiç değerlendirmesi olmayan sahibin adının altında "Henüz değerlendirme yok · Matematik, 4. sınıf" yazar.

## Gerekçe

İki ilan türünde pencere aynı biçimde açılır. Değerlendirme metni profil ekranındakiyle aynıdır.

## Değerlendirilen seçenekler

- **İstekte "Yardım et: {başlık}":** Ana düğmeye yakın, ama penceredeki düğme [Başvur]'dur.
- **Yalnız bölüm ve sınıfı yazmak:** Kısa, ama değerlendirme olmadığını söylemez.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-007.
- **Promptlar:** P-09 (12 → 13).
- **Kod:** P-09 ile yazılır.
