---
id: D-088
baslik: Rezervasyon işleminde durum değişmişse pencere kapanır, bakiye de yenilenir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-10'un okunması
etkilenen_idler: [SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 50 -> 51
yerine_gectigi: null
yerine_gecen: null
---

# D-088 — Rezervasyon işleminde durum değişmişse pencere kapanır, bakiye de yenilenir

## Bağlam

Rezervasyon detayındaki bir işlem, karşı tarafın ya da sistemin yaptığı bir değişikliğe denk gelebilir. Vazgeçilmek istenen başvuru o sırada reddedildiyse kredi iade edilmiştir; ekran yalnız rezervasyonu yenilerse eski bakiye görünür.

## Önceki durum

Yalnız UX-007 geçerliydi: ekran yenilenir. Açık pencerenin kapanıp kapanmadığı ve bakiye yazmıyordu.

## Karar

Rezervasyon işleminde `state_changed`, değerlendirmede `alreadyExists` gelince açık pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir; ekranla birlikte bakiye de yenilenir.

## Gerekçe

İlan başvurusundaki kuralın (D-082) aynısıdır. Değişen kayıtta pencerenin açık kalmasının anlamı yoktur.

## Değerlendirilen seçenekler

Başka seçenek değerlendirilmedi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-012.
- **Promptlar:** P-10 (9 → 10).
- **Kod:** P-10 ile yazılır.
