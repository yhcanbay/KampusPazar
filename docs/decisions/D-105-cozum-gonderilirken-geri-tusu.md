---
id: D-105
baslik: Çözüm gönderilirken geri tuşu çalışmaz
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [SCR-016]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 62 -> 63
yerine_gectigi: null
yerine_gecen: null
---

# D-105 — Çözüm gönderilirken geri tuşu çalışmaz

## Bağlam

Tahta dolunca çözüm kendiliğinden gönderilir. Kullanıcı yanıt gelmeden geri tuşuna basarsa bulmaca kazanılır, ama kazanma penceresi hiç görünmez.

## Önceki durum

Gönderme sürerken tahtanın kilitlendiği yazıyordu; geri tuşu yazmıyordu.

## Karar

Yanıt gelene kadar, en çok istek süresi olan 10 saniye, geri tuşu ve üst çubuktaki geri simgesi çalışmaz.

## Gerekçe

Kullanıcı kazandığını ve ödülünü görür. Doğrulama kodu ekranları da işlem sürerken böyle davranır.

## Değerlendirilen seçenekler

- **Çıkışa izin verip sonucu Oyunlar ekranında göstermek:** Pencerenin iki ayrı ekrandan açılması gerekirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-016.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `sudoku_screen.dart`.
