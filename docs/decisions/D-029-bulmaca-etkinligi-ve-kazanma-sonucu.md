---
id: D-029
baslik: Etkin oyunları ve tekrarlanan kazanma yanıtını belirle
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [FR-035, FR-060, FR-062, FR-063, FR-064, DM-GAMES, DM-GAME-PLAYS, SCR-015, SCR-016, SCR-017, SCR-028, MOD-GAMES]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 14 -> 15
  - docs/04-database-design.md: 11 -> 12
  - docs/05-ui-ux-guidelines.md: 21 -> 22
  - docs/modules/games.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-029 — Etkin oyunları ve tekrarlanan kazanma yanıtını belirle

## Bağlam

İlk sonuçta gösterilen seri ve ödül bilgileri, daha sonra değişen ayarlardan güvenilir biçimde yeniden üretilemiyordu. Teslim edilmeyen oyunun görünürlük ve çekme kuralları ayrı tanımlanmıştı.

## Karar

Yalnız etkin (`games.is_active = true`) oyunların dosyaları çekilir ve bu oyunlar Oyunlar ile Defter hesaplarında kullanılır. İlk verilerde Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. Queensguard ekranı teslim edilince onun migration dosyası oyunu etkinleştirir.

İlk başarılı gönderimde kullanıcıya dönen sonuç `game_plays.result_snapshot` alanına aynı transaction içinde yazılır. Aynı Türkiye gününde aynı kullanıcı ve bulmaca için yeniden gönderim bu JSON nesnesini döner. Ayarlar veya seri daha sonra değişse de ilk yanıtın değerleri korunur. Önceki günün gönderimi, kazanılmış olsa da `puzzle_expired` ile reddedilir.

## Etkiler

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [04-database-design.md](../04-database-design.md), [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md), [games.md](../modules/games.md).
- Promptlar P-03, P-12, P-13, P-19, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
