---
tur: modul
id: MOD-LISTINGS
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# MOD-LISTINGS — İlanlar

> Öğrencilerin verdikleri ve aradıkları yardımları ilan edip bulmasını sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** teklif ve talep ilanları, kapasite, ilan durumları, arama ve filtre, favoriler
- **Kapsam dışı:** fiyat için üst sınır

## 2. Gereksinimler

FR-030, FR-031, FR-032, FR-033, FR-034, FR-071, FR-075

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-LISTINGS | ilanlar | C R U |
| DM-CATEGORIES | ilan kategorisi ve filtre | R |
| DM-FAVORITES | kullanıcının favorileri | C R D |
| DM-BLOCKS | aralarında engelleme olanların ilanlarını gizleme | R |
| DM-UNIVERSITIES | üniversite filtresi | R |

## 4. Ekranlar ve akış

1. Öğrenci ilan türünü seçer, bilgileri girer ve ilanı açar.
2. Diğer öğrenciler ilanı listede ya da aramada bulur, detayını açar.
3. İsteyen ilanı favoriye ekler ya da başvurur; başvuru MOD-BOOKINGS'in işidir.

**Ekranlar:** SCR-006 İlanlar (arama ve filtre) · SCR-007 İlan detayı · SCR-008 İlan oluştur / düzenle · SCR-009 İlanlarım · SCR-010 Favoriler

## 5. İş kuralları

- Talep ilanında kapasite her zaman 1'dir ve bir başvuru kabul edilince ilan kapanır; bekleyen diğer başvurular otomatik reddedilir.
- Kabul edilmiş talep rezervasyonu iptal edilirse ilan kapalı kalır; sahibi isterse yeniden açar.
- Teklif ilanında yürüyen rezervasyon sayısı kapasiteyi aşamaz; itirazlı rezervasyon yer tutmaz.
- İlan `active` başlar. Sahibi duraklatır, kapatır ve yeniden açar; kaldırılan ilan geri açılamaz.
- Duraklatılan ilanda bekleyen başvurular kalır. Kapatılan ya da kaldırılan ilanda bekleyenler reddedilir ve iade edilir. Yürüyen işler iki durumda da sürer.
- Aralarında engelleme olan iki kullanıcı birbirinin ilanını göremez.
- Sahibi askıda olan ilan gizlenir; askı kalkınca önceki durumuyla geri gelir.

## 6. Backend iletişimi

- İlan ve favori işlemleri: RLS ile korunan tablo sorguları.
- Arama: metin, kategori, tür, yapılış şekli, üniversite ve fiyat aralığı. Yalnız `active` ilanlar, en yeni üstte, 20'şer.
- İlan durumu yalnız fonksiyonla değişir; fonksiyonun adı karara bağlanmadı.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| İlan görme | tümü | tümü | `active`; kendi ve tarafı olduğu ilanlar her durumda | SEC-027 |
| Favoriler | kendi | kendi | kendi | SEC-022 |
| İlan oluşturma ve düzenleme | ✓ | kendi | kendi | SEC-001 |
| İlan kaldırma | ✓ | ✓ | ✗ | SEC-002 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Alan sınırlarına uymayan ilan | Kaydedilmez |
| Yüz yüze ilanda konum boş | Kaydedilmez |
| Başkasının ilanını düzenleme denemesi | Reddedilir |

Kullanıcıya gösterilecek metinler karara bağlanmadı.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS → ilana yapılan başvuruyu yönetir, kapasiteyi ve kapanmayı belirler.
- MOD-MODERATION → ilanı kaldırır; engelleme görünürlüğü etkiler.

## 10. Test senaryoları

- [ ] Mutlu yol: ilan açılır, aramada bulunur, favoriye eklenir
- [ ] Başkasının ilanını düzenleme denemesi backend tarafından reddedilir
- [ ] Kapatılan ilanda bekleyen başvurular iade edilir, yürüyen iş sürer
- [ ] Sahibi, kaldırılan ilanı yeniden açamaz; backend reddeder
- [ ] Engellenen kullanıcı ilanı göremez
