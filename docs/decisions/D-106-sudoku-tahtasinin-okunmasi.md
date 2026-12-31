---
id: D-106
baslik: Sudoku tahtası ekran okuyucuyla okunur, rakamları yazı boyutuyla büyümez
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [SCR-016]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 63 -> 64
yerine_gectigi: null
yerine_gecen: null
---

# D-106 — Sudoku tahtası ekran okuyucuyla okunur, rakamları yazı boyutuyla büyümez

## Bağlam

Queensguard karelerinin ekran okuyucudaki adı yazılıydı, Sudoku hücrelerininki değildi. Telefonun yazı boyutu büyütülünce tahtadaki rakamlar 35 dp'lik hücreye sığmaz.

## Önceki durum

İki konu da tanımlı değildi.

## Karar

- Hücre, konumu ve içeriğiyle okunur: "3. satır, 5. sütun, 7". Boşsa "boş", notluysa "notlar 1, 7" yazar; tekrar eden rakama ", hatalı" eklenir. Silme tuşunun adı "Sil"dir.
- Tahtadaki rakamlar ve notlar telefonun yazı boyutuyla büyümez; hücreyle orantılıdır. Ekranın öteki metinleri büyür.

## Gerekçe

Hatalı rakam yalnız renk ve alt çizgiyle belli olduğu için ekran okuyucuya ayrıca söylenir. Hücrenin boyutu ekran genişliğiyle sınırlıdır; büyüyen rakam kesilir ya da taşardı.

## Değerlendirilen seçenekler

- **Rakamları da büyütmek:** 9 × 9 tahta ekrana sığmaz, yatay kaydırma gerekirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-016.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `sudoku_board_view.dart`.
