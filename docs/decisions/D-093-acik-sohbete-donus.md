---
id: D-093
baslik: Rezervasyon detayı açık sohbete döner
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [SCR-012, SCR-014]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 55 -> 56
yerine_gectigi: null
yerine_gecen: null
---

# D-093 — Rezervasyon detayı açık sohbete döner

## Bağlam

Sohbetteki kart rezervasyon detayını, detaydaki sohbet simgesi sohbeti açar. İkisi arasında dolaşınca aynı sohbet üst üste birkaç kez açılabilirdi.

## Önceki durum

Simgenin sohbeti açtığı yazıyordu; sohbetin zaten açık olduğu durum yazmıyordu.

## Karar

Rezervasyon detayındaki sohbet simgesi, o sohbet altta açıksa yenisini açmaz, ona döner.

## Gerekçe

Geri tuşu aynı iki ekran arasında dolaşmaz. Aynı sohbet için iki canlı bağlantı da kurulmaz.

## Değerlendirilen seçenekler

- **Her seferinde yeni ekran:** Geri tuşuna defalarca basmak gerekirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-012.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `chat_screen.dart`, `booking_detail_screen.dart`.
