---
id: D-012
baslik: Kabul et ve Tamamlandı düğmeleri onay sorar
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 9 -> 10
yerine_gectigi: null
yerine_gecen: null
---

# D-012 — Kabul et ve Tamamlandı düğmeleri onay sorar

## Bağlam

UX-006, geri alınamayan her işlemden önce onay ister. Rezervasyon detayındaki iki işlem bu kurala uymuyordu.

## Önceki durum

[Kabul et] ve [Tamamlandı] onay sormadan çalışıyordu; onay metinleri tanımlı değildi.

## Karar

İki düğme de UX-006 onayı sorar.

| Düğme | Onay sorusu |
|---|---|
| [Kabul et], istek ilanı | "Başvuru kabul edilsin mi? Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." |
| [Kabul et], teklif ilanı | "Başvuru kabul edilsin mi? 30 kredi iş bitene kadar emanette kalır." |
| [Tamamlandı] | "İşi tamamladığını bildiriyor musun? Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca hesabına geçer." |

Ana düğmenin adı, basılan düğmenin adıdır.

## Gerekçe

Kabulde kredi ayrılır ve diğer başvurular reddedilir; tamamlandı denince satıcı işi iptal edemez. İkisi de geri alınamaz. Metin, kullanıcıya neyin geri alınamadığını söyler.

## Değerlendirilen seçenekler

- **Sonucu söyleyen metin —** diğer onaylarla aynı üslupta; seçildi.
- **Sonuç ve 48 saat kuralı —** [Tamamlandı] sorusu otomatik tamamlanmayı da söylerdi.
- **Yalnız kısa soru —** en kısası; işlemin sonucunu söylemez.

## Etkiler

- **Dokümanlar:** `05` → SCR-012, onay soruları.
- **Promptlar:** P-10: rev 3 → 4.
- **Kod:** Henüz kod yok.
