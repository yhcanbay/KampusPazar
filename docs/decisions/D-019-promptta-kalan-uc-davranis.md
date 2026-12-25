---
id: D-019
baslik: Yalnız promptta yazan üç davranış dokümanlara işlendi
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [FR-035, FR-080, SCR-021, SCR-028]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 7 -> 8
  - docs/05-ui-ux-guidelines.md: 13 -> 14
yerine_gectigi: null
yerine_gecen: null
---

# D-019 — Yalnız promptta yazan üç davranış dokümanlara işlendi

## Bağlam

P-09, P-15 ve P-16'da dokümanlarda yazmayan birer davranış vardı. Prompt dokümandan ayrıntılı olamaz; davranışların önce karar olması gerekir.

## Önceki durum

Dokümanlarda tanımlı değildi.

## Karar

1. **P-09:** Defter'deki [İstekleri gör] ve [Bütün istekleri gör], İlanlar'ı "İstekler" seçili açarken oradaki aramayı ve filtreleri temizler.
2. **P-15:** E-postasını doğrulamamış hesaplar da Kullanıcılar listesinde görünür.
3. **P-16:** Engellenenler listesinde satır, o kişinin profilini (SCR-018) açar.

## Gerekçe

Önceki filtre kalsaydı kullanıcı isteklerin yalnız bir bölümünü görür ve nedenini bilmezdi. Admin, doğrulamada takılan hesabı da bulabilmelidir. Engeli kaldırmadan önce kişinin kim olduğuna bakmak gerekebilir.

## Değerlendirilen seçenekler

Aynı promptlarda dokümanda yazmayan başka ayrıntılar da görüldü ve bu karara alınmadı: aramada `%` ve `_` işaretleri, düzenlemede pasif tür seçimi, işlemden sonra açık kalan kullanıcı penceresi, 1 harfli arama ve karşılıklı engel. Promptlarda oldukları gibi kaldılar.

## Etkiler

- **Dokümanlar:** `02` → FR-035, FR-080 · `05` → 4 (navigasyon), SCR-021, SCR-028.
- **Promptlar:** P-00: rev 2 → 3 (navigasyon) · P-13: rev 1 → 2. P-09, P-15 ve P-16 davranışları zaten içeriyordu.
- **Kod:** Henüz kod yok.
