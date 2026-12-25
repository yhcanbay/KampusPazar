---
id: D-027
baslik: Kurtarma oturumunu ve askı denetimini tanımla
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [FR-004, FR-005, FR-074, SEC-101, SCR-001, SCR-005, SCR-014, SCR-019, SCR-024, SCR-027, MOD-AUTH, MOD-CHAT, MOD-MODERATION]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 12 -> 13
  - docs/06-authentication-authorization.md: 3 -> 4
  - docs/04-database-design.md: 9 -> 10
  - docs/modules/auth.md: 1 -> 2
  - docs/modules/moderation.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-027 — Kurtarma oturumunu ve askı denetimini tanımla

## Bağlam

Kurtarma akışından sonra kayıtlı oturum ile normal giriş oturumu aynı görünüyordu. Askı kuralları backend reddini istemci oturumunun kapanmasıyla aynı ana bağlıyordu.

## Karar

Kodun doğrulanmasıyla açılan şifre sıfırlama oturumu Yeni şifre ekranına özeldir. Bu oturum cihazda kalıcı saklanmaz. Şifre kaydedilmeden uygulama yeniden açılırsa giriş ekranı açılır. Uygulamanın normal giriş oturumu korunur.

Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir. Denetim oturum açarken, uygulama öne gelince, sohbet kanalı yeniden bağlanırken ve Storage yetki hatasından sonra yapılır. İstemci bunun için oturumlu `public.check_session()` çağırır. Backend askıdaki hesabı `account_suspended` ile reddeder. Canlı mesaj ve dosya politikaları askıdaki hesaba erişim vermeyi de derhal durdurur. Yalnız bağlantı hatası oturumu kapatmaz.

## Etkiler

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [06-authentication-authorization.md](../06-authentication-authorization.md), [04-database-design.md](../04-database-design.md), [auth.md](../modules/auth.md), [moderation.md](../modules/moderation.md).
- Promptlar P-00, P-04, P-05, P-07, P-11, P-14, P-15, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
