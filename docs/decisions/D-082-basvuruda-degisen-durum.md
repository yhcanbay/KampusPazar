---
id: D-082
baslik: Başvuruda durum değişmişse bakiye de yenilenir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, SCR-007]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 44 -> 45
yerine_gectigi: null
yerine_gecen: null
---

# D-082 — Başvuruda durum değişmişse bakiye de yenilenir

## Bağlam

Başvuru kaydedilip yanıtı gelmeyebilir. Kullanıcı yeniden basınca `state_changed` döner, çünkü açık başvurusu vardır. Teklif ilanında kredi ilk başvuruda ayrılmıştır; ekran yalnız ilanı yenilerse eski bakiye görünür.

## Önceki durum

`state_changed` için yalnız UX-007 geçerliydi: ekran yenilenir. Bakiye yazmıyordu.

## Karar

Başvuruda `state_changed` gelince pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir; ekranla birlikte bakiye de yenilenir.

## Gerekçe

Kullanıcı başvurusunun kaydedildiğini ve kredisinin ayrıldığını hemen görür.

## Değerlendirilen seçenekler

- **Başvuruya işlem anahtarı eklemek:** Yeniden deneme başarı döner, ama P-08'in buluttaki fonksiyonu ve sözleşmesi değişir.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-007.
- **Promptlar:** P-09 (11 → 12).
- **Kod:** P-09 ile yazılır.
