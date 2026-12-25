---
id: D-017
baslik: Duraklatılmış istek ilanı kabulle kapanır
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [FR-034]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 6 -> 7
yerine_gectigi: null
yerine_gecen: null
---

# D-017 — Duraklatılmış istek ilanı kabulle kapanır

## Bağlam

Duraklatılmış ilanda bekleyen başvuru kabul edilebilir (FR-034) ve istek ilanı kabul edilince kapanır (FR-031). FR-034'ün durum tablosunda bu geçiş yoktu.

## Önceki durum

Sistemin yaptığı kapatma yalnız `active` → `closed` olarak yazılıydı.

## Karar

`paused` → `closed` geçişini, istek (talep) ilanında bir başvuru kabul edilince sistem de yapar.

## Gerekçe

Tablo, FR-031 ve FR-034'ün kurallarının zaten doğurduğu geçişi göstermelidir.

## Değerlendirilen seçenekler

- **Duraklatılmış ilanda kabulü yasaklamak —** bekleyen başvuruların kabul edilebildiği kuralı değiştirirdi.
- **Geçişi tabloya eklemek —** seçildi.

## Etkiler

- **Dokümanlar:** `02` → FR-034 durum tablosu ve bu geçişi sınayan AC4.
- **Promptlar:** P-08: rev 2 → 3. P-09 ve P-14'ün gövdesi bu karardan etkilenmedi.
- **Kod:** Henüz kod yok.
