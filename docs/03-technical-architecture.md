---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# Teknik Mimari ve Kodlama Standartları

> Bütün modüllerin aynı mimariye ve aynı kurallara göre üretilmesini sağlayan doküman. `P-00` temel promptu buradan derlenir.

## 1. Teknoloji yığını

| Katman | Seçim | Not |
|---|---|---|
| İstemci | Flutter / Dart | Yalnız Android |
| Veri tabanı | Supabase Postgres | İş kuralları Postgres fonksiyonlarında |
| Kimlik doğrulama | Supabase Auth | E-posta ve şifre |
| Canlı veri | Supabase Realtime (Postgres Changes) | Sohbet mesajları; RLS'ye tabidir |
| Dosya | Supabase Storage | Profil fotoğrafı |
| Zamanlanmış işler | Supabase Edge Function ve zamanlanmış veritabanı görevi | Günlük bulmaca çekme, otomatik tamamlama |
| Durum yönetimi | Karara bağlanmadı | Açık sorular 1 |

## 2. Mimari

Ayrı bir uygulama sunucusu yoktur. İstemci Supabase ile konuşur; kredi ve rezervasyon durumu değiştiren her işlem bir Postgres fonksiyonu çağrısıdır.

```
Flutter istemci
   ├── okuma ─────────────► Postgres tabloları (RLS)
   ├── durum değiştirme ──► Postgres fonksiyonları (RPC)
   ├── canlı mesajlar ────► Realtime (RLS)
   └── kayıt / giriş ─────► Supabase Auth

Zamanlanmış görevler
   ├── günlük bulmaca ────► Edge Function ──► Coronet API
   └── otomatik tamamlama ► Postgres fonksiyonu
```

İstemcinin klasör yapısı ve katmanları karara bağlanmadı (Açık sorular 2, 3).

## 3. Mimari kurallar

### ARCH-001 — İş kuralları veritabanında

Kredi, emanet ve rezervasyon durumunu değiştiren bütün kurallar Postgres fonksiyonlarında uygulanır. İstemci bu kuralları yalnız kullanıcıya erken uyarı göstermek için tekrarlayabilir; sonucu belirleyen fonksiyondur.

### ARCH-002 — Tek işlem, tek transaction

Bir rezervasyon geçişinin bütün sonuçları (durum, bakiye, emanet, defter) aynı Postgres fonksiyonunda, tek transaction içinde yazılır. Biri başarısız olursa hiçbiri yazılmaz.

### ARCH-003 — Dış API yalnız sunucudan

Bulmaca kaynağına yalnız zamanlanmış Edge Function bağlanır. İstemci dış API çağırmaz.

### ARCH-004 — Paket ekleme

Her paket, hangi iş için kullanıldığıyla birlikte ilgili promptta yazar. Promptta yazmayan paket eklenmez.

## 4. Kodlama standartları

Henüz yazılmadı (Açık sorular 5).

## 5. İşlevsel olmayan gereksinimler

Henüz yazılmadı (Açık sorular 6).

## 6. Ortamlar ve komutlar

| Amaç | Komut |
|---|---|
| Çalıştır | `flutter run` |
| Statik analiz | `flutter analyze` |
| Test | `flutter test` |

Veritabanı testlerinin aracı ve ortamlar karara bağlanmadı (Açık sorular 4).

## Açık sorular

1. Durum yönetimi nasıl yapılacak: Provider, yalnız `setState`, Riverpod ya da Bloc? Derste hangisi öğretildi?
2. Derste öğretilen başka paketler neler? Sayfa geçişi, tarih biçimi, fotoğraf seçimi ve yarım kalan bulmacayı telefonda saklamak için paket kullanılacak mı?
3. Kod hangi klasörlerde duracak: Flutter kodu ve Supabase dosyaları (migration, Edge Function)? Flutter klasörünün içi nasıl bölünecek?
4. Geliştirme için yerel Supabase (Docker) mı, bulut projesi mi kullanılacak? Veritabanı kuralları nasıl test edilecek?
5. Dosya ve sınıf adlandırma, hata yönetimi ve loglama kuralları neler?
6. Performans, erişilebilirlik ve çevrimdışı davranış için bir şart var mı?
7. Doğrulama ve sıfırlama e-postaları hangi SMTP servisiyle gönderilecek?
