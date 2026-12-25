---
id: D-013
baslik: Serinin tamamlandığı gün sonraki bulmacada seri cümlesi yazmaz
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [SCR-016, SCR-017]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 10 -> 11
yerine_gectigi: null
yerine_gecen: null
---

# D-013 — Serinin tamamlandığı gün sonraki bulmacada seri cümlesi yazmaz

## Bağlam

Seri tamamlanınca sayaç sıfırlanır (FR-064). Aynı gün kazanılan sonraki bulmaca seriyi artırmadığı için kazanma penceresi "Serin 0 gün." yazacaktı.

## Önceki durum

Kazanma penceresinin bu durumdaki metni tanımlı değildi.

## Karar

Serinin tamamlandığı gün kazanılan sonraki bulmacalarda kazanma penceresi seri cümlesi göstermez. Ödül satırı olağan biçimde yazılır.

## Gerekçe

Yeni seri ertesi gün başlar; o gün söylenecek doğru bir seri bilgisi yoktur.

## Değerlendirilen seçenekler

- **Olağan cümleyi yazmak —** az önce serisini tamamlayan kullanıcıya "0 gün" der.
- **Cümleyi göstermemek —** seçildi.

## Etkiler

- **Dokümanlar:** `05` → Kazanma penceresi (SCR-016 ve SCR-017).
- **Promptlar:** P-12: rev 2 → 3. P-19 aynı pencereyi kullanır; gövdesi değişmedi.
- **Kod:** Henüz kod yok.
