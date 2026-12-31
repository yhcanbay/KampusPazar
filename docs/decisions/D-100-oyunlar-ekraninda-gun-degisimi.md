---
id: D-100
baslik: Oyunlar ekranı gün değişince yenilenir, etkin oyun yoksa bunu söyler
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-060, SCR-015]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 57 -> 58
yerine_gectigi: null
yerine_gecen: null
---

# D-100 — Oyunlar ekranı gün değişince yenilenir, etkin oyun yoksa bunu söyler

## Bağlam

Oyunlar ekranı gece yarısından önce açılıp sonra kullanılabilir. Etkin oyunun hiç olmadığı görünüm de kabul listesinde vardı, ama metni yoktu.

## Önceki durum

Gün değişince ekrandaki satırın ne açacağı ve etkin oyun yokken ne yazacağı tanımlı değildi.

## Karar

- Satıra dokunulduğunda Türkiye'de gün değişmişse bulmaca açılmaz; ekran yeni günün bulmacalarıyla yenilenir.
- Etkin oyun yoksa satırların yerinde "Şu an oynanacak bulmaca yok." yazar; seri bölümü ve yenilenme metni kalır.

## Gerekçe

Süresi dolmuş bulmacayı çözen kullanıcının emeği boşa gider; bunu baştan önlemek, sonunda reddetmekten iyidir.

## Değerlendirilen seçenekler

- **Eski bulmacayı açıp göndermede reddetmek:** Kullanıcı sonucu ancak bulmacayı çözünce öğrenirdi.
- **Gece yarısında ekranı kendiliğinden yenilemek:** Bir zamanlayıcı gerektirir; dokunma anındaki denetim aynı sonucu verir.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-015.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `games_screen.dart`.
