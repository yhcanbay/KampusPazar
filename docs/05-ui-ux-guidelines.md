---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# Arayüz ve Kullanıcı Deneyimi

> Görsel dil, ekran listesi, navigasyon ve her ekranın davranışı.

## 1. Tasarım tokenları

Kod ve promptlar yalnız token adlarını kullanır. Değer burada bir kez tanımlanır.

| Token | Değer | Kullanım |
|---|---|---|
| `color.primary` | `#______` | Birincil eylemler |
| `color.on-primary` | `#______` | Birincil renk üzerindeki metin |
| `color.surface` | `#______` | Kart, üst çubuk zemini |
| `color.error` | `#______` | Hata |
| `text.title` | <yazı tipi / boyut / kalınlık> | Ekran başlığı |
| `text.body` | … | Gövde metni |
| `space.xs · sm · md · lg` | 4 · 8 · 16 · 24 | Boşluklar |
| `radius.md` | 12 | Kart, giriş alanı |

Koyu tema var mı? Varsa her renk tokenının koyu değeri.

## 2. Ortak bileşenler

### CMP-BUTTON-PRIMARY — Birincil buton

- **Görünüm:** yükseklik …, köşe `radius.…`, zemin `color.primary`, metin `text.…` `color.on-primary`
- **Durumlar:** normal · basılı · pasif (opaklık …) · yükleniyor (metin yerine … boyutunda spinner)
- **Davranış:** yükleniyorken ikinci tıklama yok sayılır

### CMP-<AD> — …

## 3. Arayüz kuralları

### UX-001 — Durumlar
Veri gösteren her ekran: yükleniyor (iskelet / spinner), hata (mesaj + tekrar dene), boş (açıklama + eylem).

### UX-002 — Duyarlı tasarım
Hedef ekran genişlikleri ve kırılma noktaları: …

### UX-003 — Form ve validasyon
Hata mesajlarının yeri, dili, ne zaman gösterildiği: …

## 4. Navigasyon

```mermaid
flowchart LR
    SCR-001[Giriş] --> SCR-002[Ana sayfa]
```

Rol bazlı menü: hangi rol hangi menü öğelerini görür (yetki kaynağı 06'dır).

## 5. Ekranlar

| Kimlik | Ekran | Modül | Roller |
|---|---|---|---|
| SCR-001 | Giriş | MOD-<AD> | herkes |
| SCR-002 | Ana sayfa | MOD-<AD> | oturum açmış herkes |

### SCR-001 — <Ekran adı>

- **Amaç:** …
- **Rota:** `/…` · **Erişim:** ROLE-… (SEC-…) · **Giriş noktaları:** …
- **Gereksinimler:** FR-…

**Yerleşim** (yukarıdan aşağıya; her satır bir bölge):

| # | Bölge | Bileşen | İçerik / veri | Stil | Davranış |
|---|---|---|---|---|---|
| 1 | Üst çubuk | CMP-… | "<birebir başlık>" | `color.surface` | … |
| 2 | … | … | hangi DM alanı, hangi biçimde (ör. tarih `GG.AA.YYYY`) | token adları, ölçüler | … |

**Etkileşimler:** tetikleyici → ön koşul → sistem ne yapar → başarı / hata sonucu (metinleriyle).

**Durumlar:** yükleniyor / boş / hata / başarı — görünüm ve **birebir metinler**.

**Form validasyonu:** alan · kural · mesaj (birebir) · ne zaman gösterilir.

**Duyarlılık:** kırılma noktalarında değişenler.
