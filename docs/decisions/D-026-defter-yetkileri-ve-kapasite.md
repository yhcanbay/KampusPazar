---
id: D-026
baslik: Kredi yazma izinlerini ve kapasite düzenlemesini sınırla
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [FR-021, FR-022, FR-031, SEC-007, SEC-100, DM-LISTINGS, DM-POINT-LEDGER, SCR-008, MOD-LISTINGS, MOD-BOOKINGS, MOD-ECONOMY]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 11 -> 12
  - docs/04-database-design.md: 8 -> 9
  - docs/06-authentication-authorization.md: 2 -> 3
  - docs/05-ui-ux-guidelines.md: 19 -> 20
  - docs/modules/listings.md: 2 -> 3
  - docs/modules/bookings.md: 2 -> 3
  - docs/modules/economy.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-026 — Kredi yazma izinlerini ve kapasite düzenlemesini sınırla

## Bağlam

Lint, doğrudan tablo izinlerinin değişmez defter ve ilan kapasitesi kurallarının bütün yollarını kapsamadığını gösterdi.

## Karar

Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.

Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur. İlan formu alanın altında "Kontenjan, süren iş sayısından az olamaz." gösterir.

## Etkiler

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [04-database-design.md](../04-database-design.md), [06-authentication-authorization.md](../06-authentication-authorization.md), [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md), [listings.md](../modules/listings.md), [bookings.md](../modules/bookings.md), [economy.md](../modules/economy.md).
- Promptlar P-03, P-04, P-06, P-08, P-09, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
