---
id: D-122
baslik: Açık sohbette engel, mesaj gelince ve uygulama öne gelince yeniden denetlenir
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-16'nın okunması
etkilenen_idler: [SCR-014, FR-052]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 79 -> 80
yerine_gectigi: null
yerine_gecen: null
---

# D-122 — Açık sohbette engel, mesaj gelince ve uygulama öne gelince yeniden denetlenir

## Bağlam

Engelin kalktığı karşı tarafa ayrıca bildirilmez. İki kişinin de sohbeti açıkken biri engeli kaldırıp mesaj yazarsa öteki yeni mesajı görür, ama altta "Bu sohbete mesaj yazılamıyor." yazmaya devam ederdi.

## Önceki durum

Denetim sohbet açılınca, başka ekrandan dönülünce ve mesaj gönderimi reddedilince yapılıyordu.

## Karar

- Engel, bunlara ek olarak uygulama öne gelince ve sohbet kapalıyken yeni mesaj ya da sistem kartı gelince yeniden denetlenir.
- Engel kalktıysa yazma alanı kendiliğinden açılır, sürüyorsa çubuk değişmez.

## Gerekçe

Yeni mesaj, engelin kalkmış olabileceğini gösterir. Sistem kartı engel sürerken de gelebildiği için sohbet doğrudan açılmaz, sunucuya sorulur. Ek abonelik ya da düzenli sorgu gerekmez.

## Değerlendirilen seçenekler

- **Yalnız sohbete yeniden girince denetlemek:** Yeni mesajın altında "mesaj yazılamıyor" yazması çelişkili görünürdü.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-014.
- **Promptlar:** P-11 (11 → 12), P-16 (5 → 6).
- **Kod:** `chat_screen.dart`.
