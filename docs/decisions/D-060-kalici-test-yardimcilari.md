---
id: D-060
baslik: Test yardımcıları yerel veritabanında kalıcı durur
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-04 (2026-12-26)
etkilenen_idler: [ARCH-006]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 16 -> 17
yerine_gectigi: null
yerine_gecen: null
---

# D-060 — Test yardımcıları yerel veritabanında kalıcı durur

## Bağlam

Her pgTAP dosyası ayrı bir bağlantıda çalışır. P-04 çalıştırılırken, bütün test dosyaları verilerini geri alırsa `000_setup.sql` içindeki yardımcıları öteki dosyaların kullanamayacağı görüldü.

## Önceki durum

Bütün test dosyalarının `begin; … rollback;` içinde çalıştığı ve ortak yardımcıları kullandığı yazılıydı.

## Karar

`supabase/tests/000_setup.sql`, `tests` şemasını ve yardımcıları yerel test veritabanında kalıcı oluşturur; her çalıştırmada yeniden kurar. Öteki test dosyaları bütün verilerini geri alır.

## Gerekçe

Yardımcılar tek dosyada yazılır, migration'a ve bulut projesine girmez.

## Değerlendirilen seçenekler

- **Yardımcıları her test dosyasına kopyalamak:** Aynı kod on kadar dosyada tekrarlanır.
- **Yardımcıları migration'a koymak:** Test kodu bulut projesine girer.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 6. Ortamlar ve komutlar.
- **Promptlar:** P-04 (6 → 7). Öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-04'ün kodu karara uygundur.
