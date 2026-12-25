---
id: D-030
baslik: Sohbeti eksiksiz eşitle ve okuma sınırını koru
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [FR-053, FR-054, FR-070, DM-CONVERSATIONS, DM-MESSAGES, SCR-013, SCR-014, MOD-CHAT, MOD-NOTIFICATIONS]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 15 -> 16
  - docs/04-database-design.md: 12 -> 13
  - docs/modules/chat.md: 3 -> 4
  - docs/modules/notifications.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-030 — Sohbeti eksiksiz eşitle ve okuma sınırını koru

## Bağlam

Bağlantı aralığındaki son 30 mesajdan daha eski iletiler ve aynı zaman damgasında sayfaya düşen mesajlar gözden kaçabiliyordu.

## Karar

Sohbetlerde sıralama `(last_message_at, conversation_id)`, mesajlarda `(created_at, id)` ikilisiyle yapılır. Bir sayfa devam ederken ikilinin iki değeri de gönderilir. Mesajlar ekranda eski tarihten yeniye ilerler.

İlk yüklemede ve yeniden bağlanmada önce canlı abonelik kurulur, olaylar birleştirme için bekletilir. İlk açılışta en yeni 30 mesaj alınır. Yeniden bağlantıda son gösterilen mesajdan sonraki bütün mesajlar, 30'ar ve eskiden yeniye, arada boşluk kalmadan alınır. Sorgu ile canlı olaylar mesaj kimliğiyle birleştirilir. Senkronizasyon tamamlanmadan okuma sınırı ileri alınmaz.

Okuma sınırı katılımcının ekrana alınmış son mesajının `(created_at, id)` ikilisidir. Sınır yalnız ileri taşınır. Daha yeni alınmamış mesajlar okunmamış kalır. Sohbetin `new_message` bildirimi ancak karşı taraftan sınırın ötesinde okunmamış mesaj kalmayınca okundu olur.

## Etkiler

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [04-database-design.md](../04-database-design.md), [chat.md](../modules/chat.md), [notifications.md](../modules/notifications.md).
- Promptlar P-03, P-11, P-13, P-14.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
