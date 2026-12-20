---
id: D-002
baslik: Listelerin yenilenmesi, sayfalanması ve sırası
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [UX-008, SCR-009, SCR-010, SCR-021]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-002 — Listelerin yenilenmesi, sayfalanması ve sırası

## Bağlam

Promptlar listelerin ne zaman yenilendiğini ve sonraki sayfanın nasıl geldiğini söylemek zorunda.

## Önceki durum

Yalnız sayfa büyüklüğü (20) ve bazı listelerin sırası tanımlıydı.

## Karar

Veri ekran açılınca, ekrana geri dönülünce ve liste aşağı çekilince yenilenir; listenin sonuna yaklaşınca sonraki sayfa kendiliğinden yüklenir. Bakiye ve okunmamış sayıları ayrıca uygulama öne gelince ve sekme değişince yenilenir. İlanlarım, Favoriler ve Engellenenler en yeni üstte sıralanır.

## Gerekçe

Canlı bağlantı yalnız sohbette gerekli; diğer ekranlar için bu kural yeterli ve daha basit.

## Değerlendirilen seçenekler

- **Her ekranı canlı dinlemek —** anında güncel olur; çok daha fazla iş ve bağlantı gerektirir.
- **"Daha fazla" düğmesi —** basit; uzun listelerde yorucu.
- **Aşağı çekme ve kendiliğinden yükleme —** alışılmış davranış; seçildi.

## Etkiler

- **Dokümanlar:** `05` UX-008 eklendi; SCR-009, SCR-010, SCR-021 sıraları.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
