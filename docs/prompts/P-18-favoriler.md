---
id: P-18
baslik: Favoriler
durum: taslak
rev: 7
kod_rev: 0
son_karar: D-111
kaynaklar:
  - docs/02-functional-requirements.md@31
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@69
  - docs/06-authentication-authorization.md@8
  - docs/modules/listings.md@6
kapsar: [MOD-LISTINGS, FR-071, SCR-010, SEC-022]
onkosul: [P-09]
cikti_dosyalari: []
---

# P-18 — Favoriler

<!-- PROMPT:BASLANGIC -->

## 1. Görev

İlan detayına favori düğmesini ekle ve Favoriler ekranını yaz. Tablo ve yetki kuralları P-03 ve P-04'te hazırdır; bu promptta veritabanı değişikliği yoktur.

## 2. Bağlam

**[MOD-LISTINGS]** Öğrenci sonra bakmak istediği ilanı kalbe dokunarak saklar; Profil'deki Favoriler'den ulaşır.

## 3. Veri modeli

Tablo P-03'tedir: `favorites` (`user_id`, `listing_id`, `created_at`).

## 4. İş kuralları

### [FR-071] Favoriler

Öğrenci ilanları favorilerine ekler, çıkarır ve favori listesini görür.

- Yayında olmayan ilan favori listesinde görünmez; yeniden yayınlanınca geri gelir.
- Liste ilanın yayın tarihine göre sıralanır; favoriye eklenme zamanı sırayı etkilemez.

- Listede yalnız `get_listed_listings()` fonksiyonunun döndürdüğü ilanlar görünür: yayında olan, sahibi askıda olmayan ve arada engelleme bulunmayanlar. Favori kaydı silinmez; ilan yeniden görünür olunca listeye döner.
- Sıralama ilanın yayın tarihine göredir, favoriye ekleme tarihine göre değil.

## 5. Ekranlar

### Favoriler (SCR-010)

- **Ölçü ve hizalama:** Dolu listede SCR-006 satır geometrisi kullanılır. Boş görünümde simge, ortalı metin ve İlanlara göz at dikey bir grup oluşturur, öğeler arasında 12 dp bulunur.

- **Yerleşim:** Üst çubuk "Favoriler" · satırlar SCR-006 ile aynıdır; en yeni ilan üstte, 20'şer.
- **Davranış:** Satır SCR-007'yi açar. İlan favoriden yalnız orada çıkarılır; listede çıkarma düğmesi yoktur.
- **Boş:** kalp simgesi, "Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün." ve [İlanlara göz at].

- **Sınıf:** `FavoritesScreen` · **Giriş noktası:** Profil menüsünde "İlanlarım" satırının altındaki "Favoriler" satırı; bu prompt ekler.
- Satır bileşeni P-09'daki `ListingListItem`'dır. [İlanlara göz at] İlanlar sekmesini açar.

**İlan detayı (SCR-007):** üst çubukta üç noktanın solunda kalp düğmesi: favoride değilse `favorite_border`, favorideyse `favorite`, rengi `color.primary`. Ekran okuyucu adı "Favorilere ekle" ya da "Favorilerden çıkar". Kendi ilanında görünmez.

| Tetikleyici | Sistem | Başarı | Hata |
|---|---|---|---|
| boş kalp | `favorites` ekleme; `alreadyExists` başarı sayılır | simge dolar | simge eski hâline döner, UX-007 |
| dolu kalp | kendi satırını silme | simge boşalır | aynı |

Simge dokununca hemen değişir; istek sürerken ikinci dokunuş yok sayılır. Mesaj gösterilmez.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-010 | Elif için önce boş favori listesi; ayrı A ilanını içeren dolu liste |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-022] Favori ekleme, çıkarma ve görme | yalnız kendi | yalnız kendi | yalnız kendi |

- **Backend (zorunlu):** P-04'teki `favorites` politikaları.

## 7. Backend iletişimi

`FavoriteService` (`lib/services/favorite_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetch(offset)` | `rpc get_listed_listings` + `favorites` iç birleştirmesi (kendi satırları) + sahibinin adı ve puanı | `created_at` azalan, 20'şer |
| `isFavorite(listingId)` · `add(listingId)` · `remove(listingId)` | `favorites` | — |

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket ve migration yok.

## 9. Kapsam dışı

- Favori klasörü, favorideki ilan değişince bildirim, listede kalp düğmesi.

## 10. Çıktı

- `lib/services/favorite_service.dart`, `lib/screens/listings/favorites_screen.dart`; güncellenmiş `app_services.dart`, `listing_detail_screen.dart`, `profile_screen.dart`
- `supabase/tests/140_favorites.sql`; `test/screens/listings/favorites_screen_test.dart`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-071 AC1] Favoriye eklenen ilan favori listesinde görünür, çıkarılınca görünmez. | pgTAP, widget testi |
| 2 | [FR-071 AC2] Aynı ilan ikinci kez eklendiğinde listede bir kez görünür. | pgTAP, widget testi |
| 3 | [FR-071 AC3] Favorideki ilan duraklatılınca listeden düşer, yeniden yayınlanınca geri gelir. | pgTAP, widget testi |
| 4 | [T26] ROLE-STUDENT: Başkasının bildirimini ya da favorisini okur → sonuç dönmez (RLS) | pgTAP |
| 5 | Bağlantı yokken kalbe dokununca simge eski hâline döner ve "İnternet bağlantını kontrol edip tekrar dene." görünür | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Favorilerin sırası ilanın yayın tarihine göredir |
| 3 | 2026-12-20 | D-010 | Favoriden çıkarma yalnız ilan detayında; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yinelenen favoride `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
