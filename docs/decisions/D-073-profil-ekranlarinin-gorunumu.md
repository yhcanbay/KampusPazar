---
id: D-073
baslik: Profil ekranlarının eksik görünüm ve durumları tanımlandı
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [SCR-018, SCR-019]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 39 -> 40
yerine_gectigi: null
yerine_gecen: null
---

# D-073 — Profil ekranlarının eksik görünüm ve durumları tanımlandı

## Bağlam

P-07 okunurken profil ekranlarında bazı yazı biçimleri ve durumlar eksik bulundu.

## Önceki durum

Kimlik bölümünün, menünün ve değerlendirme satırının yazı biçimleri, Profili düzenle ekranında bölümler okunurken ve okunamayınca ne görüneceği, hiç değerlendirme yokken başlığın ve menüdeki sayının yazılıp yazılmayacağı tanımlı değildi.

## Karar

- **Yazı biçimleri:** Ad `text.title` `color.primary`; bölüm, sınıf ve üniversite `text.secondary` `color.text-secondary`; puan `text.secondary` `color.text`; hakkında yazısı ve menü adı `text.body` `color.text`; bölüm başlıkları `text.section` `color.text`; yorum `text.body` `color.text`; imza `text.secondary` `color.text-secondary`. Yıldızlar 16 birimdir; boş yıldız `color.text-secondary`. Ekran okuyucu değerlendirmenin yıldızlarını "5 üzerinden 4 yıldız" diye okur.
- **Hesap bilgileri (SCR-019):** `text.secondary` `color.text-secondary`, üstünde 1 dp `color.divider` çizgi ve 12 dp boşluk. Bağlantılar `text.body` `color.primary` ve altı çizilidir; not `text.note` `color.text-secondary`.
- **Bölümler okunurken (SCR-019):** yükleniyor görünümü; okunamazsa UX-001'deki hata ve "Tekrar dene".
- **Hiç değerlendirme yoksa:** başkasının profilinde "Değerlendirmeler" başlığı, kendi profilinde Değerlendirmelerim satırındaki sayı yazılmaz.

## Gerekçe

Yazı biçimleri onaylı ekran çizimlerinden alındı. Durumlar öteki ekranlardaki kurallarla aynıdır; sıfırın yazılmaması, açık şikâyet sayısındaki kuralla uyumludur.

## Değerlendirilen seçenekler

- **Yıldızları 24 birim çizmek (UX-009):** Çizimdeki 15–16 birimlik yazıyla aynı satırda büyük kalır.
- **"Değerlendirmeler (0)" yazmak:** Aynı bilgi puan satırında ve boş durum metninde zaten vardır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-018, SCR-019.
- **Promptlar:** P-07 (9 → 10).
- **Kod:** P-07 ile yazılır.
