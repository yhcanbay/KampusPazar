---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# Teknik Mimari ve Kodlama Standartları

> Bütün modüllerin aynı mimariye ve aynı kurallara göre üretilmesini sağlayan doküman. `P-00` temel promptu buradan derlenir.

## 1. Teknoloji yığını

| Katman | Seçim | Sürüm | Karar |
|---|---|---|---|
| İstemci | … | … | D-… |
| Backend | … | … | D-… |
| Veri tabanı | … | … | D-… |
| Kimlik doğrulama | … | … | D-… |
| State management | … | … | D-… |

## 2. Mimari

Katmanlar ve bağımlılık yönü (ör. `arayüz → durum yönetimi → veri erişimi → backend`). Bir katman hangi katmanı çağırabilir, hangisini çağıramaz?

```
<klasör ağacı>
```

## 3. Mimari kurallar

### ARCH-001 — <Kural>
Ör. "Ekranlar backend'e doğrudan erişmez; her veri erişimi veri erişim katmanı üzerinden yapılır."

### ARCH-002 — Hata, yükleniyor ve boş durumları
Ör. "Veri gösteren her ekran loading, error ve empty durumlarını ayrı ayrı ele alır."

## 4. Kodlama standartları

### ARCH-010 — Adlandırma
- Dosyalar: …
- Sınıflar: …

### ARCH-011 — Hata yönetimi ve loglama
…

### ARCH-012 — Test
Hangi katman nasıl test edilir, test dosyaları nerede durur?

## 5. İşlevsel olmayan gereksinimler

### NFR-001 — <Performans / erişilebilirlik / çevrimdışı davranış / güvenlik>
- **Ölçüt:** …

## 6. Ortamlar ve komutlar

| Amaç | Komut |
|---|---|
| Çalıştır | … |
| Statik analiz | … |
| Test | … |
