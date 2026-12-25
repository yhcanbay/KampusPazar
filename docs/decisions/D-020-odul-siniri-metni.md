---
id: D-020
baslik: Serinin tamamlandığı gün ödül sınırı metni seriden söz etmez
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [SCR-016, SCR-017]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 14 -> 15
yerine_gectigi: null
yerine_gecen: null
---

# D-020 — Serinin tamamlandığı gün ödül sınırı metni seriden söz etmez

## Bağlam

D-013 işlenirken görüldü: kazanma penceresinin sınır metni de seriden söz ediyor. Seri tamamlanınca sayaç sıfırlandığı için o gün "serin sürüyor" doğru değildir.

## Önceki durum

Günlük ödül sınırı dolduğunda her gün "Bugünün ödül sınırı doldu, ama serin sürüyor." yazıyordu.

## Karar

Serinin tamamlandığı gün, günlük ödül sınırı dolduysa kazanma penceresi "Bugünün ödül sınırı doldu." yazar. Kural, seriyi tamamlayan bulmacada da o gün sonra kazanılanlarda da geçerlidir. Diğer günlerde metin değişmez.

## Gerekçe

D-013 ile aynı: o gün süren bir seri yoktur. Başlangıç ayarlarında (günde üç bulmaca, sınır 3) bu durum oluşmaz; admin sınırı düşürürse oluşur.

## Değerlendirilen seçenekler

- **Metni her gün kısaltmak —** tek metin kalırdı; diğer günlerde kullanıcıya serisinin bozulmadığını söyleyen bilgi kaybolurdu.
- **Yalnız o gün kısaltmak —** seçildi.

## Etkiler

- **Dokümanlar:** `05` → Kazanma penceresi (SCR-016 ve SCR-017).
- **Promptlar:** P-12: rev 3 → 4. P-19 aynı pencereyi kullanır; gövdesi değişmedi.
- **Kod:** Henüz kod yok.
