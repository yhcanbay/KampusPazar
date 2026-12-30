---
id: D-080
baslik: Kaydederken ilan kaldırılmışsa ilan detayı açılır
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, SCR-008]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 42 -> 43
yerine_gectigi: null
yerine_gecen: null
---

# D-080 — Kaydederken ilan kaldırılmışsa ilan detayı açılır

## Bağlam

Moderatör, sahibi düzenlerken ilanı kaldırabilir. O zaman kaydetme hiçbir satırı değiştirmez. UX-007 "ekran yenilenir" der, ama formlar yenilenmez (UX-008).

## Önceki durum

İlan formu için ayrıca tanımlı değildi.

## Karar

Form kapanır, ilan detayı güncel hâliyle açılır ve "Bu arada durum değişti. Ekran yenilendi." orada görünür.

## Gerekçe

Kaldırılan ilan yeniden kaydedilemez; formda kalmanın yararı yoktur. İlan detayı kullanıcıya nedenini de söyler: "Bu ilan moderatör tarafından kaldırıldı."

## Değerlendirilen seçenekler

- **Formda kalıp hata göstermek:** Kullanıcı aynı hatayı her denemede yeniden alır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-008.
- **Promptlar:** P-09 (11 → 12).
- **Kod:** P-09 ile yazılır.
