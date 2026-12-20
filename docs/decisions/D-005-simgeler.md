---
id: D-005
baslik: Simgeler ve uygulama simgesi
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [UX-009, UX-001]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 5 -> 6
yerine_gectigi: null
yerine_gecen: null
---

# D-005 — Simgeler ve uygulama simgesi

## Bağlam

Dokümanlar simgeleri sözle anlatıyordu ("zil", "kalp"); iki ayrı üretimde farklı simge seçilebilirdi.

## Önceki durum

Yalnız Material simgelerinin kullanılacağı yazılıydı.

## Karar

Her yerin simgesi bir Material simge adıyla sabitlenir. Sekmeler: Defter kitap, İlanlar büyüteç, Rezervasyon el sıkışma, Sohbet balon, Profil kişi. Uygulama simgesi, kareli kâğıt zemininde mavi "K" harfidir.

## Gerekçe

Sabit adlar, ekranların her üretimde aynı çıkmasını sağlar. "K", uygulama adının baş harfidir.

## Değerlendirilen seçenekler

- **Simge seçimini koda bırakmak —** ekranlar arasında tutarsızlık doğurur.
- **Adları yazmak —** seçildi.

## Etkiler

- **Dokümanlar:** `05` UX-009 eklendi; UX-001 boş durumların simgesini oradan alır.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
