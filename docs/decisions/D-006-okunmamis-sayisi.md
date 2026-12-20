---
id: D-006
baslik: Sohbet sekmesinde okunmamış mesaj sayısı
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [FR-054, CMP-BADGE, CMP-BOTTOM-NAV, SCR-013]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 3 -> 4
  - docs/04-database-design.md: 2 -> 3
  - docs/05-ui-ux-guidelines.md: 6 -> 7
  - docs/modules/chat.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-006 — Sohbet sekmesinde okunmamış mesaj sayısı

## Bağlam

Mimari, okunmamış mesaj sayısını ortak bilgi sayıyordu; ama alt menüde gösterilip gösterilmediği yazılı değildi.

## Önceki durum

Sayı yalnız sohbet listesinde, sohbet başına gösteriliyordu.

## Karar

Sohbet sekmesinin simgesinde toplam okunmamış mesaj sayısı görünür. Sayı rozetlerinin görünümü tek bileşendir (CMP-BADGE). Sohbet listesini ve toplam sayıyı iki fonksiyon döner.

## Gerekçe

Kullanıcı yeni mesajı, Sohbet sekmesini açmadan fark eder.

## Değerlendirilen seçenekler

- **Yalnız listede göstermek —** yeni mesaj kolay gözden kaçar.
- **Sekmede de göstermek —** seçildi.

## Etkiler

- **Dokümanlar:** `02` FR-054 · `04` → 4 (`get_conversations`, `get_unread_message_count`) · `05` CMP-BADGE, CMP-BOTTOM-NAV, SCR-013 · `modules/chat` 5 ve 6.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
