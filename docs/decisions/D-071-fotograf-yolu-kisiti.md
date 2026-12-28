---
id: D-071
baslik: Profil yalnız kullanıcının kendi klasöründeki fotoğrafı gösterebilir
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [DM-PROFILES, FR-007, SEC-016]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 25 -> 26
yerine_gectigi: null
yerine_gecen: null
---

# D-071 — Profil yalnız kullanıcının kendi klasöründeki fotoğrafı gösterebilir

## Bağlam

Kullanıcı `avatar_url` alanını kendisi günceller. Alan serbest metindi: başkasının dosya yolu ya da çok uzun bir metin yazılabiliyordu.

## Önceki durum

`avatar_url` için yalnız "Supabase Storage dosya yolu" yazıyordu; backend değeri denetlemiyordu.

## Karar

`avatar_url` boştur ya da `{kullanıcı kimliği}/{uuid}.jpg` veya `{kullanıcı kimliği}/{uuid}.png` biçimindedir. Başka bir değer veritabanında reddedilir.

## Gerekçe

Yetki her zaman backend'de zorlanır (SEC-100). Tablo kısıtı, satırı hangi yol yazarsa yazsın çalışır.

## Değerlendirilen seçenekler

- **Yalnız istemcide denetlemek:** Doğrudan yapılan istek kuralı atlar.
- **Dosyanın var olduğunu da denetlemek:** Alan ile dosya ayrı işlemlerde yazılır; eksik dosyada zaten baş harfler görünür.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 3: DM-PROFILES.
- **Promptlar:** P-03 (9 → 10), P-07 (9 → 10).
- **Kod:** Kısıtı P-07'nin migration'ı ekler. Buluttaki profillerin hiçbirinde fotoğraf yolu yoktur.
