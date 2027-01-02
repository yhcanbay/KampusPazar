---
id: P-18
baslik: Favoriler
durum: aktif
rev: 8
kod_rev: 8
son_karar: D-128
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@85
  - docs/06-authentication-authorization.md@9
  - docs/modules/listings.md@6
kapsar: [MOD-LISTINGS, FR-071, SCR-010, SEC-022]
onkosul: [P-09]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/screens/listings/favorites_screen.dart
  - frontend/lib/screens/listings/listing_detail_screen.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/favorite_service.dart
  - frontend/test/screens/listings/favorites_screen_test.dart
  - frontend/test/screens/listings/listing_detail_screen_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/services/favorite_service_test.dart
  - frontend/test/services/photo_service_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_favorite_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/support/signed_in_client.dart
  - supabase/tests/140_favorites.sql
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

- **Ölçü ve hizalama:** Dolu listede SCR-006 satır geometrisi kullanılır. Boş görünüm sola hizalıdır: simge, metin ve düğme alt alta durur, araları 12 dp'dir (UX-001).

- **Yerleşim:** Üst çubuk "Favoriler" · satırlar SCR-006 ile aynıdır; en yeni ilan üstte, 20'şer.
- **Davranış:** Satır SCR-007'yi açar. İlan favoriden yalnız orada çıkarılır; listede çıkarma düğmesi yoktur.
- **Boş:** kalp simgesi, "Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün." ve [İlanlara göz at].
- **Favorilerin hiçbiri yayında değilse:** aynı simge ve düğmeyle "Favori ilanların şu an yayında değil. Yeniden yayınlanınca burada görünür."

- **Sınıf:** `FavoritesScreen` · **Giriş noktası:** Profil menüsünde "İlanlarım" satırının altındaki "Favoriler" satırı; bu prompt ekler.
- Satır bileşeni P-09'daki `ListingListItem`'dır. [İlanlara göz at] İlanlar sekmesini açar; oradaki arama ve filtreler değişmez.

**İlan detayı (SCR-007):** üst çubukta üç noktanın solunda kalp düğmesi: favoride değilse `favorite_border`, favorideyse `favorite`, rengi `color.primary`. Ekran okuyucu adı "Favorilere ekle" ya da "Favorilerden çıkar". Kendi ilanında ve moderatörün kaldırdığı ilanda görünmez; duraklatılmış ve kapalı ilanda görünür. İlanın bilgileriyle birlikte okunur ve onlarla birlikte görünür.

| Tetikleyici | Sistem | Başarı | Hata |
|---|---|---|---|
| boş kalp | `favorites` ekleme; `alreadyExists` başarı sayılır | simge dolar | simge eski hâline döner, UX-007 |
| dolu kalp | kendi satırını silme | simge boşalır | aynı |

Simge dokununca hemen değişir; istek sürerken ikinci dokunuş yok sayılır ve yenilenen ekran simgeyi geri çevirmez. Mesaj gösterilmez. İstek bitmeden Favoriler'e dönülürse liste isteğin sonucunu bekler.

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
| `fetch(offset)` | `rpc get_listed_listings` + `favorites!inner` birleştirmesi + sahibinin adı ve puanı. RLS yalnız kendi satırlarını verir; birleştirmeye `user_id` süzgeci konmaz, konursa sunucu 400 döner | `created_at` azalan, sonra `id` azalan; 20'şer |
| `hasAny()` | `favorites`, kendi satırlarından biri; yalnız liste boş gelince sorulur | — |
| `isFavorite(listingId)` · `add(listingId)` · `remove(listingId)` | `favorites` | — |

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket ve migration yok.

## 9. Kapsam dışı

- Favori klasörü, favorideki ilan değişince bildirim, listede kalp düğmesi.

## 10. Çıktı

- `lib/services/favorite_service.dart`, `lib/screens/listings/favorites_screen.dart`; güncellenmiş `main.dart`, `app_services.dart`, `listing_detail_screen.dart`, `profile_screen.dart`
- `supabase/tests/140_favorites.sql`; `test/screens/listings/favorites_screen_test.dart`, `test/services/favorite_service_test.dart` (bilgisayardaki HTTP sunucusuyla), `test/support/fake_favorite_service.dart`, `test/support/signed_in_client.dart`; güncellenen ilan detayı, profil ve ortak testler
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-071 AC1] Favoriye eklenen ilan favori listesinde görünür, çıkarılınca görünmez. | pgTAP, widget testi |
| 2 | [FR-071 AC2] Aynı ilan ikinci kez eklendiğinde listede bir kez görünür. | pgTAP, widget testi |
| 3 | [FR-071 AC3] Favorideki ilan duraklatılınca listeden düşer, yeniden yayınlanınca geri gelir. | pgTAP, widget testi |
| 4 | [T26] ROLE-STUDENT: Başkasının bildirimini ya da favorisini okur → sonuç dönmez (RLS) | pgTAP |
| 5 | Bağlantı yokken kalbe dokununca simge eski hâline döner ve "İnternet bağlantını kontrol edip tekrar dene." görünür | widget testi |
| 6 | Kalp duraklatılmış ve kapalı ilanda görünür; kendi ilanında ve moderatörün kaldırdığı ilanda görünmez | widget testi |
| 7 | Favorilerin hiçbiri yayında değilken "Favori ilanların şu an yayında değil. Yeniden yayınlanınca burada görünür.", hiç favori yokken "Henüz favori ilanın yok…" metni görünür | widget testi |

<!-- PROMPT:BITIS -->
