---
id: D-092
baslik: Gönderilen mesajın durumu balonda yazar
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [SCR-014]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 54 -> 55
yerine_gectigi: null
yerine_gecen: null
---

# D-092 — Gönderilen mesajın durumu balonda yazar

## Bağlam

Gönderilen mesaj sunucunun yanıtını beklemeden listede görünür. Bu sırada saatin yerinde ne yazdığı, gönderilemeyen mesajın rengi ve sohbetten çıkınca ne olduğu belli değildi.

## Önceki durum

Yalnız gönderilemeyen mesajın altındaki "Gönderilemedi. Tekrar dene" metni yazıyordu.

## Karar

Mesaj gönderilirken saatin yerinde "Gönderiliyor" yazar. Gönderilemeyen mesajın altında, hata simgesi ve hata rengiyle "Gönderilemedi. Tekrar dene" yazar. Gönderilemeyen mesaj telefonda saklanmaz; sohbetten çıkınca kaybolur.

## Gerekçe

Kullanıcı mesajın gidip gitmediğini mesajın üstünde görür. Mesajı telefonda saklamak, mesaj metnini cihazda tutmayı ve sonradan göndermeyi gerektirirdi; uygulama çevrimdışı çalışmaz (NFR-003).

## Değerlendirilen seçenekler

- **Telefonda saklayıp sonra göndermek:** NFR-003'e aykırıdır ve eski bir mesajın beklenmedik anda gitmesine yol açabilirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-014.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `message_bubble.dart`, `chat_screen.dart`.
