---
id: D-077
baslik: Otomatik tamamlamada hata alan iş ötekileri durdurmaz
tarih: 2026-12-29
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-29, P-08'in okunması
etkilenen_idler: [MOD-BOOKINGS, FR-043]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 22 -> 23
  - docs/modules/bookings.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-077 — Otomatik tamamlamada hata alan iş ötekileri durdurmaz

## Bağlam

Otomatik tamamlama, süresi dolan bütün işleri tek çalışmada tamamlar. Aktarım, satıcının bakiyesi üst sınırı aşarsa `credit_limit_exceeded` ile reddedilir. Bu durumda görevin geri kalanına ne olacağı yazılı değildi.

## Önceki durum

Tanımlı değildi. Bütün işler tek işlemde yürüseydi tek hatalı iş, herkesin otomatik tamamlanmasını her saat yeniden durdururdu.

## Karar

Her iş kendi başına tamamlanır. Hata alan iş `delivered` kalır, kredisi emanette durur ve sonraki çalışmada yeniden denenir; öteki işler tamamlanır. Hata veritabanı günlüğüne yazılır.

## Gerekçe

Bir hesaptaki sorun ötekileri etkilemez. İş ve emaneti tutarlı kalır; alıcı bu arada onaylayabilir ya da itiraz edebilir.

## Değerlendirilen seçenekler

- **Bütün çalışmanın geri alınması:** Sorun elle çözülene kadar kimsenin işi kendiliğinden tamamlanmaz.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-043 (kural ve AC4). [modules/bookings.md](../modules/bookings.md) → 6.
- **Promptlar:** P-08 (8 → 9). Öteki promptların gövdesi değişmedi; kaynak sürümleri güncellendi.
- **Kod:** P-08 ile yazılır.
