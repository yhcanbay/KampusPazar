---
id: D-014
baslik: Değerlendirme bildirimi Değerlendirmelerim görünümünü açar
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [FR-070, SCR-018]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 5 -> 6
  - docs/05-ui-ux-guidelines.md: 11 -> 12
yerine_gectigi: null
yerine_gecen: null
---

# D-014 — Değerlendirme bildirimi Değerlendirmelerim görünümünü açar

## Bağlam

SCR-018'in iki görünümü var: menülü kendi profil ve değerlendirmelerin listelendiği, başkalarına görünen profil. Bildirimin hangisini açtığı belirsizdi.

## Önceki durum

FR-070 tablosunda `review_received` için "SCR-018 (kendi profili)" yazıyordu.

## Karar

`review_received` bildirimi Değerlendirmelerim görünümünü, yani kullanıcının kendi profilinin başkalarına görünen hâlini açar. Kodda bu, kullanıcının kendi kimliğiyle açılan `UserProfileScreen`'dir. Üst çubuktaki üç nokta menüsü, Değerlendirmelerim satırından girildiğinde olduğu gibi görünmez.

## Gerekçe

Bildirime dokunan kullanıcı yeni değerlendirmeyi görmek ister; değerlendirmeler yalnız bu görünümde listelenir.

## Değerlendirilen seçenekler

- **Profil sekmesi —** değerlendirmeyi görmek için bir dokunuş daha gerekirdi.
- **Değerlendirmelerim —** seçildi.

## Etkiler

- **Dokümanlar:** `02` → FR-070 tablosu · `05` → SCR-018, üç nokta menüsü.
- **Promptlar:** P-07, P-13: rev 1 → 2. P-08 ve P-11'in gövdesi bu karardan etkilenmedi.
- **Kod:** Henüz kod yok.
