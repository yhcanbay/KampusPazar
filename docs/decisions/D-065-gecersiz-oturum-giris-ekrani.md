---
id: D-065
baslik: Sunucuda geçersiz olan oturum giriş ekranına döner
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [FR-004, SCR-001]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 21 -> 22
  - docs/05-ui-ux-guidelines.md: 36 -> 37
  - docs/06-authentication-authorization.md: 6 -> 7
  - docs/modules/auth.md: 5 -> 6
yerine_gectigi: null
yerine_gecen: null
---

# D-065 — Sunucuda geçersiz olan oturum giriş ekranına döner

## Bağlam

Kullanıcı şifresini başka bir telefonda değiştirince bu telefondaki oturum yenilenemiyor ve Supabase istemcisi oturumu kendisi kapatıyor. Yenilemenin reddedildiği yerelde denendi.

## Önceki durum

Oturumun çıkış ve askı dışında bir nedenle kapanması tanımlı değildi.

## Karar

Oturum sunucuda geçersiz olduğu için kapanırsa giriş ekranı açılır ve düğmenin üstünde, askı metninin yerinde "Oturumun kapandı. Yeniden giriş yap." yazar. Uygulama bunu Supabase oturumu yenileyemediğinde öğrenir. Bağlantı hatası oturumu kapatmaz.

## Gerekçe

Kullanıcı neden giriş ekranına döndüğünü anlamalıdır.

## Değerlendirilen seçenekler

- **Metin göstermeden giriş ekranını açmak:** Kullanıcı nedenini bilemez.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-004 (iş kuralı, AC3). [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-001. [06-authentication-authorization.md](../06-authentication-authorization.md) → 1. Kimlik doğrulama. [modules/auth.md](../modules/auth.md) → 5, 8.
- **Promptlar:** P-05 (6 → 7). `02`, `05`, `06` ve `modules/auth` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
