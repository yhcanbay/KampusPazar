---
id: D-101
baslik: Oyunlar ekranı serinin tamamlandığı günü gösterir
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-064, SCR-015]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 58 -> 59
yerine_gectigi: null
yerine_gecen: null
---

# D-101 — Oyunlar ekranı serinin tamamlandığı günü gösterir

## Bağlam

Seri tamamlanınca sayaç sıfırlanır. 50 krediyi az önce kazanan kullanıcı Oyunlar ekranına dönünce "Serin yok" yazısını görürdü.

## Önceki durum

Yalnız seri süren ve seri olmayan görünümler yazılıydı.

## Karar

Serinin tamamlandığı gün boyunca başlık "Serini tamamladın", açıklama "Yarın yeni bir seriye başlayabilirsin." olur ve bütün kareler dolu görünür. Ertesi gün "Serin yok" görünümüne dönülür.

## Gerekçe

Kullanıcı başarısını görür; sayacın neden baştan başlayacağını da öğrenir. Bilgi profildeki iki alandan çıkar (`current_streak` 0, `last_play_date` bugün), yeni veri gerekmez.

## Değerlendirilen seçenekler

- **"Serin yok" yazmak:** Bonusu yeni kazanan kullanıcıya serisini kaybetmiş gibi görünürdü.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-015.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `games_screen.dart`.
