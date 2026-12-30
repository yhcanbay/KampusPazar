---
id: D-095
baslik: Canlı bağlantı en çok 5 saniye beklenir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [FR-053]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 26 -> 27
  - docs/modules/chat.md: 5 -> 6
yerine_gectigi: null
yerine_gecen: null
---

# D-095 — Canlı bağlantı en çok 5 saniye beklenir

## Bağlam

Sohbet açılırken önce canlı bağlantı kurulur, sonra mesajlar okunur. Bağlantı kurulamadığında ne olacağı yazmıyordu; ekran süresiz bekleyebilirdi.

## Önceki durum

Mesajlar bağlantı hazır olunca okunuyordu; bekleme süresi yoktu.

## Karar

Canlı bağlantı en çok 5 saniye beklenir. Kurulamazsa mesajlar yine gösterilir, kullanıcıya uyarı çıkmaz. Bağlantı gelince sohbet, yeniden bağlantıdaki gibi eşitlenir.

## Gerekçe

Kullanıcı eski mesajlarını canlı bağlantı olmadan da okuyabilir ve yazabilir. Bağlantı gelince aradaki mesajlar eksiksiz eklendiği için uyarı bir işe yaramazdı.

## Değerlendirilen seçenekler

- **Hata ekranı göstermek:** Mesajlar okunabildiği hâlde ekran kapanırdı.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-053; [modules/chat.md](../modules/chat.md) → 6.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `chat_messages.dart`.
