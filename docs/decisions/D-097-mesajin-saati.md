---
id: D-097
baslik: Mesajın saatini sohbeti kilitleyen trigger verir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [DM-MESSAGES, FR-053, FR-054]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 29 -> 30
  - docs/modules/chat.md: 6 -> 7
yerine_gectigi: null
yerine_gecen: null
---

# D-097 — Mesajın saatini sohbeti kilitleyen trigger verir

## Bağlam

Mesajın saati, kaydedildiği an değil, işlemin başladığı andı. Aynı anda gelen iki mesajdan geç kaydedileni, daha önce okunmuş olandan eski bir saat alabilirdi. O mesaj okuma sınırının gerisinde kalır, okunmamış sayılmaz ve yeniden bağlanınca atlanırdı. Bir işlemde yazılan iki sistem mesajı da aynı saati alıyor, sıraları rastgele oluyordu.

## Önceki durum

`created_at`, tablonun varsayılan değeriydi (`now()`).

## Karar

Mesaj eklenmeden önce çalışan bir trigger sohbet satırını kilitler ve saati o anda verir. Saat, sohbetin son mesajından her zaman sonradır.

## Gerekçe

Aynı sohbetin mesajları tek sırada kaydedilir; saat sırası kaydedilme sırasıyla aynı olur. Okuma sınırı ve yeniden bağlanma bu sıraya dayanır.

## Değerlendirilen seçenekler

- **Ayrı bir sıra numarası sütunu:** Aynı sonucu verirdi; sayfalama, okuma sınırı ve ekrandaki saat için iki ayrı sıralama tutmak gerekirdi.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 6: trigger'lar; [modules/chat.md](../modules/chat.md) → 6.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `20261230000100_chat.sql`.
