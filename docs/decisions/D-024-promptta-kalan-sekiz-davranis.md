---
id: D-024
baslik: Yalnız promptta yazan sekiz davranış dokümanlara işlendi
tarih: 2026-12-23
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-23
etkilenen_idler: [FR-006, DM-GAMES, SCR-003, SCR-015, SCR-016, SCR-017, SCR-018, SCR-022, SCR-028]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 10 -> 11
  - docs/04-database-design.md: 6 -> 7
  - docs/05-ui-ux-guidelines.md: 18 -> 19
yerine_gectigi: null
yerine_gecen: null
---

# D-024 — Yalnız promptta yazan sekiz davranış dokümanlara işlendi

## Bağlam

Lint raporunun O3 bulgusu: P-05, P-06, P-12, P-13 ve P-14'te dokümanlarda yazmayan sekiz davranış vardı. Prompt dokümandan ayrıntılı olamaz.

## Önceki durum

Dokümanlarda tanımlı değildi. SCR-018, "Şikâyet et" seçeneğini ayrım yapmadan her değerlendirmeye koyuyordu.

## Karar

1. Kullanıcının kendi yazdığı değerlendirmede "Şikâyet et" görünmez.
2. Etkin olmayan oyun (`games.is_active = false`) Oyunlar ekranında görünmez.
3. Bulmaca ödülü 0 ise Defter'deki satır yalnız "Günün bulmacası" olur. O gün hiç bulmaca dosyası yoksa satır olağan metniyle kalır.
4. Ödül yazılmadıysa kazanma penceresinde kredi dairesi ve "hesabına geçti" cümlesi yoktur. Pencere geri tuşuyla kapanınca Oyunlar açılır.
5. Okunmamış bildirim yokken "Hepsini okundu işaretle" pasiftir. İlgili kayıt artık okunamıyorsa bildirimin alt satırı boş kalır.
6. Açık şikâyet ve itiraz yokken Profil'deki "4 açık" bilgisi yazılmaz.
7. Kayıttan gelindiyse [Tekrar gönder] geri sayımı ekran açılınca başlar; girişten gelindiyse düğme hemen kullanılabilir.
8. Hoş geldin bonusu yüklenemezse oturum yine açılır, sonraki açılışta yeniden denenir.

## Gerekçe

Sekizi de promptlarda yazıyordu; kullanıcı hepsini olduğu gibi onayladı.

## Değerlendirilen seçenekler

Başka seçenek değerlendirilmedi.

## Etkiler

- **Dokümanlar:** `02` → FR-006 · `04` → DM-GAMES · `05` → SCR-003, SCR-015, SCR-018, SCR-022, SCR-028, kazanma penceresi (SCR-016 ve SCR-017).
- **Promptlar:** P-03: rev 2 → 3 (`is_active` alanının kuralı) · P-07: rev 2 → 3 (değerlendirme satırı ve "4 açık"). P-05, P-06, P-12, P-13 ve P-14 davranışları zaten içeriyordu.
- **Kod:** Henüz kod yok.
