---
id: D-056
baslik: Yerel Supabase PostgREST olmadan başlatılır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-03 (2026-12-26)
etkilenen_idler: [ARCH-013]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 15 -> 16
yerine_gectigi: null
yerine_gecen: null
---

# D-056 — Yerel Supabase PostgREST olmadan başlatılır

## Bağlam

Depo bulut projesine bağlandıktan sonra Supabase CLI, yerelde de buluttaki servis sürümlerini kullanır. P-03 çalıştırılırken buluttaki PostgREST v17.2'nin Docker imajı hiçbir kayıt deposunda bulunamadı ve `start` komutu tamamlanmadı.

## Önceki durum

Yerel deneme komutu `npx --yes supabase@2.122.1 start` idi; PostgREST'in gerekip gerekmediği yazmıyordu.

## Karar

Yerel Supabase `npx --yes supabase@2.122.1 start -x postgrest` komutuyla başlatılır.

## Gerekçe

Veritabanı testleri Postgres'e doğrudan bağlanır, PostgREST kullanmaz. Uygulama yerel Supabase'e değil bulut projesine bağlanır.

## Değerlendirilen seçenekler

- **`supabase/.temp` altındaki sürüm dosyasını elle değiştirmek:** Dosyayı CLI yazar; sonraki bağlantıda değişiklik kaybolur.
- **Daha yeni bir CLI sürümü kullanmak:** Bütün promptlarda sabit olan sürümü değiştirir.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 6. Ortamlar ve komutlar.
- **Promptlar:** P-00 (10 → 11). `03`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** etkilenmez.
