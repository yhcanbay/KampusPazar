---
id: D-066
baslik: Sunucunun yanıtladığı Auth hatası bağlantı hatası sayılmaz
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: P-05 çalıştırması 2026-12-28
etkilenen_idler: [ARCH-009]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 17 -> 18
yerine_gectigi: null
yerine_gecen: null
---

# D-066 — Sunucunun yanıtladığı Auth hatası bağlantı hatası sayılmaz

## Bağlam

`supabase_flutter`, Supabase Auth'un `500` ve üzeri yanıtlarını da bağlantı kopmasını da `AuthRetryableFetchException` ile bildiriyor. İkisini ayıran, hatanın durum kodu: sunucuya ulaşılamadıysa boş, sunucu yanıt verdiyse dolu. Kaydı reddeden trigger `500` döndürüyor; bu yerelde denendi.

## Önceki durum

İki durumda da kullanıcı "İnternet bağlantını kontrol edip tekrar dene." görürdü.

## Karar

Durum kodu taşıyan `AuthRetryableFetchException` bağlantı hatası sayılmaz, öteki Auth hataları gibi ele alınır. Çağrıya özgü bir karşılığı yoksa "Bir şeyler ters gitti. Tekrar dene." gösterilir. Bağlantı metni sunucuya ulaşılamadığında ya da süre dolduğunda çıkar.

## Gerekçe

İnternet çalışırken bağlantı uyarısı görmek kullanıcıyı da geliştiriciyi de yanlış yere yönlendirir.

## Değerlendirilen seçenekler

- **Bütün `AuthRetryableFetchException` hatalarını bağlantı hatası saymak:** Kural kısa kalır; sunucu hatasında yanlış metin çıkar.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → ARCH-009 (hata dönüşüm sırası).
- **Promptlar:** P-00 (11 → 12), P-01 (9 → 10). `03` dokümanından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** `guard()` P-05 çalıştırmasında düzeltildi ve testi eklendi.
