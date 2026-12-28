---
id: D-074
baslik: Profil güncellemesi beklenmeyen hatayla biterse yeni fotoğraf silinmez
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-07
etkilenen_idler: [ARCH-010, FR-007]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 20 -> 21
yerine_gectigi: null
yerine_gecen: null
---

# D-074 — Profil güncellemesi beklenmeyen hatayla biterse yeni fotoğraf silinmez

## Bağlam

D-070, sonucu bilinmeyen kayıtta yüklenen fotoğrafın silinmemesini istiyor. Kodlarken görüldü: istek sunucuya ulaştıktan sonra yanıt yarıda kesilirse ya da çözülemezse hata `network` değil `unexpected` koduyla gelir. Kayıt bu durumda da sunucuda yapılmış olabilir.

## Önceki durum

ARCH-010 yalnız bağlantı hatasını ve kesin reddi tanımlıyordu; beklenmeyen hatada dosyanın ne olacağı yazmıyordu.

## Karar

Profil güncellemesi bağlantı hatasıyla ya da beklenmeyen hatayla biterse yüklenen dosya silinmez ve yeniden [Kaydet] aynı dosyayı gönderir. Dosya yalnız kesin rette silinir.

## Gerekçe

Kaydın yapılıp yapılmadığı bilinmezken silmek, profilin olmayan bir dosyayı göstermesine yol açabilir. Silmemenin bedeli en çok 2 MB'lık, kullanılmayan bir dosyadır.

## Değerlendirilen seçenekler

- **Beklenmeyen hatada silmek:** Kullanılmayan dosya kalmaz; kayıt yapılmışsa kullanıcının fotoğrafı kaybolur.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 4: ARCH-010.
- **Promptlar:** P-00 (14 → 15), P-07 (10 → 11).
- **Kod:** P-07 bu kurala göre yazıldı; değişiklik gerekmez.
