---
id: D-118
baslik: Admin hesabının rolü uygulamadan değişmez
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-15'in okunması
etkilenen_idler: [FR-080, SEC-009, SCR-027, MOD-ADMIN]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 31 -> 32
  - docs/05-ui-ux-guidelines.md: 75 -> 76
  - docs/06-authentication-authorization.md: 8 -> 9
  - docs/modules/admin.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-118 — Admin hesabının rolü uygulamadan değişmez

## Bağlam

Admin, listede başka bir admin hesabını da açabilir. Bu hesapta moderatör rolü düğmesinin bulunup bulunmayacağı yazılı değildi.

## Önceki durum

Admin hesabında yalnız askı düğmesi gizleniyordu. Rol verme için yalnız "kendisi dışında" yazıyordu.

## Karar

- Admin hesabında rol düğmesi görünmez; yalnız [Kredi düzelt] kalır.
- Veritabanı fonksiyonu admin hesabının rolünü değiştirmeyi reddeder.

## Gerekçe

Admin, moderatörün bütün yetkilerine zaten sahiptir. Askıdaki kuralla da aynıdır: admin hesabı uygulamadan yönetilmez.

## Değerlendirilen seçenekler

- **Düğmeyi göstermek:** Admin hesabına, yetkisini değiştirmeyen ikinci bir rol eklenirdi.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-080 · [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-027 · [06-authentication-authorization.md](../06-authentication-authorization.md) → 3: SEC-009 · [modules/admin.md](../modules/admin.md) → 5, 7.
- **Promptlar:** P-15 (8 → 9).
- **Kod:** `20261231000200_users.sql`, `user_sheet.dart`.
