---
id: D-064
baslik: Kayıt ve doğrulama kodu sık istenince bekleme metni gösterilir
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [FR-003, SCR-002, SCR-003]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 20 -> 21
  - docs/05-ui-ux-guidelines.md: 35 -> 36
  - docs/modules/auth.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-064 — Kayıt ve doğrulama kodu sık istenince bekleme metni gösterilir

## Bağlam

Supabase, son koddan sonra 60 saniye geçmeden gelen kayıt ve yeniden gönderme isteklerini `over_email_send_rate_limit` koduyla reddediyor. Saatlik e-posta sınırı dolunca da aynı kod geliyor ve yeni hesap oluşmuyor. İkisi de yerelde denendi.

## Önceki durum

Bu hatanın karşılığı yoktu; kullanıcı "Bir şeyler ters gitti. Tekrar dene." görürdü.

## Karar

Kayıtta ve E-postanı doğrula ekranındaki [Tekrar gönder]'de bu hata "Çok sık denedin. Biraz bekleyip tekrar dene." mesajıyla gösterilir. Form ve ekran olduğu gibi kalır.

## Gerekçe

Genel hata metni kullanıcıya beklemesi gerektiğini söylemez. Metin 60 saniyelik sınırda da saatlik sınırda da doğrudur.

## Değerlendirilen seçenekler

- **Genel hata metnini korumak:** Yeni metin gerekmez; kullanıcı hemen yeniden dener ve aynı hatayı alır.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-003 (iş kuralı, AC5). [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-002, SCR-003. [modules/auth.md](../modules/auth.md) → 8.
- **Promptlar:** P-05 (6 → 7). `02`, `05` ve `modules/auth` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
