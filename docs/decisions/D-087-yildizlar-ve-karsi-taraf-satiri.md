---
id: D-087
baslik: Değerlendirme yıldızları, karşı taraf satırı ve "Sıra sende" onaylı çizimdeki gibidir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-10'un okunması
etkilenen_idler: [SCR-011, SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 49 -> 50
yerine_gectigi: null
yerine_gecen: null
---

# D-087 — Değerlendirme yıldızları, karşı taraf satırı ve "Sıra sende" onaylı çizimdeki gibidir

## Bağlam

Onaylı ekran çizimlerinde olan üç görünüm ayrıntısı metne geçmemişti.

## Önceki durum

Değerlendirme penceresinde yalnız "5 yıldız", rezervasyon detayında yalnız "karşı taraf satırı" yazıyordu. "Sıra sende" bölümünde durum adının kalınlığı vardı, rengi yoktu.

## Karar

- Değerlendirme penceresinin yıldızları 38 birimlik ve `color.primary` rengindedir; ekran okuyucu adları "1 yıldız" … "5 yıldız"dır.
- Karşı taraf satırı, ilan detayındaki ilan sahibi satırıyla aynıdır.
- "Sıra sende" bölümünde durum adı `color.text` rengindedir.

## Gerekçe

Çizimler onaylıdır; metin onlarla aynı olur. Kişi satırı uygulamanın her yerinde aynı görünür.

## Değerlendirilen seçenekler

Başka seçenek değerlendirilmedi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-011, SCR-012.
- **Promptlar:** P-10 (9 → 10).
- **Kod:** P-10 ile yazılır.
