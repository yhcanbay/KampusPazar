---
id: D-016
baslik: İtirazı taraf olmayan moderatör ya da admin çözer
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [DM-BOOKINGS, MOD-BOOKINGS]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 3 -> 4
  - docs/modules/bookings.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-016 — İtirazı taraf olmayan moderatör ya da admin çözer

## Bağlam

Yetki matrisi (SEC-004) itiraz çözmeyi admine de verir; veritabanı dokümanı ve rezervasyon modülü yalnız moderatörü sayıyordu.

## Önceki durum

`resolve_dispute` satırında "taraf olmayan moderatör" yazıyordu.

## Karar

`resolve_dispute` fonksiyonunu taraf olmayan moderatör ya da admin çağırır. Taraf olan admin de kendi itirazını çözemez (FR-044).

## Gerekçe

Yetkinin tanımı SEC-004'tür; diğer dokümanlar onunla aynı olmalıdır.

## Değerlendirilen seçenekler

- **Yetkiyi yalnız moderatöre bırakmak —** SEC-004 ve FR-044 ile çelişirdi.
- **SEC-004'e uymak —** seçildi.

## Etkiler

- **Dokümanlar:** `04` → DM-BOOKINGS durum tablosu, 4 (fonksiyonlar) · `modules/bookings` → 4, İtiraz.
- **Promptlar:** P-03: rev 1 → 2. P-08'de doğru yazıyordu.
- **Kod:** Henüz kod yok.
