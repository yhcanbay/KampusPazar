---
id: D-011
baslik: Aynı kaydın ikinci kez eklenmesi ayrı bir hata kodudur
tarih: 2026-12-22
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-22
etkilenen_idler: [ARCH-009]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 3 -> 4
yerine_gectigi: null
yerine_gecen: null
---

# D-011 — Aynı kaydın ikinci kez eklenmesi ayrı bir hata kodudur

## Bağlam

Tutarlılık analizinde altı promptun (P-09, P-10, P-11, P-14, P-16, P-18) veritabanının `23505` kodunu doğrudan kullandığı görüldü. `guard()` bu kodu çevirmediği için ekrana yalnız beklenmeyen hata ulaşıyordu.

## Önceki durum

ARCH-009, servisin hatayı uygulamanın hata sınıfına çevirdiğini söylüyordu; benzersizlik hatasının karşılığı tanımlı değildi.

## Karar

`23505` hatası `AppErrorCode.alreadyExists` koduna çevrilir; çeviriyi `guard()` yapar. Ekranlar ve servisler `23505` yerine bu kodu kullanır.

- İlan, mesaj, favori ve engelleme eklerken başarı sayılır.
- Değerlendirmede UX-007'deki değişen kayıttır.
- Şikâyette "Bunu zaten şikâyet ettin." yazar.

## Gerekçe

Ekranlar yalnız `AppException` yakalar; ham veritabanı kodunu göremezler. Ayrı kod olmadan yeniden denenen ilan ya da mesaj, kaydedildiği hâlde hata gösterirdi.

## Değerlendirilen seçenekler

- **Olduğu gibi bırakmak —** promptlar, `guard()`'dan geçmeyen bir kodu beklemeye devam ederdi.
- **`alreadyExists` —** çeviri tek yerde kalır; seçildi.

## Etkiler

- **Dokümanlar:** `03` → ARCH-009.
- **Promptlar:** P-00, P-01: rev 2 → 3 · P-09, P-10, P-14, P-18: rev 3 → 4 · P-11: rev 2 → 3 · P-16: rev 1 → 2.
- **Kod:** Henüz kod yok.
