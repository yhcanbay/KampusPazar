---
id: D-086
baslik: Rezervasyon detayının adımları, açıklamaları ve düğmeleri
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-10'un okunması
etkilenen_idler: [SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 48 -> 49
yerine_gectigi: null
yerine_gecen: null
---

# D-086 — Rezervasyon detayının adımları, açıklamaları ve düğmeleri

## Bağlam

Rezervasyon detayında şunlar yazılı değildi: iş sürerken hangi adımların göründüğü, yardım edene kazancını söyleyen metnin hangi durumlarda çıktığı, bakiyesi yetmeyen istek sahibinin ilan satırı, itiraz nedeninin ekrandaki yeri ve tek başına duran düğmelerin görünümü.

## Önceki durum

Adımlarda yalnız "sıradakinde boş daire" yazıyordu. Kazanç metni "iş bitene kadar" gösteriliyordu; bu, itirazı da kapsıyordu. Diğerleri tanımlı değildi.

## Karar

- İş sürerken dört adımın hepsi görünür; gerçekleşmeyenlerin hepsinde boş daire vardır.
- "Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti)." metni yardım edene Yeni başvuru, Yanıt bekleniyor, Sürüyor ve Onay bekleniyor durumlarında gösterilir; itirazda gösterilmez. Durumun başka açıklaması varsa onun altında ayrı satırdadır.
- İstek sahibinin bakiyesi yetmiyorsa ilan satırında "Kabulden sonra bakiyen…" yerine yalnız "İstek" yazar. [Kabul et]'in pasif olma nedeni, düğmelerin üstünde hata simgesiyle `text.note` ve `color.error` ile yazar.
- "İtiraz nedeni" ve "Moderatörün gerekçesi" bölümleri başvuru notu ile Adımlar arasındadır.
- Yan yana iki düğmeden soldaki ikincil, sağdaki birincildir. Tek başına duran [Başvurudan vazgeç] ve [İtiraz et] ikincil, [Değerlendir] birincildir.

## Gerekçe

Kullanıcı işin kalan adımlarını baştan görür. İtirazın sonucuna moderatör karar verdiği için kazanç sözü verilmez. Eksi bakiye hiçbir yerde yazılmaz; pasif düğmenin nedeni başvuru penceresindekiyle aynı görünür.

## Değerlendirilen seçenekler

- **Yalnız sıradaki adımı göstermek:** Onaylı çizimde böyledir ve kısadır, ama işin kaç adımda biteceğini söylemez.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-012.
- **Promptlar:** P-10 (9 → 10).
- **Kod:** P-10 ile yazılır.
