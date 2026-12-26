---
id: D-052
baslik: Aynı düzeyde aynı adlı iki kategori olmaz
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: P-03 incelemesi 2026-12-26
etkilenen_idler: [DM-CATEGORIES]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 17 -> 18
yerine_gectigi: null
yerine_gecen: null
---

# D-052 — Aynı düzeyde aynı adlı iki kategori olmaz

## Bağlam

İlk veriler `on conflict do nothing` ile yeniden çalıştırılabilir olmalıdır. Kategori tablosunda çakışmayı belirleyecek bir kısıt yoktu.

## Önceki durum

DM-CATEGORIES'te ad için benzersizlik kuralı yoktu; ilk veriler yeniden yüklenince kategoriler çoğalırdı.

## Karar

`categories` tablosunda unique(`parent_id`, `name`) kısıtı vardır ve boş `parent_id` değerleri eşit sayılır (`nulls not distinct`).

## Gerekçe

Aynı listede aynı adlı iki kategori kullanıcıyı şaşırtır. Farklı ana kategorilerin altında aynı ad kullanılabilir.

## Değerlendirilen seçenekler

- **Kısıtsız tablo:** İlk veriler, kategori var mı diye bakılarak yüklenir; panelden eklenen yineleme engellenmez.
- **Benzersizlik kısıtı (seçilen).**

## Etkiler

- **Dokümanlar:** [04-database-design.md](../04-database-design.md) → DM-CATEGORIES.
- **Promptlar:** P-03 (7 → 8).
- **Kod:** yok; P-03 daha kodlanmadı.
