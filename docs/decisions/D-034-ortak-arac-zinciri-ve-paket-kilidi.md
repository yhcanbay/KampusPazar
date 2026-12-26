---
id: D-034
baslik: Ortak araç zinciri ve paket kilidini sabitle
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (onaylanan yedi karar)
etkilenen_idler: [ARCH-004, NFR-001]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 8 -> 9
yerine_gectigi: null
yerine_gecen: null
---

# D-034 — Ortak araç zinciri ve paket kilidini sabitle

## Bağlam

İki bağımsız modelin çıktı eşdeğerliği için tamamlanan PDD denetimi.

## Karar

İki uygulama aynı doğrulanmış Flutter/Dart sürümünü, tek çözümlenmiş `pubspec.lock` dosyasını ve aynı JDK, Gradle, Android SDK, Node, Supabase CLI ve Postgres sürümlerini kullanır. Sürümler ve kilit dosyası doğrulandıktan sonra başlangıç girdisi olarak sabitlenir. Paket listesi ve paket aralıkları geçerlidir.

## Gerekçe

İki ayrı bağımlılık çözümlemesi ve farklı yerel veritabanı tabanları karşılaştırmayı etkiler. Bir kez doğrulanan araç zinciri ve paket kilidi iki çalıştırmaya birlikte verilir.

**Doğrulanan başlangıç.** Yerel Flutter 3.47.5 ve Dart 3.13.4 ile 88 paket çözülür ve çevrimdışı zorunlu kilit kontrolü geçer. Doğrudan çözüm `supabase_flutter 2.18.6`, `shared_preferences 2.5.6` ve `flutter_lints 6.0.0`. Supabase CLI 2.122.1 şablonu Postgres 17 ve Deno 2 üretir. Paket kilidi LF ile sürümlenir. APK, Docker veritabanı çalıştırması ve gerçek bulut projesi doğrulaması kod ve teslim çalıştırmalarında yapılır.

## Etkiler

- [03-technical-architecture.md](../03-technical-architecture.md) rev 8 → 9.
- İlgili promptlar güncel şartnameyi içerir. Uygulama kodu için prompt incelemesi ve onayı gerekir.
