---
id: D-113
baslik: Şikâyet sayısının ve şikâyet edenin yazılışı
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-14'ün okunması
etkilenen_idler: [SCR-023, SCR-024]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 70 -> 71
yerine_gectigi: null
yerine_gecen: null
---

# D-113 — Şikâyet sayısının ve şikâyet edenin yazılışı

## Bağlam

Sekmelerdeki sayının liste boşken ve yüklenirken nasıl yazılacağı, şikâyet edenin tarihi ve nedenin önünde ad bulunup bulunmayacağı yazılı değildi.

## Önceki durum

Yalnız "Şikâyetler (3)" örneği ve "Can: Sınav sorusu satıyor." biçimi vardı.

## Karar

- Liste boşsa sekmede "Şikâyetler (0)" yazar; liste yüklenirken sayı yazılmaz.
- "Şikâyet eden" satırı "Can Demir · Bugün 12.10" biçimindedir.
- Ayrıntının önünde şikâyet edenin tam adı bulunur: "Can Demir: Sınav sorusu satıyor."
- Nedenin önüne ad yalnız birden çok şikâyet varsa yazılır.

## Gerekçe

Okunmamış sayı sıfır gibi gösterilmez. Tek şikâyette kimin yazdığı bir alt satırda zaten görünür.

## Değerlendirilen seçenekler

- **Boş listede sayıyı gizlemek:** Yüklenen listeyle boş liste aynı görünürdü.
- **Yalnız adın ilk sözcüğü:** Aynı adlı iki kişi ayrılmazdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-023, SCR-024.
- **Promptlar:** P-14 (9 → 10).
- **Kod:** `moderation_screen.dart`, `report_review_screen.dart`.
