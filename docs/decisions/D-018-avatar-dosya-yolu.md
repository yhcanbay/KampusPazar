---
id: D-018
baslik: avatar_url alanı Storage dosya yolunu saklar
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [DM-PROFILES]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-018 — avatar_url alanı Storage dosya yolunu saklar

## Bağlam

Profil fotoğrafları herkese kapalı bir Storage kovasındadır ve oturumla indirilir; açılabilir bir adresleri yoktur. P-07 alana dosya yolunu yazıyordu, tablo tanımı ise adres diyordu.

## Önceki durum

"Supabase Storage adresi".

## Karar

`profiles.avatar_url` Supabase Storage'daki dosya yolunu saklar. Alanın adı değişmez.

## Gerekçe

Kova özel olduğu için kalıcı bir adres yoktur; yol, dosyayı bulmaya yeter.

## Değerlendirilen seçenekler

- **Adres saklamak —** kovanın herkese açık olmasını ya da süreli adres üretilmesini gerektirir.
- **Yol saklamak —** seçildi.

## Etkiler

- **Dokümanlar:** `04` → DM-PROFILES.
- **Promptlar:** P-03: rev 1 → 2. P-07'de doğru yazıyordu.
- **Kod:** Henüz kod yok.
