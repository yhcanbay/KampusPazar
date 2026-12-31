---
id: D-104
baslik: Dolu kalan tahta, neden kazanılmadığını hatırlar
tarih: 2026-12-31
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-31, P-12'nin okunması
etkilenen_idler: [FR-062, SCR-016, MOD-GAMES]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 29 -> 30
  - docs/05-ui-ux-guidelines.md: 61 -> 62
  - docs/modules/games.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-104 — Dolu kalan tahta, neden kazanılmadığını hatırlar

## Bağlam

Dolu ama kazanılmamış tahta iki nedenle oluşur: sunucu yanlış bulmuştur ya da çözüm gönderilememiştir. Ekrandan çıkılınca bu bilgi kayboluyordu; dönünce tahtanın yeniden gönderilip gönderilmeyeceği belli değildi. Bağlantı dışındaki hatalarda ne olacağı da yazmıyordu.

## Önceki durum

Yanlış tahtanın bir hücresi değişmeden gönderilmeyeceği yalnız açık ekran için yazılıydı. [Tekrar gönder] yalnız bağlantı kopunca görünürdü.

## Karar

- Sunucunun yanlış bulduğu tahta telefonda böyle işaretlenir. Bir hücrenin rakamı değişince işaret kalkar; o zamana kadar tahta, ekrandan çıkıp dönünce de gönderilmez.
- Gönderilememiş dolu tahta yeniden açılınca kendiliğinden gönderilmez; tahtanın altında [Tekrar gönder] görünür.
- [Tekrar gönder] yalnız bağlantı kopunca değil, çözümün gönderilemediği her hatada çıkar.

## Gerekçe

Kullanıcı ne yapacağını görür: yanlış tahtada rakam değiştirir, gönderilemeyen tahtada düğmeye basar. Yanlış olduğu bilinen tahta boşuna gönderilmez.

## Değerlendirilen seçenekler

- **Dönünce kendiliğinden göndermek:** Kullanıcı ekranı yalnız bakmak için açmış olabilir; bağlantı hâlâ yoksa hemen hata görürdü.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-062; [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-016; [modules/games.md](../modules/games.md) → 5, 8.
- **Promptlar:** P-12 (9 → 10).
- **Kod:** `puzzle_store.dart`, `sudoku_board.dart`, `sudoku_screen.dart`.
