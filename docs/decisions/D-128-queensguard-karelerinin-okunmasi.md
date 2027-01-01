---
id: D-128
baslik: Queensguard karesi ekran okuyucuda bölgesiyle okunur
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-19'un okunması
etkilenen_idler: [SCR-017]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 84 -> 85
yerine_gectigi: null
yerine_gecen: null
---

# D-128 — Queensguard karesi ekran okuyucuda bölgesiyle okunur

## Bağlam

Queensguard'ın bölgeleri düzensizdir ve her gün değişir. Sudoku'da kutu, satır ve sütundan anlaşılır; Queensguard'da karenin bölgesi yalnız renginden ve çizgilerinden bellidir.

## Önceki durum

Karenin konumuyla ve durumuyla okunacağı yalnız P-19'da yazıyordu: "3. satır, 5. sütun, taç". Bölge ve hatalı taç söylenmiyordu.

## Karar

Kare; konumu, bölgesi ve durumuyla okunur: "3. satır, 5. sütun, 2. bölge, taç". Durum "boş", "çarpı" ya da "taç"tır; kurala uymayan taca ", hatalı" eklenir. Bölgeler, etiketlerinin artan sırasıyla 1'den numaralanır.

## Gerekçe

Bölge söylenmezse oyun yalnız dinleyerek çözülemez. Hatalı taç yalnız renk ve çizgiyle belli olduğu için Sudoku'daki gibi ayrıca söylenir.

## Değerlendirilen seçenekler

- **Bölgeyi okumamak:** Daha kısa okunur, ama üç kuraldan biri dinleyen kişiye hiç ulaşmaz.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-017.
- **Promptlar:** P-19 (9 → 10).
- **Kod:** `queensguard_board_view.dart`.
