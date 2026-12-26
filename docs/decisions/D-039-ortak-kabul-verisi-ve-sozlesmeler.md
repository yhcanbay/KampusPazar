---
id: D-039
baslik: Bağımsız uygulamalar için ortak kabul verisini tanımla
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [NFR-002, ARCH-007, SEC-100]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 11 -> 12
  - docs/05-ui-ux-guidelines.md: 26 -> 27
  - docs/06-authentication-authorization.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-039 — Bağımsız uygulamalar için ortak kabul verisini tanımla

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

İki uygulama aynı örnek kayıtları, sabit test saatini ve onaylı kurulum girdilerini kullanır. Ekran durumu, görünür metin ve ölçüler ile 39 yetki testinde başlangıç durumu, çağrı, kesin sonuç ve korunacak kayıtlar sabittir. Modüllerin paylaştığı yollar, arayüz imzaları ve veri biçimi ortak sözleşmeye dahildir.

## Gerekçe

Uygulamanın dışa açık sonuçları ortak test girdileri üzerinden karşılaştırılır. Test verileri gerçek öğrenci verisi içermez.

## Etkiler

- [03-technical-architecture.md](../03-technical-architecture.md) rev 11 → 12.
- [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) rev 26 → 27.
- [06-authentication-authorization.md](../06-authentication-authorization.md) rev 4 → 5.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
