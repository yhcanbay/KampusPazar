---
id: D-110
baslik: Hepsini okundu işaretlemek mesaj bildirimlerini de kapsar
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-13'ün okunması
etkilenen_idler: [FR-054, FR-070, SCR-022, MOD-NOTIFICATIONS, MOD-CHAT]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 30 -> 31
  - docs/03-technical-architecture.md: 22 -> 23
  - docs/05-ui-ux-guidelines.md: 67 -> 68
  - docs/modules/notifications.md: 2 -> 3
  - docs/modules/chat.md: 7 -> 8
yerine_gectigi: null
yerine_gecen: null
---

# D-110 — Hepsini okundu işaretlemek mesaj bildirimlerini de kapsar

## Bağlam

Bir kural bütün bildirimlerin tek işlemle okundu olacağını, öteki mesaj bildiriminin ancak sohbet okununca okundu olacağını söylüyordu. Liste açıkken gelen, kullanıcının henüz görmediği bildirimin ne olacağı da yazmıyordu.

## Önceki durum

İki kural çelişiyordu; işlemin sınırı yoktu.

## Karar

- "Hepsini okundu işaretle", listede görünen en yeni bildirime kadar bütün bildirimleri okundu yapar; `new_message` bildirimleri de dahildir.
- Sohbetlerin okuma sınırı ve Sohbet sekmesindeki okunmamış mesaj sayısı değişmez.
- Liste yüklendikten sonra gelen bildirim okunmamış kalır.

## Gerekçe

Kullanıcı zildeki sayıyı tek dokunuşla temizleyebilir. Okunmamış mesajlar yine Sohbet sekmesinde görünür, hiçbir mesaj gözden kaçmaz. Görülmemiş bir bildirimin okundu olması, sohbetteki okuma sınırıyla aynı nedenle önlenir.

## Değerlendirilen seçenekler

- **Mesaj bildirimlerini dışarıda bırakmak:** Düğmeye basıldığı hâlde zildeki sayı kalırdı.
- **Sohbetleri de okundu yapmak:** Kullanıcı görmediği mesajları okumuş sayılırdı.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-054, FR-070 (iş kuralları, AC5); [03-technical-architecture.md](../03-technical-architecture.md) → paylaşılan çağrılar; [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-022; [modules/notifications.md](../modules/notifications.md) → 5, 10; [modules/chat.md](../modules/chat.md) → 5.
- **Promptlar:** P-11 (9 → 10), P-13 (8 → 9).
- **Kod:** `notification_service.dart`, `notifications_screen.dart`. P-11'in kodu değişmez.
