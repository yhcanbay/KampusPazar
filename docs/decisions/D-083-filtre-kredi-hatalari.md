---
id: D-083
baslik: Filtrenin kredi alanları ilan formunun hatalarını kullanır
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, SCR-006]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 45 -> 46
yerine_gectigi: null
yerine_gecen: null
---

# D-083 — Filtrenin kredi alanları ilan formunun hatalarını kullanır

## Bağlam

Filtre penceresinde yalnız "En az kredi, en çok krediden büyük olamaz." hatası tanımlıydı. 0 ya da desteklenen sınırı aşan bir sayı yazılınca ne görüneceği yazmıyordu.

## Önceki durum

Tanımlı değildi.

## Karar

Kredi alanlarında ilan formunun iki hatası kullanılır: "Kredi 1 ya da daha büyük bir tam sayı olmalı." ve "Kredi tutarı desteklenen sınırı aşıyor." Hata ilgili alanın altındadır; "En az kredi, en çok krediden büyük olamaz." en az kredi alanının altında görünür. Hata varken filtre uygulanmaz ve pencere açık kalır.

## Gerekçe

Aynı değer için iki ekranda aynı metin görünür. Hata, sunucuya istek gönderilmeden anlaşılır.

## Değerlendirilen seçenekler

- **Sınırı aşan değeri sessizce sınıra çekmek:** Kullanıcı yazdığından farklı bir filtre uygular.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-006.
- **Promptlar:** P-09 (11 → 12).
- **Kod:** P-09 ile yazılır.
