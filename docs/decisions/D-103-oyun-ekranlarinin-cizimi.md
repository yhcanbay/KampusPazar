---
id: D-103
baslik: Oyun ekranlarının ölçüleri onaylı çizimdeki gibidir
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [SCR-015, SCR-016, SCR-017]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 60 -> 61
yerine_gectigi: null
yerine_gecen: null
---

# D-103 — Oyun ekranlarının ölçüleri onaylı çizimdeki gibidir

## Bağlam

Seri kareleri aynı bölümde hem bitişik hem 4 dp aralıklı, kredi hem oyun adının altında hem satırın sağında tanımlıydı. Satır simgesinin, tuşların ve kazanma penceresinin görünümü ise yalnız çizimde vardı.

## Önceki durum

İki tarif birbiriyle çelişiyordu; öteki ayrıntılar yazmıyordu.

## Karar

- Seri kareleri bitişiktir; ortak kenarları üst üste biner.
- Kredi yalnız oyun adının altındaki satırdadır. Satırın sağında ok, çözülen bulmacada `check_circle` simgesi bulunur; bulmacası olmayan satırın sağı boştur.
- Satır simgesi 44 × 44 kutudadır. Tuşlar 48 yüksek, beyaz zeminli ve ince çerçevelidir.
- Kazanma penceresinde kredi dairesi solda, metinler sağındadır.

## Gerekçe

Çizim onaylıdır; iki uygulama aynı görünümü üretebilsin diye çizimdeki ayrıntılar yazılır.

## Değerlendirilen seçenekler

- **Kareleri aralıklı çizmek:** Yedi kare 360 dp'de yine sığar, ama kareli defterin görünümünden uzaklaşır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-015, SCR-016, kazanma penceresi.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `games_screen.dart`, `sudoku_screen.dart`, `win_sheet.dart`.
