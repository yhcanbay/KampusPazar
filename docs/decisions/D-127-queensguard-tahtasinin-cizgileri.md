---
id: D-127
baslik: Queensguard'da en koyu bölgenin çizgileri beyazdır, hatalı tacın altı çizilir
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-19'un okunması
etkilenen_idler: [SCR-017]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 83 -> 84
yerine_gectigi: null
yerine_gecen: null
---

# D-127 — Queensguard'da en koyu bölgenin çizgileri beyazdır, hatalı tacın altı çizilir

## Bağlam

Hücreler arasındaki ince çizgi `color.divider` rengindedir. Bölge zeminlerinin en koyusu da aynı renktir; o bölgede kareler birbirinden ayırt edilemez. 19 Aralık 2026 – 1 Ocak 2027 arasındaki 14 bulmacanın 10'unda böyle bir bölge vardır.

## Önceki durum

Bütün hücre çizgileri `color.divider` rengindeydi. Hatalı tacın altının çizildiği yazıyordu; çizginin yeri ve kalınlığı yazılı değildi.

## Karar

- `color.divider` zeminli bölgenin içindeki hücre çizgileri `color.surface` rengindedir. Öteki bölgelerde çizgi `color.divider` kalır; tonlar ve sıraları değişmez.
- Hatalı tacın çizgisi tacın hemen altındadır: taç genişliğinde, tacın 2 birim altında, 2 birim kalınlığında, `color.note` renginde.

## Gerekçe

Beyaz çizgi en koyu zeminde, öteki çizgilerin beyaz zeminde göründüğü kadar belirgindir ve yeni renk gerektirmez. Tacın altındaki çizgi, Sudoku'da hatalı rakamın altındaki çizgiye benzer ve bölge sınırına değmez.

## Değerlendirilen seçenekler

- **Çizgiyi çizimdeki gibi bırakmak:** Koyu bölgede dokunulacak kare göz kararı bulunurdu.
- **Hatalı tacın çizgisini karenin alt kenarına koymak:** Bölge sınırının mavi çizgisine yapışırdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-017.
- **Promptlar:** P-19 (9 → 10).
- **Kod:** `queensguard_board_view.dart`, `crown_icon.dart`.
