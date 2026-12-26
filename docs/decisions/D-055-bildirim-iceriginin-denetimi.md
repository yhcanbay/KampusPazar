---
id: D-055
baslik: Bildirim içeriğini yazan fonksiyon doldurur
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-03 (2026-12-26)
etkilenen_idler: [DM-NOTIFICATIONS]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 20 -> 21
yerine_gectigi: null
yerine_gecen: null
---

# D-055 — Bildirim içeriğini yazan fonksiyon doldurur

## Bağlam

`notifications.payload` alanının içeriği bildirim türüne göre değişir. P-03 çalıştırılırken bu içeriğin ne kadarını tablo kısıtının denetleyeceği açık değildi.

## Önceki durum

İçeriğin türe göre hangi alanları taşıdığı yazılıydı; kimin denetlediği yazmıyordu.

## Karar

Tablo kısıtı yalnız `payload`'ın JSON nesnesi olduğunu denetler. Türün gerektirdiği alanları bildirimi yazan fonksiyon doldurur.

## Gerekçe

Bildirimi yalnız backend fonksiyonları yazar; istemciden gelen içerik yoktur. Alanlar, bildirimi yazan promptların testlerinde denetlenir.

## Değerlendirilen seçenekler

- **On üç türün alanlarını tablo kısıtında denetlemek:** Her yeni alan için kısıtı değiştirmek gerekir; istemciye karşı ek koruma sağlamaz.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-NOTIFICATIONS.
- **Promptlar:** P-03 (8 → 9). `04`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-03'ün kodu karara uygundur.
