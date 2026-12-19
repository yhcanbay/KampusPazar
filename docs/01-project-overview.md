---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# Proje Genel Bakış

> Tek cümle: Bu uygulama **kim** için, **hangi sorunu**, **nasıl** çözüyor?

<!-- Bu dosya projenin "neden"idir. Teknik ayrıntı yazmayın; o 03'te. -->

## 1. Problem

Bugün kullanıcılar ne yaşıyor, neden yetersiz?

## 2. Hedef ve başarı ölçütleri

| # | Hedef | Ölçüt |
|---|---|---|
| H1 | … | Ör. "Rezervasyon 3 adımdan kısa sürede tamamlanır" |

## 3. Kullanıcılar ve roller (özet)

Rollerin ayrıntılı yetkileri `06-authentication-authorization.md`'dedir; burada yalnız kim olduklarını ve ne istediklerini yazın.

| Rol | Kimlik | Kim | Temel ihtiyacı |
|---|---|---|---|
| Yönetici | ROLE-ADMIN | … | … |

## 4. Kapsam

### Kapsam içi
- …

### Kapsam dışı
<!-- Ajanların kendiliğinden eklememesi gereken her şey. En çok işe yarayan bölümlerden biridir. -->
- …

## 5. Temel iş akışları

Uçtan uca 3–6 senaryo. Her biri hangi modüllere dokunduğunu söylesin.

1. **<Senaryo adı>:** Kullanıcı … yapar → sistem … → sonuç … (MOD-…, MOD-…)

## 6. Modül listesi

| Modül | Kimlik | Amaç | Doküman |
|---|---|---|---|
| Kimlik doğrulama | MOD-<AD> | Kayıt, giriş, oturum | `modules/<ad>.md` |

## 7. Kısıtlar ve varsayımlar

- Kısıt: … (dış şartlar, süre, bütçe, platform)
- Varsayım: …

## 8. Sözlük

| Terim | Anlamı | Kodda adı |
|---|---|---|
| … | … | … |
