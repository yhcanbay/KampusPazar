---
id: D-076
baslik: Kabul edilen başvurudan vazgeçme denemesi durum değişikliği sayılır
tarih: 2026-12-29
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-29, P-08'in okunması
etkilenen_idler: [MOD-BOOKINGS, FR-041, SEC-003]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 26 -> 27
  - docs/06-authentication-authorization.md: 7 -> 8
  - docs/modules/bookings.md: 3 -> 4
yerine_gectigi: null
yerine_gecen: null
---

# D-076 — Kabul edilen başvurudan vazgeçme denemesi durum değişikliği sayılır

## Bağlam

Teklif ilanında başvuran [Başvurudan vazgeç]'e bastığı anda ilan sahibi başvuruyu kabul etmiş olabilir. P-08 kodlanmadan önce okunurken bu çağrının hangi kodla reddedileceğinin promptta yazmadığı, `06`'daki T16'nın ise `forbidden` beklediği görüldü.

## Önceki durum

T16, alıcının `accepted` rezervasyonu iptal denemesinde `forbidden` bekliyordu. Bu kod ekranda "Bir şeyler ters gitti. Tekrar dene." gösterir ve ekranı yenilemez. `cancel_booking` için ayrı bir hata tanımı yoktu.

## Karar

- `cancel_booking` başvuranı ve satıcıyı iptal edebilecek kişi sayar. Rezervasyon onun iptal edebileceği durumda değilse `state_changed` döner.
- Hiçbir durumda iptal edemeyen kişi (talep ilanının sahibi, taraf olmayan) `forbidden` alır.

## Gerekçe

Başvuran yetkisiz bir iş yapmıyor; kayıt işlem sırasında değişti. UX-007'nin "Bu arada durum değişti. Ekran yenilendi." metni doğru nedeni söyler ve ekran güncel hâline döner.

## Değerlendirilen seçenekler

- **`forbidden` kalması:** Kullanıcı genel bir hata görür, ekran eski kalır ve yeniden denemek işe yaramaz.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 4 (`cancel_booking`). [06-authentication-authorization.md](../06-authentication-authorization.md) → T16'nın beklenen sonucu. [modules/bookings.md](../modules/bookings.md) → 5.
- **Promptlar:** P-08 (8 → 9), P-20 (7 → 8). Öteki promptların gövdesi değişmedi; kaynak sürümleri güncellendi.
- **Kod:** P-08 ile yazılır.
