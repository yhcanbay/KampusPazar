---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# Kimlik Doğrulama ve Yetkilendirme

> Kim girebilir, kim neyi görebilir, kim neyi yapabilir; ve bunun backend'de nasıl zorlandığı.

## 1. Kimlik doğrulama

- **Yöntem:** e-posta/şifre, OAuth, …
- **Kayıt akışı:** …
- **Oturum:** süresi, yenileme, çıkış, cihaz değişimi
- **Şifre kuralları ve sıfırlama:** …

## 2. Roller

| Kimlik | Rol | Açıklama |
|---|---|---|
| ROLE-ADMIN | Yönetici | Sistemin tamamı |

Rol nerede tutulur, kim atar, kullanıcının birden fazla rolü olabilir mi?

## 3. Yetki matrisi

C = oluştur, R = oku, U = güncelle, D = sil. Kapsam: `tümü`, `kendi`, `birim` gibi.

| Kimlik | Kaynak / işlem | ROLE-ADMIN | ROLE-… | ROLE-… |
|---|---|---|---|---|
| SEC-001 | DM-USERS | CRUD tümü | R kendi, U kendi | — |

## 4. Zorlama kuralları

### SEC-100 — Yetki backend'de zorlanır
İstemcide buton / ekran gizlemek yalnız kullanıcı deneyimi içindir. Her kural backend'de (güvenlik kuralları, sunucu kontrolü) ayrıca uygulanır. Uygulandığı yer: …

### SEC-101 — Korumalı ekranlar
Oturum açmamış ya da yetkisiz kullanıcı korumalı bir ekrana yönlenirse: …

### SEC-102 — Gizli bilgiler
API anahtarları, gizli değerler kodda / depoda tutulmaz: …

## 5. Test senaryoları

Her rol için en az bir "izin verilir" ve bir "reddedilir" senaryosu.

| Senaryo | Rol | İşlem | Beklenen |
|---|---|---|---|
| … | ROLE-… | … | reddedilir (backend) |
