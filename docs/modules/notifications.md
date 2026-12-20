---
tur: modul
id: MOD-NOTIFICATIONS
durum: onayli
rev: 1
son_karar: null
guncelleme: 2026-12-20
---

# MOD-NOTIFICATIONS — Bildirimler

> Kullanıcının kendisini ilgilendiren olayları kaçırmamasını sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** bildirim listesi, okundu işaretleme, okunmamış sayısı
- **Kapsam dışı:** telefona anlık bildirim

## 2. Gereksinimler

FR-070

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-NOTIFICATIONS | kullanıcının bildirimleri | R U; ekleme yalnız backend |

## 4. Ekranlar ve akış

1. Bir olay gerçekleşir ve backend ilgili kişiye bildirim yazar.
2. Kullanıcı bildirim listesini açar; okunmamışlar ayırt edilir.
3. Kullanıcı bildirimi okundu işaretler; okunmamış sayısı düşer.

**Ekranlar:** SCR-022 Bildirimler

## 5. İş kuralları

- Bildirim üreten olaylar: rezervasyon olayları, itiraz ve sonucu, yeni mesaj, değerlendirme, seri bonusu. Türler FR-070'tedir.
- Bir sohbetin okunmamış mesaj bildirimi varken aynı kişiye yenisi yazılmaz. Sohbet okununca bildirimi de okundu olur.
- Kullanıcı bütün bildirimlerini tek işlemle okundu işaretleyebilir.

## 6. Backend iletişimi

- Okuma ve okundu işaretleme: RLS ile yalnız kendi bildirimleri.
- Yeni mesaj ve değerlendirme bildirimlerini trigger'lar, diğerlerini işlemi yapan Postgres fonksiyonu yazar.
- Telefona anlık bildirim gönderilmez.

## 7. Yetki

Kullanıcı yalnız kendi bildirimlerini görür. Kural: SEC-021.

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Başkasının bildirimini okuma denemesi | Sonuç dönmez |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır. Bildirim metinleri FR-070'tedir.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS, MOD-CHAT, MOD-GAMES → bildirim üreten olaylar.

## 10. Test senaryoları

- [ ] Başvuru kabul edilince başvurana bildirim düşer
- [ ] Okundu işaretlenen bildirim sayıdan düşer
- [ ] Sohbet sekmesinden okunan sohbetin bildirimi sayıdan düşer
- [ ] Kullanıcı başkasının bildirimini göremez
