---
id: D-096
baslik: Mesaj silinmeden önce onay sorulur
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [SCR-014]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 56 -> 57
yerine_gectigi: null
yerine_gecen: null
---

# D-096 — Mesaj silinmeden önce onay sorulur

## Bağlam

Kendi mesajına uzun basınca açılan pencerede bir açıklama ve [Sil] vardı. Geri alınamayan işlemlerin ortak onay biçiminde ise soru ve [Geri dön] de bulunur (UX-006).

## Önceki durum

Pencerede yalnız "Mesaj iki tarafta da silinir." ve [Sil] vardı.

## Karar

Kendi mesajına uzun basınca "Mesaj silinsin mi?" sorusu, altında "Mesaj iki tarafta da silinir.", [Geri dön] ve [Sil] açılır. Silinince ayrıca mesaj gösterilmez.

## Gerekçe

Bütün geri alınamayan işlemler aynı biçimde sorulur. Mesajın yerinde "Bu mesaj silindi" yazdığı için sonuç zaten görünür.

## Değerlendirilen seçenekler

- **Açıklama ve [Sil] ile bırakmak:** Vazgeçmenin yolu yalnız pencerenin dışına dokunmak olurdu.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-014.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `chat_screen.dart`.
