---
id: D-124
baslik: İstatistikler ekranında tutarların, denetim sonucunun ve yenilemenin görünümü
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-17'nin okunması
etkilenen_idler: [SCR-026]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 80 -> 81
yerine_gectigi: null
yerine_gecen: null
---

# D-124 — İstatistikler ekranında tutarların, denetim sonucunun ve yenilemenin görünümü

## Bağlam

Onaylanan çizimde tutarların ve denetim sonucunun rengi, kalınlığı ve simgesi vardı; dokümana yalnız yerleşimleri geçmişti.

## Önceki durum

Satırların ve "Krediler eşit" sonucunun yazı biçimi yazılı değildi. Ekranın yalnız açılınca ve yenile simgesiyle yenilendiği yazıyordu; ortak kural (UX-008) ise aşağı çekmeyi de sayar.

## Karar

- Satırda ad `text.body` `color.text-secondary`, tutar `text.section` `color.primary` ile yazar. Her satırın üstünde ve bölümün sonunda `color.divider` çizgi vardır.
- "Krediler eşit" `text.section` `color.primary` ile, daireli onay simgesiyle (`check_circle_outline`) yazar. Eşitlik bozuksa aynı biçimde, `error_outline` ve `color.error` ile.
- Ekran, içerik aşağı çekilince de yenilenir.

## Gerekçe

Tutarlar adlardan kolayca ayrılır. İki sonucun simgesi de dairelidir; birbirinin yerine geçer.

## Değerlendirilen seçenekler

- **Öteki bilgi satırları gibi siyah ve normal kalınlıkta yazmak:** İlan ve itiraz ayrıntısıyla aynı olurdu, ama sayılar daha az öne çıkardı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-026.
- **Promptlar:** P-17 (5 → 6).
- **Kod:** `stats_screen.dart`, `section_title.dart`.
