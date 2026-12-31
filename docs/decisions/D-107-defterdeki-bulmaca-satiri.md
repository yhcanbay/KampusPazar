---
id: D-107
baslik: Defter'deki bulmaca satırı günün gerçek durumunu söyler
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-13'ün okunması
etkilenen_idler: [SCR-028]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 64 -> 65
yerine_gectigi: null
yerine_gecen: null
---

# D-107 — Defter'deki bulmaca satırı günün gerçek durumunu söyler

## Bağlam

Defter'deki satırın metni yalnız olağan durum için yazılıydı. Ödül sınırı dolduğunda ve serinin tamamlandığı gün ne yazacağı belli değildi; bitiş cümlesinin satırın neresinde duracağı da yazmıyordu. Prompt satırın adını kalın başlık yazısıyla tarif ediyordu, onaylı çizim ise normal yazıyla ve sağında okla.

## Önceki durum

Ad her zaman kredi tutarını, alt satır seri cümlesini gösterirdi; "Bugünkü bulmacaları bitirdin." cümlesinin yeri belirsizdi.

## Karar

- Yeni kredi kazanılamayacaksa (`game_reward` 0, bugünün ödül sınırı dolmuş ya da günün bütün bulmacaları çözülmüş) satırın adı yalnız "Günün bulmacası"dır.
- Bütün bulmacalar çözüldüyse alt satır "Bugünkü bulmacaları bitirdin." olur. Seri bugün tamamlandıysa ve çözülmemiş bulmaca varsa "Serini tamamladın. Yarın yeni bir seriye başlayabilirsin." yazar.
- Satır her durumda Oyunlar ekranını açar.
- Ad `text.body` `color.note`'tur; satırın sağında aynı renkte ok bulunur.

## Gerekçe

Oyunlar ekranındaki kurallarla (D-101, D-102) aynıdır; iki ekran birbiriyle çelişmez. Görünüm onaylı çizimdendir.

## Değerlendirilen seçenekler

- **Serinin tamamlandığı gün olağan cümleyi yazmak:** Bonusu yeni kazanan kullanıcıya "7 gün üst üste oyna" denirdi.
- **Bitince satırı gizlemek:** Kullanıcı Oyunlar ekranına ve serisine ulaşamazdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-028.
- **Promptlar:** P-13 (8 → 9).
- **Kod:** `home_screen.dart`.
