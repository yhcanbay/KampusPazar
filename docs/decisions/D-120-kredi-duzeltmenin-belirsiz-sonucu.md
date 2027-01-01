---
id: D-120
baslik: Kredi düzeltmede beklenmeyen hata da belirsiz sonuçtur
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-15'in okunması
etkilenen_idler: [ARCH-010, FR-025, SCR-027]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 23 -> 24
  - docs/05-ui-ux-guidelines.md: 77 -> 78
yerine_gectigi: null
yerine_gecen: null
---

# D-120 — Kredi düzeltmede beklenmeyen hata da belirsiz sonuçtur

## Bağlam

Düzeltme gönderilirken bağlantı koparsa pencerenin o anki görünümü ve beklenmeyen sunucu hatasında bekleyen kaydın silinip silinmeyeceği yazılı değildi.

## Önceki durum

Kaydın kesin sonuç gelene kadar korunacağı yazıyordu; hangi hataların kesin ret sayıldığı yazmıyordu. Belirsiz sonuç görünümü yalnız pencere yeniden açılınca tanımlıydı.

## Karar

- Gönderim bağlantı hatasıyla ya da beklenmeyen hatayla biterse sonuç belirsizdir; bekleyen kayıt silinmez.
- Pencere kapanmaz: alanlar kilitlenir, "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] çıkar.

## Gerekçe

Düzeltme sunucuda yapılmış olabilir. Kayıt silinseydi aynı düzeltme yeni anahtarla ikinci kez yapılabilirdi. Profil fotoğrafında da beklenmeyen hata aynı biçimde ele alınır (D-074).

## Değerlendirilen seçenekler

- **Beklenmeyen hatayı kesin ret saymak:** Kredi yanlışlıkla iki kez eklenebilirdi.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 3: ARCH-010 · [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-027.
- **Promptlar:** P-00 (16 → 17), P-15 (8 → 9).
- **Kod:** `adjust_balance_sheet.dart`.
