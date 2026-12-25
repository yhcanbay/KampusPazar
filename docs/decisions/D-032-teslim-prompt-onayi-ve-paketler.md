---
id: D-032
baslik: Teslim önkoşullarını ve prompt onayını tanımla
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [ARCH-004, ARCH-012, NFR-001, SEC-026, SEC-100, SEC-102, SCR-026]
etkilenen_dokumanlar:
  - docs/01-project-overview.md: 2 -> 3
  - docs/03-technical-architecture.md: 7 -> 8
yerine_gectigi: null
yerine_gecen: null
---

# D-032 — Teslim önkoşullarını ve prompt onayını tanımla

## Bağlam

Derleme ile kullanıcı onayı karışabiliyordu. İskelet ve teslim promptlarının kök dosya çıktıları ve P-20'nin tam teslim önkoşulları eksikti.

## Karar

Tam teslimde P-01–P-19 kod sonuçları hazırdır, 39 yetki senaryosu geçen durumda olmalıdır ve tarama en az 15 çalışan ekran ile 15 uygulama tablosu bulmalıdır. Daraltma, teslim planındaki sıralamayla ve proje sahibinin ayrı kararıyla yapılır. O kararda çıkarılan modüller ile uygulanamayan senaryolar belirtilir ve P-20 teslim kapsamına göre yeniden derlenir.

P-01 kök `.gitignore`, P-20 kök `README.md` çıktısının sahibidir. Derleme sonucu kullanıcı ayrı inceleyip onaylayana kadar prompt taslaktır. Bağımlılık aralıkları `supabase_flutter ^2.18.5`, `shared_preferences ^2.5.6` ve `flutter_lints ^6.0.0`. `flutter_test` SDK ile gelir. P-01, SDK sürümüyle bağımlılık çözümlemesini ve APK derlemesini kontrol eder ve `frontend/pubspec.lock` dosyasını depoya ekler.

## Etkiler

- Dokümanlar [01-project-overview.md](../01-project-overview.md), [03-technical-architecture.md](../03-technical-architecture.md), [PDD.md](../PDD.md), [TODO.md](../TODO.md).
- Promptlar P-00, P-01, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
