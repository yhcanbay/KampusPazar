---
tur: modul
id: MOD-LISTINGS
durum: onayli
rev: 6
son_karar: D-079
guncelleme: 2026-12-30
---

# MOD-LISTINGS — İlanlar

> Öğrencilerin verdikleri ve aradıkları yardımları ilan edip bulmasını sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** teklif ve talep ilanları, kapasite, ilan durumları, arama ve filtre, favoriler, Defter ekranı (ana ekran)
- **Fiyat aralığı:** 1–2.147.483.647 kredi (FR-032).

## 2. Gereksinimler

FR-030, FR-031, FR-032, FR-033, FR-034, FR-035, FR-071, FR-075

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-LISTINGS | ilanlar | C R U |
| DM-CATEGORIES | ilan kategorisi ve filtre | R |
| DM-FAVORITES | kullanıcının favorileri | C R D |
| DM-BLOCKS | aralarında engelleme olanların ilanlarını gizleme | R |
| DM-UNIVERSITIES | üniversite filtresi | R |
| DM-PROFILES | ilan sahibinin bilgisi; Defter ekranında kullanıcının bölümü | R |
| DM-WALLETS | Defter ekranında kullanıcının bakiyesi | R |
| DM-BOOKINGS | ilandaki dolu yer sayısı; Defter ekranında bu hafta yardım edilen kişi sayısı | R |

## 4. Ekranlar ve akış

1. Öğrenci ilan türünü seçer, bilgileri girer ve ilanı açar.
2. Diğer öğrenciler ilanı listede ya da aramada bulur, detayını açar.
3. İsteyen ilanı favoriye ekler ya da başvurur; başvuru MOD-BOOKINGS'in işidir.

**Ekranlar:** SCR-006 İlanlar (arama ve filtre) · SCR-007 İlan detayı · SCR-008 İlan oluştur / düzenle · SCR-009 İlanlarım · SCR-010 Favoriler · SCR-028 Defter (ana ekran)

## 5. İş kuralları

- Talep ilanında kapasite her zaman 1'dir ve bir başvuru kabul edilince ilan kapanır; bekleyen diğer başvurular otomatik reddedilir.
- Kabul edilmiş talep rezervasyonu iptal edilirse ilan kapalı kalır; sahibi isterse yeniden açar.
- Teklif ilanında kapasite 1–99 arasındadır. Yürüyen rezervasyon sayısı kapasiteyi aşamaz; itirazlı rezervasyon yer tutmaz.
- Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur.
- Yayınlanan ilanın türü değiştirilemez.
- İlan `active` başlar. Sahibi duraklatır, kapatır ve yeniden açar; kaldırılan ilan geri açılamaz.
- Duraklatılan ilanda bekleyen başvurular kalır. Kapatılan ya da kaldırılan ilanda bekleyenler reddedilir ve iade edilir. Yürüyen işler iki durumda da sürer.
- Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde göremez ve ona başvuramaz. Tarafı olunan rezervasyonun ilanı açılmaya devam eder.
- Sahibi askıda olan ilan gizlenir; askı kalkınca önceki durumuyla geri gelir.
- Defter ekranındaki istekler, kullanıcıyla aynı bölümdeki başka öğrencilerin `active` talep ilanlarıdır; en yeni 5 tanesi, en yeni üstte.
- Yayında olmayan ilan favori listesinde görünmez; yeniden yayınlanınca geri gelir.

## 6. Backend iletişimi

- İlan ve favori işlemleri: RLS ile korunan tablo sorguları.
- Listeler: `get_listed_listings(search, university_id, department_id)`; görünürlük kuralları, metin araması, üniversite ve bölüm süzgeci bu fonksiyondadır. Kategori, tür, yapılış şekli ve fiyat aralığı sorguya süzgeç olarak eklenir; en yeni üstte, 20'şer.
- Başkasının ilanındaki dolu yer sayısı: `get_listing_active_count(listing_id)`; yalnız sayı döner.
- İlan durumu yalnız fonksiyonla değişir: `set_listing_status(listing_id, status)`. Kaldırma, şikâyet kararıyla yapılır (MOD-MODERATION).

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| İlan görme | tümü | tümü | `active` (engelleme ve askı dışında); kendi ve tarafı olduğu ilanlar her durumda | SEC-027 |
| Favoriler | kendi | kendi | kendi | SEC-022 |
| İlan oluşturma ve düzenleme | kendi | kendi | kendi | SEC-001 |
| İlan kaldırma | ✓ | ✓ | ✗ | SEC-002 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Alan sınırlarına uymayan ilan | Kaydedilmez |
| Yüz yüze ilanda konum boş | Kaydedilmez |
| Başkasının ilanını düzenleme denemesi | Reddedilir |
| Yayınlanmış ilanın türünü değiştirme denemesi | Reddedilir |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS → ilana yapılan başvuruyu yönetir, kapasiteyi ve kapanmayı belirler.
- MOD-MODERATION → ilanı kaldırır; engelleme görünürlüğü etkiler.

## 10. Test senaryoları

- [ ] Mutlu yol: ilan açılır, aramada bulunur, favoriye eklenir
- [ ] Başkasının ilanını düzenleme denemesi backend tarafından reddedilir
- [ ] Kapatılan ilanda bekleyen başvurular iade edilir, yürüyen iş sürer
- [ ] Sahibi, kaldırılan ilanı yeniden açamaz; backend reddeder
- [ ] Engellenen kullanıcı ilanı göremez
