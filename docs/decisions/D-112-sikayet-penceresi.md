---
id: D-112
baslik: Şikâyet penceresinin açılışı ve ayrıntı alanı
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-14'ün okunması
etkilenen_idler: [SCR-007, SCR-014, SCR-018]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 69 -> 70
yerine_gectigi: null
yerine_gecen: null
---

# D-112 — Şikâyet penceresinin açılışı ve ayrıntı alanı

## Bağlam

Şikâyet penceresinin üç ayrıntısı yazılı değildi: zorunlu olunca "isteğe bağlı" yazan alanın adı, mesaja uzun basınca ne çıkacağı ve moderatörün kaldırdığı ilanda "Şikâyet et" seçeneği.

## Önceki durum

Alanın adı her durumda "Ayrıntı (isteğe bağlı)" idi. Karşı tarafın mesajında [Şikâyet et] görünürdü. Kaldırılan ilana bakan başkası için ayrı kural yoktu.

## Karar

- "Diğer" seçilince alanın adı "Ayrıntı" olur; başka nedende "Ayrıntı (isteğe bağlı)" kalır.
- Sohbette karşı tarafın mesajına uzun basınca menü çıkmaz, şikâyet penceresi doğrudan açılır.
- Moderatörün kaldırdığı ilanda "Şikâyet et" görünmez.

## Gerekçe

Zorunlu alan isteğe bağlı diye anılmaz. Tek seçenekli menü fazladan dokunuş ister; pencerenin başlığı zaten "Şikâyet et"tir. Kaldırılmış ilan için verilecek karar kalmamıştır.

## Değerlendirilen seçenekler

- **Uzun basınca tek seçenekli menü açmak:** Her şikâyette bir dokunuş daha isterdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-007, SCR-014, Şikâyet penceresi.
- **Promptlar:** P-09 (13 → 14), P-11 (10 → 11), P-14 (9 → 10).
- **Kod:** `report_sheet.dart`, `chat_screen.dart`, `listing_detail_screen.dart`.
