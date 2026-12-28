---
id: D-063
baslik: Şifre kodu sınırı hesabın varlığını belli etmez
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [FR-005, SCR-004, SCR-005]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 19 -> 20
  - docs/05-ui-ux-guidelines.md: 34 -> 35
  - docs/modules/auth.md: 3 -> 4
yerine_gectigi: null
yerine_gecen: null
---

# D-063 — Şifre kodu sınırı hesabın varlığını belli etmez

## Bağlam

Şifre kodu 60 saniye dolmadan yeniden istenince Supabase yalnız kayıtlı e-postada `over_email_send_rate_limit` hatası veriyor; kayıtsız e-postada her istek başarılı dönüyor. Bu, yerelde denenerek görüldü.

## Önceki durum

FR-005 e-postanın hesabı olup olmadığının söylenmemesini istiyordu; bu hatanın nasıl gösterileceği yazılı değildi.

## Karar

Şifre kodu isteğinde bu hata kullanıcıya gösterilmez; ekran, kod gönderilmiş gibi davranır.

## Gerekçe

Hata gösterilirse adresin hesabı olduğu anlaşılır. Sınıra takılan istek önceki kodu geçersiz kılmaz; kullanıcı elindeki kodla işini bitirebilir (denendi).

## Değerlendirilen seçenekler

- **Hatayı göstermek:** FR-005'teki gizlilik kuralının değişmesini gerektirir.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-005 (iş kuralı, AC4). [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-004, SCR-005. [modules/auth.md](../modules/auth.md) → 8.
- **Promptlar:** P-05 (6 → 7). `02`, `05` ve `modules/auth` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
