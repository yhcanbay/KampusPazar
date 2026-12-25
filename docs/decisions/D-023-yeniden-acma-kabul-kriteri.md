---
id: D-023
baslik: Süren işi olan talep ilanının yeniden açılamaması sınanır
tarih: 2026-12-23
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-23
etkilenen_idler: [FR-031, SCR-007]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 9 -> 10
  - docs/05-ui-ux-guidelines.md: 17 -> 18
yerine_gectigi: null
yerine_gecen: null
---

# D-023 — Süren işi olan talep ilanının yeniden açılamaması sınanır

## Bağlam

Lint raporunun O2 bulgusu: kural FR-031'de ve SCR-007'de (D-021) yazıyordu, ama hiçbir kabul kriteri onu sınamıyordu. Seçeneğin pasif olup olmayacağının neye bakılarak anlaşılacağı da yazmıyordu.

## Önceki durum

FR-031'in beş kabul kriteri vardı; hiçbiri bu kuralı kapsamıyordu. FR-031'in "Ekran" satırında SCR-007, SCR-007'nin gereksinimlerinde FR-031 yoktu.

## Karar

1. FR-031'e kabul kriteri eklenir: "`accepted` ya da `delivered` rezervasyonu olan talep ilanını yeniden açma denemesi reddedilir." Kural veritabanı testiyle ve ekran testiyle sınanır.
2. SCR-007'de "Yeniden aç", `get_listing_active_count` 0'dan büyükse pasiftir.
3. FR-031 ile SCR-007 birbirine bağlanır.

## Gerekçe

Sınanmayan kural kodda unutulabilir. `get_listing_active_count` tam olarak `accepted` ve `delivered` rezervasyonları saydığı için yeni bir sorgu gerekmez.

## Değerlendirilen seçenekler

- **Yalnız veritabanı testi —** ekrandaki pasif seçenek sınanmadan kalırdı.
- **İki test birden —** seçildi.

## Etkiler

- **Dokümanlar:** `02` → FR-031 · `05` → 5 (ekran tablosu), SCR-007.
- **Promptlar:** P-08: rev 3 → 4 (pgTAP) · P-09: rev 4 → 5 (widget testi, D-022 ile birlikte).
- **Kod:** Henüz kod yok.
