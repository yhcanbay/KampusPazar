---
id: D-062
baslik: Doğrulanan hesapta son kayıt formu geçerlidir
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [FR-001, SCR-003]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 18 -> 19
  - docs/05-ui-ux-guidelines.md: 33 -> 34
  - docs/06-authentication-authorization.md: 5 -> 6
  - docs/modules/auth.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-062 — Doğrulanan hesapta son kayıt formu geçerlidir

## Bağlam

P-05 incelenirken Supabase Auth 2.200.0 yerelde denendi. Doğrulanmamış bir e-postayla yeniden kayıt olununca Supabase ilk formun şifresini ve bilgilerini saklıyor, ikinci formu sessizce yok sayıyor. Kod girilince hesap ilk formun şifresiyle açılıyor.

## Önceki durum

Doğrulanmamış e-postayla yeniden kayıtta hangi bilgilerin geçerli olduğu yazılı değildi.

## Karar

Kod kabul edilince hesabın şifresi, ad soyadı, bölümü ve sınıfı, kodun yazıldığı telefonda son gönderilen kayıt formundaki gibi olur. Uygulama bu bilgileri kod kabul edildikten hemen sonra, kabuk açılmadan yazar.

Bilinen sınır: bilgiler yazılmadan ekrandan çıkılır ya da uygulama kapanırsa hesap ilk formun bilgileriyle kalır ve giriş ekranı açılır. Kullanıcı "Şifremi unuttum" ile yeni şifre belirler.

## Gerekçe

Kullanıcı düzelttiği şifreyle giriş yapabilmelidir. Ayrıca başkasının e-postasıyla önceden kayıt açan biri, adresin sahibi kodu girdikten sonra kendi şifresiyle hesaba girememelidir.

## Değerlendirilen seçenekler

- **Yalnız şifreyi yenilemek:** Açığı kapatır; düzeltilen ad, bölüm ve sınıf kaybolur.
- **İlk formu geçerli saymak:** Ek iş yoktur; düzeltilen şifre çalışmaz ve açık kalır.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-001 (iş kuralı, AC6). [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-003. [06-authentication-authorization.md](../06-authentication-authorization.md) → 1. Kimlik doğrulama. [modules/auth.md](../modules/auth.md) → 4, 5, 10.
- **Promptlar:** P-05 (6 → 7). `02`, `05`, `06` ve `modules/auth` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
