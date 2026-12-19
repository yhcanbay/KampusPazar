---
tur: modul
id: MOD-<AD>
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# MOD-<AD> — <Modül adı>

> Bu modül neyi çözer, tek cümle.

<!--
Modül dokümanı, ilgili gereksinimleri tek bir iş alanı etrafında toplar.
Tanımlar (FR, DM, SCR, SEC) 02–06'da yapılır; burada kimlikleriyle anılır
ve modüle özgü akış, kural ve ilişkiler anlatılır. pdd-compile bu modülün
promptunu derlerken önce bu dosyaya, sonra anılan tanımlara bakar.
-->

## 1. Amaç ve kapsam

- **Kapsam içi:** …
- **Kapsam dışı:** …

## 2. Gereksinimler

FR-…, FR-…

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-… | … | C R U D |

## 4. Ekranlar ve akış

SCR-… → SCR-… → SCR-…

Akışı adım adım anlatın; her adımda kullanıcı ne yapar, sistem ne yapar.

## 5. İş kuralları

- Modüle özgü kurallar; bir kural birden fazla modülü ilgilendiriyorsa FR ya da ARCH olarak tanımlanmalıdır.

## 6. Backend iletişimi

Hangi servis / koleksiyon / endpoint, hangi sorgular, sayfalama, gerçek zamanlı dinleme var mı?

## 7. Yetki

| İşlem | ROLE-… | ROLE-… | Kural |
|---|---|---|---|
| … | ✓ | ✗ | SEC-… |

## 8. Hata yönetimi ve validasyon

| Durum | Kullanıcıya gösterilen | Sistem davranışı |
|---|---|---|
| Ağ hatası | … | … |

## 9. Diğer modüllerle ilişkiler

- MOD-… → bu modülden … bekler / bu modüle … sağlar

## 10. Test senaryoları

- [ ] Mutlu yol: …
- [ ] Yetkisiz rol: … backend tarafından reddedilir
- [ ] Hatalı veri: …
