---
tur: rapor
guncelleme: 2026-12-20
---

# PDD Sağlık Raporu — 2026-12-20

> 15 onaylı doküman · 21 prompt (hepsi `taslak`) · 10 karar kaydı · Y:0 O:0 D:0. Promptlar derlendi; `aktif` olmaları için kullanıcının okuması bekleniyor.

Kod olmadığı için kod kontrolleri bu turda uygulanmadı.

## Özet

| Kategori | Y | O | D |
|---|---|---|---|
| Bütün kategoriler | 0 | 0 | 0 |

## Promptların denetimi

Denetim, promptlar geçici olarak `aktif` yapılarak çalıştırıldı; 21 promptun hepsi "Çalıştırılabilir" çıktı. Sonra durumları yeniden `taslak` yapıldı. `00-index.md` → Kapsama bölümü yalnız `aktif` promptları saydığı için şu an hiçbir kimliği kapsanmış göstermez.

| Dokümanlardaki tanım | Sayı | Promptlarda eksik |
|---|---|---|
| Kimlikler (FR, SEC, DM, SCR, CMP, UX, ARCH, NFR, ROLE, MOD) | 184 | yok |
| Kabul kriterleri | 145 | yok |
| Yetki testi senaryoları | T1–T39 | yok |
| Veritabanı fonksiyonları | 28 | yok |
| Ekran metinleri (`05`) | 319 | yok |

Sayımlar, tanımın bir promptta geçtiğini gösterir. Promptun doğru anlattığını göstermez; bunun için promptların okunması gerekir.

## Açık kalanlar

| Konu | Öneri |
|---|---|
| Promptlar okunmadı | Kullanıcı okur; uygun bulunanlar `aktif` yapılır. Önce P-00 |

## Bu turda kapanan bulgular

| Konu | Yapılan | Yer |
|---|---|---|
| Promptlarda olup dokümanlarda yazmayan on yedi ayrıntı | Kullanıcı onayladı, dokümanlara işlendi | D-009, D-010 |

## Çalıştırma sırası önerisi

P-01'den P-20'ye numara sırasıyla. P-00 tek başına çalıştırılmaz; her promptla birlikte okunur.
