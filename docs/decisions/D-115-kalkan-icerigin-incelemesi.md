---
id: D-115
baslik: Kalkan içeriğin incelemesinde şikâyet satırları kalır
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-14'ün okunması
etkilenen_idler: [SCR-024]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 72 -> 73
yerine_gectigi: null
yerine_gecen: null
---

# D-115 — Kalkan içeriğin incelemesinde şikâyet satırları kalır

## Bağlam

İçerik bu arada kaldırıldıysa ya da hesap zaten askıdaysa ekranın geri kalanının ne olacağı yazılı değildi.

## Önceki durum

"Bu içerik artık yok." ve yalnız [Şikâyeti kapat] yazıyordu.

## Karar

- "Bu içerik artık yok." içerik kartının yerine geçer.
- Neden, Şikâyet eden ve Ayrıntı satırları kalır; karar listesi çizilmez.
- Hesap zaten askıdaysa kullanıcı kartı da kalır, altında "Bu hesap zaten askıda." yazar.

## Gerekçe

Moderatör hangi şikâyeti kapattığını görür.

## Değerlendirilen seçenekler

- **Yalnız cümle ve düğme:** Kapatılan şikâyetin ne olduğu anlaşılmazdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-024.
- **Promptlar:** P-14 (9 → 10).
- **Kod:** `report_review_screen.dart`.
