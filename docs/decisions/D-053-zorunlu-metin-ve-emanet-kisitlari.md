---
id: D-053
baslik: Zorunlu metin ve emanet kısıtları
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: P-03 incelemesi 2026-12-26
etkilenen_idler: [DM-ESCROWS, DM-LISTINGS, DM-REPORTS]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 18 -> 19
yerine_gectigi: null
yerine_gecen: null
---

# D-053 — Zorunlu metin ve emanet kısıtları

## Bağlam

P-03 incelenirken üç alan kuralının hangi durumda ne istediği açık değildi.

## Önceki durum

- Zorunlu metnin yalnız boşluktan oluşup oluşamayacağı yazmıyordu.
- `escrows.fee_amount` için yalnız `released` ve `refunded` durumları yazılıydı.
- `resolution_note` "itirazda zorunlu" idi; emanet satırı itirazı kendi başına bilmez.

## Karar

- Zorunlu metin ve koşulu gerçekleşen koşullu metin, kırpılınca en az 1 karakterdir.
- `fee_amount` yalnız `released` iken doludur; `held` ve `refunded` iken boştur.
- `resolved_by` doluysa `resolution_note` da doludur.

Üçü de tablo kısıtıdır.

## Gerekçe

Kurallar yalnız kendi satırına bakar ve hatalı kaydı veritabanında durdurur. P-08'deki aktarım, iade ve itiraz akışlarıyla uyumludur.

## Değerlendirilen seçenekler

- **Yalnız fonksiyonlarda denetlemek:** Doğrudan eklenen ilan ve şikâyet satırlarını kapsamaz.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-ESCROWS, 3. Ortak kurallar. [TODO.md](../TODO.md).
- **Promptlar:** P-03 (7 → 8). `04`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** yok; P-03 daha kodlanmadı.
