---
id: D-049
baslik: Yenilenemeyen liste ekranda kalır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: P-02 çalıştırması 2026-12-26
etkilenen_idler: [UX-008]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 31 -> 32
yerine_gectigi: null
yerine_gecen: null
---

# D-049 — Yenilenemeyen liste ekranda kalır

## Bağlam

P-02 kodlanırken, satırları görünen bir listenin yenilenmesi başarısız olursa ne gösterileceği promptta yoktu.

## Önceki durum

UX-008 yalnız yenileme sürerken eski içeriğin kaldığını söylüyordu.

## Karar

Liste yenilenemezse satırlar ekranda kalır ve hata CMP-MESSAGE ile gösterilir.

## Gerekçe

Kısa bir bağlantı kopması, kullanıcının okuduğu listeyi ekrandan silmez.

## Değerlendirilen seçenekler

- **Hata ekranı:** Satırlar gider, ortada hata ve "Tekrar dene" görünür.
- **Listenin kalması (seçilen).**

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 3: UX-008.
- **Promptlar:** P-00 (9 → 10), P-02 (7 → 8).
- **Kod:** `PagedList` bu kurala uyar.
