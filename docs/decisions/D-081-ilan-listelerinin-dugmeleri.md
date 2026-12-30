---
id: D-081
baslik: İlan ver düğmesi iki ilan listesinde aynıdır
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, SCR-006, SCR-009]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 43 -> 44
yerine_gectigi: null
yerine_gecen: null
---

# D-081 — İlan ver düğmesi iki ilan listesinde aynıdır

## Bağlam

İlan ver düğmesinin yeri İlanlar ve İlanlarım ekranlarında farklı anlatılmıştı. İlanlarım'da kredinin "ortalı" durduğu yazıyordu; ortak liste bileşeni ve onaylanan çizim ise krediyi satırın üstüne hizalar. Filtre düğmesinin görünümü yazmıyordu.

## Önceki durum

İlanlar'da düğme sağ altta, İlanlarım'da "içerikten ayrı sabit eylem alanında" idi.

## Karar

İki ekranda da düğme sağ altta, içeriğin üstünde yüzer; `add` simgesi ve "İlan ver" yazısıyla ana düğme görünümündedir. Sağ ve alt kenara 16 birim uzaktır. Listenin sonunda 80 birim boşluk kalır. Kredi satırın üstüne hizalıdır. Filtre düğmesi ikincil düğme görünümünde, 48 × 48 birim karedir.

## Gerekçe

Onaylanan çizimler böyledir. Düğmenin yüksekliği (48) ile altındaki ve üstündeki 16 birimlik pay 80 birim eder; son satır düğmenin altında kalmaz.

## Değerlendirilen seçenekler

- **İki ekranda da listeden ayrı sabit alan:** Listeye kalan yükseklik azalır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-006, SCR-009.
- **Promptlar:** P-09 (11 → 12).
- **Kod:** P-09 ile yazılır.
