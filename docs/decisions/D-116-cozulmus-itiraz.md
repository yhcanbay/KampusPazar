---
id: D-116
baslik: Bu arada çözülen itirazda listeye dönülür
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-14'ün okunması
etkilenen_idler: [SCR-024]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 73 -> 74
yerine_gectigi: null
yerine_gecen: null
---

# D-116 — Bu arada çözülen itirazda listeye dönülür

## Bağlam

İncelenen itirazı aynı anda başka bir moderatör çözebilir. Kararı kaydederken ya da ekran okunurken bunun nasıl bildirileceği dokümanda yazılı değildi.

## Önceki durum

Yalnız karar kaydedildiğindeki davranış yazıyordu.

## Karar

İtiraz bu arada çözüldüyse Şikâyetler ve itirazlar ekranına dönülür ve "Bu arada durum değişti. Ekran yenilendi." gösterilir.

## Gerekçe

Çözülmüş itirazda verilecek karar yoktur; liste güncel kayıtları gösterir. Kapanmış şikâyette de aynı yol izlenir.

## Değerlendirilen seçenekler

- **İnceleme ekranında kalmak:** Yapılacak bir şey kalmadan boş bir ekran görünürdü.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-024.
- **Promptlar:** P-14 (9 → 10).
- **Kod:** `dispute_review_screen.dart`, `report_review_screen.dart`.
