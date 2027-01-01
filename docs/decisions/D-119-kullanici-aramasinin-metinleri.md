---
id: D-119
baslik: Kullanıcı aramasında kısa arama ve boş liste metinleri
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-15'in okunması
etkilenen_idler: [SCR-027]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 76 -> 77
yerine_gectigi: null
yerine_gecen: null
---

# D-119 — Kullanıcı aramasında kısa arama ve boş liste metinleri

## Bağlam

Arama en az 2 harfle çalışır; tek harfle ara tuşuna basılınca hiçbir şey olmuyordu. Hiç arama yapılmamışken boş süzgeçte de "Bu aramaya uyan kullanıcı yok." yazacaktı.

## Önceki durum

Yalnız en az 2 harf kuralı ve tek boş durum metni yazıyordu.

## Karar

- Tek harfle aranınca arama alanının altında "En az 2 harf yaz." çıkar; liste değişmez.
- Arama yapılmamışken Moderatörler boşsa "Henüz moderatör yok.", Askıdakiler boşsa "Askıda kullanıcı yok." yazar.

## Gerekçe

Kullanıcı aramanın neden çalışmadığını ve listenin neden boş olduğunu görür.

## Değerlendirilen seçenekler

- **Tek harfi sessizce yok saymak:** Arama bozuk sanılırdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-027.
- **Promptlar:** P-15 (8 → 9).
- **Kod:** `users_screen.dart`.
