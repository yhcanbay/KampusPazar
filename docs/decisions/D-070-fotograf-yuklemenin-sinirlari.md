---
id: D-070
baslik: Fotoğraf yükleme 30 saniye sürebilir, sonucu belirsiz kayıtta dosya silinmez
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [ARCH-010, FR-007]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 18 -> 19
yerine_gectigi: null
yerine_gecen: null
---

# D-070 — Fotoğraf yükleme 30 saniye sürebilir, sonucu belirsiz kayıtta dosya silinmez

## Bağlam

P-07 kodlanmadan önce okunurken iki sorun görüldü. Profil güncellemesinin yanıtı 10 saniyede gelmezse kayıt sunucuda yapılmış olabilir; yüklenen dosya silinirse profil olmayan bir dosyayı gösterir. Ayrıca 2 MB'lık bir dosyanın 10 saniyede yüklenmesi saniyede yaklaşık 1,7 Mbit yükleme hızı ister.

## Önceki durum

Bütün istekler 10 saniyeyle sınırlıydı. Fotoğraf kaydının belirsiz sonucu tanımlı değildi; P-07, profil güncellemesi başarısız olunca dosyayı her durumda siliyordu.

## Karar

- Profil fotoğrafının yüklenmesi 30 saniyeyle sınırlıdır; öteki istekler 10 saniyede kalır.
- Dosyanın adı, fotoğraf seçilince bir kez üretilir. Aynı ad yeniden yüklenince Storage `409` döner; yükleme tamamlanmış sayılır.
- Profil güncellemesi bağlantı hatasıyla biterse yüklenen dosya silinmez ve yeniden [Kaydet] aynı dosyayı gönderir. Kesin rette dosya silinir.

## Gerekçe

Kaydın yapılıp yapılmadığı bilinmezken silmek veri kaybettirir. Geride en kötü ihtimalle kullanılmayan, en çok 2 MB'lık bir dosya kalır. Aynı adı kullanmak, ilan ve mesajdaki işlem anahtarı kuralının dosyadaki karşılığıdır.

## Değerlendirilen seçenekler

- **Hatadan sonra profili yeniden okuyup karar vermek:** Bağlantı yokken okuma da başarısız olur.
- **Bütün isteklerin sınırını uzatmak:** Bağlantı yokken her ekran 30 saniye bekletir.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 4: ARCH-009, ARCH-010.
- **Promptlar:** P-00 (13 → 14), P-01 (10 → 11), P-07 (9 → 10).
- **Kod:** `guard()` süre sınırını parametre olarak alır; P-07 ile yazılır.
