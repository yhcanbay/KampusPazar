---
id: D-068
baslik: Kredi düzeltme olmayan kullanıcıyı invalid_input ile reddeder
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28, P-06'nın okunması
etkilenen_idler: [MOD-ECONOMY, FR-025]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 24 -> 25
  - docs/modules/economy.md: 5 -> 6
yerine_gectigi: null
yerine_gecen: null
---

# D-068 — Kredi düzeltme olmayan kullanıcıyı invalid_input ile reddeder

## Bağlam

`admin_adjust_balance` için yetki, tutar, gerekçe ve işlem anahtarı denetimleri yazılıydı. Hedef kullanıcının boş ya da var olmayan bir kimlik olması durumunda dönecek kod yazılı değildi.

## Önceki durum

Tanımlı değildi.

## Karar

`admin_adjust_balance`, hedef kullanıcı boşsa ya da yoksa `invalid_input` ile reddeder ve hiçbir şey yazmaz.

## Gerekçe

Geçersiz tutar ve gerekçe de aynı kodla reddediliyor. Uygulama hedefi listeden seçtiği için bu durum yalnız istemci atlanınca oluşur; ayrı bir metin gerekmez.

## Değerlendirilen seçenekler

- **`state_changed` dönmek:** Kullanıcılar silinmediği için "Bu arada durum değişti." metni doğru olmaz.

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → 4 (`admin_adjust_balance`). [modules/economy.md](../modules/economy.md) → 8.
- **Promptlar:** P-06 (7 → 8). `04`, `05` ve `modules/economy` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
