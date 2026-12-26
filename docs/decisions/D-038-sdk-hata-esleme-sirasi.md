---
id: D-038
baslik: SDK hatası eşleme sırasını sabitle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [ARCH-009, ARCH-010, SEC-101, FR-004, FR-005, FR-007, UX-007]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 10 -> 11
yerine_gectigi: null
yerine_gecen: null
---

# D-038 — SDK hatası eşleme sırasını sabitle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

`guard()` bağlantı ve zaman aşımını önce eşler. Türü ve kararlı hata koduyla Auth, Storage veya PostgREST dönüşümünü uygular. Storage HTTP 401 veya 403 durumunda fotoğraf sonucunu üretmeden ortak oturum denetimi yapılır. Tanınmayan hata beklenmeyen hatadır.

## Gerekçe

Tür ve hata kodu eşleme tamamlanıncaya kadar kullanılabilir ve ekran tek bir uygulama hata sınıfı alır.

## Etkiler

- [03-technical-architecture.md](../03-technical-architecture.md) rev 10 → 11.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
