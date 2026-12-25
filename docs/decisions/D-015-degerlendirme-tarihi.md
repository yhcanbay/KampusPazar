---
id: D-015
baslik: Değerlendirmenin tarihinde saat yazmaz
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [CMP-MARGIN-ROW, SCR-018]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 12 -> 13
yerine_gectigi: null
yerine_gecen: null
---

# D-015 — Değerlendirmenin tarihinde saat yazmaz

## Bağlam

CMP-MARGIN-ROW, bütün ekranlarda bugünün tarihinin saatiyle yazılmasını istiyordu; profildeki değerlendirme örneğinde ise yalnız "Elif Aydın · Bugün" vardı.

## Önceki durum

İki tanım çelişiyordu.

## Karar

Değerlendirmenin (yorumun) tarihinde saat yazmaz: "Bugün", "Dün", "18 Ara", önceki yıllarda "18 Ara 2025".

## Gerekçe

Değerlendirmenin günü yeterlidir; saat bilgi eklemez ve satırı uzatır.

## Değerlendirilen seçenekler

- **Saati yazmak ("Bugün 14.30") —** genel kurala uyardı.
- **Yazmamak —** seçildi.

## Etkiler

- **Dokümanlar:** `05` → CMP-MARGIN-ROW, SCR-018.
- **Promptlar:** P-00, P-02: rev 2 → 3 · P-07: rev 1 → 2. P-02'ye tarihi saatsiz yazan `dayText` eklendi.
- **Kod:** Henüz kod yok.
