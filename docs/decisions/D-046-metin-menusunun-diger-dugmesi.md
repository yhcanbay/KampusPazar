---
id: D-046
baslik: Metin menüsünde sığmayanları açan düğmenin adı "Diğer"dir
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-01
etkilenen_idler: [UX-011]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 28 -> 29
yerine_gectigi: null
yerine_gecen: null
---

# D-046 — Metin menüsünde sığmayanları açan düğmenin adı "Diğer"dir

## Bağlam

P-01 kodlanırken metin menüsü 360 ve 411 birim genişlikte ölçüldü. Beş düğme yan yana sığmıyor; kalanlar üç nokta düğmesinin arkasına geçiyor. Bu düğmenin ekran okuyucu adı İngilizce "More" kaldı.

## Önceki durum

UX-011'deki listede bu düğme yoktu.

## Karar

Metin menüsünde sığmayan düğmeleri açan üç nokta düğmesinin ekran okuyucu adı "Diğer"dir.

## Gerekçe

Uygulama yalnız Türkçedir (NFR-001) ve yalnız simgeden oluşan düğmenin ekran okuyucu adı bulunur (NFR-002). "Diğer", Flutter'ın Türkçe çevirisinde de bu düğmenin adıdır.

## Değerlendirilen seçenekler

- **"Daha fazla":** "More" sözünün düz çevirisi.
- **"Diğer" (seçilen):** Kısadır ve Android'de alışılmıştır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 3: UX-011 tablosu; [TODO.md](../TODO.md).
- **Promptlar:** P-01 (8 → 9). `05`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-01'in kodu ve testi aynı çalıştırmada düzeltildi; yeniden üretilecek kod yok.
