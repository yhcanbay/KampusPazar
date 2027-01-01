---
id: D-121
baslik: Engel metni ile engeli kaldırma düğmesi yan yana
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-16'nın okunması
etkilenen_idler: [SCR-014]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 78 -> 79
yerine_gectigi: null
yerine_gecen: null
---

# D-121 — Engel metni ile engeli kaldırma düğmesi yan yana

## Bağlam

Engeli koyan kişi sohbette yazma alanının yerinde hem engel metnini hem [Engeli kaldır] düğmesini görür. 360 birim genişlikte ikisi tek satıra sığmaz: metin 212 birim yer ister, düğmeden 197 birim kalır.

## Önceki durum

Düğmenin varlığı yazıyordu; türü ve metne göre yeri yazılı değildi.

## Karar

- Metin solda, ikincil [Engeli kaldır] düğmesi sağdadır. Araları `space.sm`, ikisi dikey ortalıdır.
- Sığmayan metin alt satıra geçer; düğme daralmaz.

## Gerekçe

Çubuk alçak kalır, mesajlara daha çok yer kalır. Düğme, yazma çubuğundaki gönder simgesiyle aynı yanda durur.

## Değerlendirilen seçenekler

- **Düğmeyi metnin altına koymak:** Metin tek satırda kalırdı, ama çubuk yükselir ve mesajların yerini daraltırdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-014.
- **Promptlar:** P-11 (11 → 12), P-16 (5 → 6).
- **Kod:** `chat_bar.dart`, `chat_screen.dart`.
