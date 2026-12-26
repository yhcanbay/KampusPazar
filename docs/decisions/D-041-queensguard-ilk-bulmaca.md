---
id: D-041
baslik: Queensguard açılınca bugünün bulmacası elle istenir
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26
etkilenen_idler: [ARCH-013]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 13 -> 14
yerine_gectigi: null
yerine_gecen: null
---

# D-041 — Queensguard açılınca bugünün bulmacası elle istenir

## Bağlam

P-19 Queensguard'ı etkinleştirir. Bulmacalar günde iki kez, 23.00'te ve 00.05'te çekildiği için oyunun etkinleştirildiği gün bulmacası olmaz ve ekran o gün denenemez.

## Önceki durum

P-19'un "Bitince" adımı yalnız `db push` idi.

## Karar

Geliştirici, P-19'un migration'ını buluta gönderdikten sonra bugünün bulmacasını `private.request_puzzles` ile elle ister.

## Gerekçe

Fonksiyon yalnız o gün kaydı olmayan etkin oyunları çeker; Sudoku kayıtları değişmez. Böylece P-19 yazıldığı gün denenir.

## Değerlendirilen seçenekler

- **Ertesi günü beklemek:** Ek adım gerekmez, ama P-19 yazıldığı gün denenemez.
- **Elle istemek (seçilen):** Tek komuttur ve P-12'de hazır olan fonksiyonu kullanır.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 6: ARCH-013 adım tablosuna P-19 satırı.
- **Promptlar:** P-19 (6 → 7). `03`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** Henüz kod üretilmedi; yeniden üretilecek kod yok.
