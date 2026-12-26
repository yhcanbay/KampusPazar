---
id: D-058
baslik: Emanetin görünürlüğü rezervasyon kuralına bakan yardımcıyla denetlenir
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-04 (2026-12-26)
etkilenen_idler: [DM-ESCROWS, SEC-030]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 22 -> 23
yerine_gectigi: null
yerine_gecen: null
---

# D-058 — Emanetin görünürlüğü rezervasyon kuralına bakan yardımcıyla denetlenir

## Bağlam

Emaneti, rezervasyonunu görebilen kişi okur. Politikaların başka tablonun RLS'sine takılan alt sorgu yazması yasaktır; P-04 çalıştırılırken emanetten rezervasyona bakan bir yardımcının tanımlanmadığı görüldü.

## Önceki durum

Emaneti kimin okuyacağı yazılıydı; politikanın bunu hangi fonksiyonla denetleyeceği yazmıyordu.

## Karar

`escrows` okuma politikası `private.can_see_booking(p_booking_id)` fonksiyonunu çağırır. Fonksiyon, `bookings` okuma politikasıyla aynı kurala bakar.

## Gerekçe

Kural iki tabloda aynı kalır; öteki politikalarla aynı yöntem kullanılır.

## Değerlendirilen seçenekler

- **Politikada `bookings` alt sorgusu:** Sonuç `bookings` politikasına bağlı olur; bu yöntem `escrows` için yasaktır.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-ESCROWS.
- **Promptlar:** P-04 (6 → 7). Öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-04'ün kodu karara uygundur.
