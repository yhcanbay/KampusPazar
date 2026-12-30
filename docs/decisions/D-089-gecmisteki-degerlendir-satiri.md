---
id: D-089
baslik: Geçmiş'te "Değerlendir" yazan satır değerlendirme penceresini açar
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-10'un okunması
etkilenen_idler: [SCR-011, SCR-012]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 51 -> 52
yerine_gectigi: null
yerine_gecen: null
---

# D-089 — Geçmiş'te "Değerlendir" yazan satır değerlendirme penceresini açar

## Bağlam

Geçmiş listesinde değerlendirilmemiş işin durum adının yanında "Değerlendir" yazar. Rezervasyon detayı, değerlendirme penceresi açık olarak da açılabilir; ama bunu hangi satırın kullandığı yazılı değildi.

## Önceki durum

Bütün satırlar rezervasyon detayını açıyordu; "Değerlendir" yazan satırın farkı tanımlı değildi.

## Karar

"Değerlendir" yazan satıra dokununca rezervasyon detayı, değerlendirme penceresi açık olarak açılır. Diğer satırlar yalnız detayı açar.

## Gerekçe

Satırda yazan iş tek dokunuşla yapılır.

## Değerlendirilen seçenekler

- **Yalnız detayı açmak:** Bütün satırlar aynı davranır, ama kullanıcı [Değerlendir]'e bir kez daha basar.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-011.
- **Promptlar:** P-10 (9 → 10).
- **Kod:** P-10 ile yazılır.
