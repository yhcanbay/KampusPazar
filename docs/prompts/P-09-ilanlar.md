---
id: P-09
baslik: İlanlar ve başvuru
durum: aktif
rev: 15
kod_rev: 15
son_karar: D-128
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@85
  - docs/06-authentication-authorization.md@9
  - docs/modules/listings.md@6
kapsar: [MOD-LISTINGS, FR-030, FR-031, FR-032, FR-033, FR-034, FR-040, FR-045, FR-075, SCR-006, SCR-007, SCR-008, SCR-009, SEC-001, SEC-017, SEC-027, ARCH-013]
onkosul: [P-07, P-08]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/models/category.dart
  - frontend/lib/models/listing.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/lib/screens/listings/apply_sheet.dart
  - frontend/lib/screens/listings/filter_sheet.dart
  - frontend/lib/screens/listings/listing_detail_screen.dart
  - frontend/lib/screens/listings/listing_fields.dart
  - frontend/lib/screens/listings/listing_form_screen.dart
  - frontend/lib/screens/listings/listing_list_item.dart
  - frontend/lib/screens/listings/listings_screen.dart
  - frontend/lib/screens/listings/my_listings_screen.dart
  - frontend/lib/screens/profile/profile_header.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/screens/profile/user_profile_screen.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/auth_service.dart
  - frontend/lib/services/booking_service.dart
  - frontend/lib/services/listing_service.dart
  - frontend/lib/state/app_state.dart
  - frontend/lib/theme/app_theme.dart
  - frontend/lib/widgets/app_segment.dart
  - frontend/lib/widgets/app_select.dart
  - frontend/lib/widgets/list_item.dart
  - frontend/lib/widgets/paged_list.dart
  - frontend/lib/widgets/primary_button.dart
  - frontend/test/screens/listings/listing_detail_screen_test.dart
  - frontend/test/screens/listings/listing_form_screen_test.dart
  - frontend/test/screens/listings/listings_screen_test.dart
  - frontend/test/screens/listings/my_listings_screen_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_booking_service.dart
  - frontend/test/support/fake_listing_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/widgets/app_components_test.dart
  - supabase/migrations/20261229000200_listings.sql
  - supabase/tests/070_listings.sql
---

# P-09 — İlanlar ve başvuru

<!-- PROMPT:BASLANGIC -->

## 1. Görev

İlanları listeleme, arama, filtreleme, ilan detayı, ilan verme ve düzenleme, İlanlarım ve başvuru penceresini yaz. Liste fonksiyonu `get_listed_listings` bu promptta, ilan durumu ve başvuru fonksiyonları P-08'dedir.

## 2. Bağlam

**[MOD-LISTINGS]** İlanlar ikinci sekmedir. Öğrenci burada yardım arar ya da yardım edebileceği istekleri bulur; detaydan başvurur. Başvurudan sonrası rezervasyon ekranlarında (P-10) ve sohbette (P-11) sürer.

## 3. Veri modeli

Tablolar P-03'tedir: `listings`, `categories`, `universities`, `profiles`, `bookings`.

**Dart sınıfları:** `Listing(id, ownerId, type, categoryId, title, description, price, capacity, deliveryMode, locationText, status, createdAt, owner)`, `ListingOwner(id, fullName, avatarUrl, ratingAvg, ratingCount, departmentName, classYear)`, `Category(id, parentId, name, sortOrder)`, `ListingFilter(categoryId, deliveryMode, universityId, minPrice, maxPrice)`.

Kategoriler uygulama açıkken bir kez okunur ve bellekte tutulur. Alt kategori "Dersler › Matematik" diye yazılır; yalnız seçim penceresindeki listede, ana kategorisinin altında girintili "Matematik" olarak durur.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `Listing` | `frontend/lib/models/listing.dart` | `String id, ownerId, categoryId, title, description`; `int price, capacity`; `String? locationText`; `DateTime createdAt`; `ListingType type`; `DeliveryMode deliveryMode`; `ListingStatus status`; `ListingOwner owner` |
| `ListingOwner` | `frontend/lib/models/listing.dart` | `String id, fullName, departmentName`; `String? avatarUrl`; `double ratingAvg`; `int ratingCount, classYear` |
| `Category` | `frontend/lib/models/category.dart` | `String id, name`; `String? parentId`; `int sortOrder` |
| `ListingFilter` | `frontend/lib/models/listing.dart` | `String? categoryId, universityId`; `DeliveryMode? deliveryMode`; `int? minPrice, maxPrice` |

## 4. İş kuralları

### [FR-030] İlan oluşturma

Öğrenci teklif ya da talep ilanı açar.

- Girilen bilgiler: tür, başlık, açıklama, kategori, kredi, kapasite, yapılış şekli ve konum metni.
- Yapılış şekli: `online` (uzaktan), `in_person` (yüz yüze), `both` (ikisi de).
- Konum metni `in_person` ve `both` için zorunludur.
- İlana bir ana kategori ya da alt kategori seçilir (ör. "Dersler" ya da "Dersler › Matematik").
- İlan kaydedildiği anda yayına girer (`active`); taslak olarak kaydetme yoktur.
- Yayınlanan ilanın türü değiştirilemez; alıcı ve satıcı türden belirlenir. Diğer bilgiler düzenlenebilir.
- Kaydedildiği hâlde yanıtı gelmeyen ilan yeniden gönderilince ikinci ilan oluşmaz; formdaki son içerik aynı ilana yazılır (ARCH-010).

### [FR-032] İlan fiyatı

İlan fiyatı 1–2.147.483.647 arasında bir tam sayıdır.

### [FR-075] Arama ve filtre

İlanlar metin, kategori, tür, yapılış şekli, üniversite ve fiyat aralığına göre aranır.

- Yalnız `active` ilanlar listelenir; sahibi askıda olan ilan listelenmez.
- Sonuçlar en yeni ilan üstte olacak biçimde sıralanır ve 20'şer yüklenir.
- "Uzaktan" ya da "Yüz yüze" filtresi, yapılış şekli `both` olan ilanları da getirir.
- Başlangıçta üniversite filtresi seçili değildir; bütün üniversitelerin ilanları listelenir.
- Ana kategori filtresi, alt kategorilerindeki ilanları da getirir.
- Metin araması ilanın başlığına ve açıklamasına bakar; büyük ve küçük harf ayırmaz (İ/i ve I/ı dahil).

**[FR-031] Kapasite:** Teklif ilanında kontenjan 1–99 arasında bir tam sayıdır. En az 1'i P-03'teki tablo kısıtı, 99 üst sınırını bu promptun migration'ındaki `listings_capacity_max_check` kısıtı (`capacity <= 99`) denetler. Talep ilanında alan gösterilmez ve 1 gönderilir. Dolu yer sayısı `get_listing_active_count`'tan gelir. Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur.

**[FR-033] Görünürlük:** Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde göremez. Tarafı olunan rezervasyonun ilanı, engelleme ya da askı olsa da açılır. Kendi ilanında başvuru düğmesi yoktur.

**[FR-034] Durum:** İlan sahibi ilanını duraklatır, kapatır, yeniden açar: "Duraklat" `active` → `paused`, "Yayınla" `paused` → `active`, "Kapat" `active` ya da `paused` → `closed`, "Yeniden aç" `closed` → `active`. `accepted` ya da `delivered` rezervasyonu olan talep ilanında "Yeniden aç" seçeneği pasiftir; bu, `get_listing_active_count` değerinin 0'dan büyük olmasından anlaşılır.

**[FR-040] Emanet:** Teklif ilanında kredi başvuru anında, talep ilanında kabul anında ayrılır; başvuru penceresi bunu söyler.

**[FR-045] Fiyat:** Başvuruyla birlikte ekranda görünen fiyat gönderilir. Kesinti önizlemesi `floor(fiyat × oran / 100)` ile hesaplanır.

**`public.get_listed_listings(p_search text default null, p_university_id uuid default null, p_department_id uuid default null)`** → `setof public.listings`; `stable`, `security definer`. Döndürdüğü ilanlar: `active`, sahibi `active` ve çağıranla sahibi arasında engelleme olmayanlar. Çağıranın kendi ilanları da gelir. `p_search` kırpılınca boş değilse yalnız `private.tr_lower(title)` ya da `private.tr_lower(description)` içinde `private.tr_lower(p_search)` geçenler; arama harfi harfinedir (`%` ve `_` özel anlam taşımaz). `p_university_id` doluysa yalnız sahibi o üniversitede, `p_department_id` doluysa yalnız sahibi o bölümde olan ilanlar gelir. Diğer süzgeçler ve sıralama istemcinin sorgusuna eklenir.

**İşlem anahtarı:** P-07’deki `newUuid()` (`lib/services/uuid.dart`) ile üretilir. Anahtar, yeni ilan formu açılınca bir kez üretilir ve ilanın `id`'si olarak gönderilir; içerik değişse de yeniden denemede aynı kalır. `alreadyExists` hatası "ilan önceki denemede kaydedildi" demektir: formdaki son içerik aynı `id` ile `update` çağrısıyla gönderilir, o da başarılıysa ilan yayınlanmış sayılır. `update` başarısız olursa form korunur ve hata UX-007'ye göre gösterilir.

## 5. Ekranlar

Kredi alanı pozitif tam sayı ve en çok 2.147.483.647. Üst sınır ihlalinde alan altında "Kredi tutarı desteklenen sınırı aşıyor." gösterilir ve kayıt gönderilmez.

### İlanlar (SCR-006)

- **Ölçü ve hizalama:** Üst çubuğun altında arama alanı ve filtre düğmesi aynı 48 dp yüksekliğinde. Filtre eylemi sağda, arayla 8 dp. Tür seçici arama sırasının 12 dp altında tam genişliktedir. Satırlar kenar notlu. Filtre düğmesi CMP-BUTTON-SECONDARY görünümünde 48 × 48 dp karedir; içinde yalnız simge bulunur. İlan ver düğmesi CMP-BUTTON-PRIMARY görünümündedir; adının solunda, `space.sm` boşlukla `add` simgesi bulunur. Sağ altta, alt menünün üzerinde, içeriğin üstünde yüzer; sağ ve alt kenara `space.lg` uzaktır. Listenin sonunda 80 dp boşluk kalır; düğme son satırı örtmez. Filtre penceresindeki iki kredi alanı eşit genişlikte ve 12 dp aralıklıdır.

- **Yerleşim:** Üst çubuk "İlanlar" ve zil · arama alanı "İlanlarda ara", yanında filtre düğmesi (seçili filtre sayısı rozetle) · CMP-SEGMENT: Hepsi / İstekler / Teklifler · CMP-LIST-ITEM listesi · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Uzaktan", altında "Selin Koç · ★ 4,8". Puanı olmayan kullanıcıda yalnız ad.
- **Filtre penceresi:** "Filtrele" · Kategori (seçim; SCR-008'deki liste; başlangıçta "Bütün kategoriler") · Yapılış şekli (Hepsi / Uzaktan / Yüz yüze) · Üniversite (seçim; başlangıçta "Bütün üniversiteler") · En az kredi, En çok kredi · ikincil [Temizle], [Uygula]. Hatalar, ilgili kredi alanının altında: "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kredi tutarı desteklenen sınırı aşıyor." · en az kredide "En az kredi, en çok krediden büyük olamaz." Hata varken filtre uygulanmaz ve pencere açık kalır.
- **Arama:** klavyedeki ara tuşuna basınca çalışır; alan boşken basılırsa arama kalkar. Seçili filtrelerle birlikte uygulanır.
- **Boş:** sonuç yoksa "Aramana uyan ilan yok." ve [Filtreleri temizle]; hiç ilan yoksa "Henüz ilan yok." ve [İlan ver].

- **Sınıf:** `ListingsScreen` (2. sekme) · **Erişim:** oturum açmış herkes. Zil P-13'te eklenir.
- Satıra dokununca SCR-007, [+ İlan ver] ve boş durumdaki [İlan ver] SCR-008 açılır. Kredi CMP-CREDIT ile sağdadır; kenar notu ilanın yayın tarihidir.
- Boş durum ayrımı: arama ya da filtre (CMP-SEGMENT seçimi dahil) etkinse "Aramana uyan ilan yok.", değilse "Henüz ilan yok.". [Filtreleri temizle] aramayı, filtreleri ve seçimi başlangıca döndürür.
- Filtre sayısı: kategori, yapılış şekli, üniversite, en az ve en çok kredi alanlarından dolu olanların sayısı (en çok 5). [Temizle] penceredeki alanları boşaltır; uygulamak için [Uygula] gerekir.
- `AppState.openListings({type})` bu sekmeyi seçer ve CMP-SEGMENT'i verilen türe getirir; arama ve filtreleri temizler.

### İlan detayı (SCR-007)

- **Ölçü ve hizalama:** Tür ve zaman satırından 8 dp sonra başlık ve kredi aynı üst hizadadır, araları 12 dp. Başlık alanı genişleyip satıra bölünür. Bilgi satırları sol etiket ve sağ değer kullanır, açıklama bunların altında ayrı bölümdür. Bölümler 16 dp arayla, kişi satırında avatar ile metin 12 dp arayla yerleşir. Alt eylem tam genişliktedir. Başvuruda tutar özeti, not ve eylemler aynı CMP-SHEET akışında görünür.

- **Yerleşim:** Üst çubuk "İlan", sağda favori (kalp) ve üç nokta · "Teklif · Bugün 12.10" · başlık (`text.title`) ve CMP-CREDIT · Kategori, Yapılış şekli, Konum, Kontenjan ("3 kişi, 1 yer dolu") satırları · Açıklama · ilan sahibi satırı: CMP-AVATAR, ad, "★ 4,8 (12) · Matematik, 4. sınıf", hiç değerlendirmesi yoksa "Henüz değerlendirme yok · Matematik, 4. sınıf" (SCR-018'i açar) · altta sabit ana düğme.
- **Görünmeyen satırlar:** uzaktan ilanda Konum, istek ilanında Kontenjan. İlan sahibi favori düğmesini görmez; moderatörün kaldırdığı ilanda düğme kimsede yoktur. Duraklatılmış ve kapalı ilanda düğme görünür.
- **Durum adı:** duraklatılmış ve kapalı ilanda ilk satırın sonuna eklenir: "Teklif · Bugün 12.10 · Kapalı".

| Kim bakıyor | Ana düğme | Üç nokta menüsü |
|---|---|---|
| Başkası, teklif ilanı | [Başvur] | Şikâyet et |
| Başkası, istek ilanı | [Yardım etmek istiyorum] | Şikâyet et |
| Açık rezervasyonu olan | [Başvurunu gör] → SCR-012 | Şikâyet et |
| İlan sahibi | [Düzenle] | Duraklat ya da Yayınla · Kapat ya da Yeniden aç |
| İlan sahibi, kaldırılan ilan | yok | yok |
| Başkası, yayında olmayan ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | Şikâyet et |
| Başkası, moderatörün kaldırdığı ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | yok |

- **Kapatma onayı:** "İlan kapatılsın mı? Bekleyen başvurular reddedilir."
- **Durumlar:** kaldırılan ilanda sahibine "Bu ilan moderatör tarafından kaldırıldı."; artık görünmeyen ilanda "Bu ilan artık yayında değil." ve [İlanlara dön].
- **Başvuru penceresi, teklif:** "Başvur: {başlık}" · "Bakiyenden **30 kredi** ayrılır ve iş bitene kadar emanette bekler. Başvurun kabul edilmezse geri döner." · "Başvurudan sonra bakiyen: 210 kredi" · Not (isteğe bağlı), 0/500 · [Başvur, 30 kredi]. Bakiye yetmiyorsa düğme pasiftir: "Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor."
- **Başvuru penceresi, istek:** "Başvur: {başlık}" · "Kabul edilirsen ve iş tamamlanırsa 36 kredi alırsın (40 kredi, %10 kesinti)." · Not (isteğe bağlı) · [Başvur].
- **Kredi bu arada değiştiyse** (FR-045) başvuru açılmaz; ekran yeni krediyle yenilenir ve mesaj: "İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur."
- **İlanın durumu bu arada değiştiyse** (`state_changed`) pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir, ekran ve bakiye yenilenir. Yanıtı gelmeyen bir başvuru yeniden gönderilince de böyle olur; ilk başvuru kaydedilmişse ekran onu gösterir.
- **Mesaj:** "Başvurun gönderildi."

- **Sınıf:** `ListingDetailScreen(listingId)`.
- Favori simgesini P-18, "Şikâyet et" seçeneğini P-14, [Başvurunu gör] düğmesini P-10 ekler. Bu promptta üç nokta yalnız ilan sahibinde görünür; açık rezervasyonu olan başvuranda ana düğme yoktur.
- "Açık rezervasyon": kullanıcının bu ilanda `requested`, `accepted`, `delivered` ya da `disputed` rezervasyonu.
- İlan okunamıyorsa (sorgu boş döner) "Bu ilan artık yayında değil." ve [İlanlara dön] (İlanlar sekmesi).

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Başvur] / [Yardım etmek istiyorum] | — | — | başvuru penceresi | — |
| penceredeki [Başvur] | teklifte bakiye yeterli | `apply_booking(id, ekrandaki fiyat, not)` | pencere kapanır, "Başvurun gönderildi.", ekran ve bakiye yenilenir | `price_changed`: pencere kapanır, ekran yenilenir, FR-045 mesajı · `insufficient_balance`: bakiye yenilenir, pencere pasif düğme ve bakiye metniyle kalır · `state_changed`: pencere kapanır, UX-007 mesajı, ekran ve bakiye yenilenir · diğer: UX-007 |
| Duraklat, Yayınla, Yeniden aç | — | `set_listing_status` | ekran yenilenir | UX-007 |
| Kapat | onay penceresi, düğme [Kapat] | `set_listing_status(closed)` | ekran yenilenir | UX-007 |
| [Düzenle] | — | — | SCR-008, dolu form | — |

### İlan ver / İlanı düzenle (SCR-008)

- **Ölçü ve hizalama:** Tür seçici, alanlar ve eylemler tek sütunda. Gruplar arası 14 dp, bitişik yöntem seçenekleri tam içerik genişliğinde. Çok satırlı açıklama en az 96 dp yüksekliğinde, sayaç alanın altında sağda. Kaydet veya Yayınla tam içerik genişliğinde, klavyeyle birlikte kaydırılabilir.

- **Yerleşim:** Üst çubuk "İlan ver" ya da "İlanı düzenle" · CMP-SEGMENT: Yardım istiyorum (`request`) / Yardım ediyorum (`offer`) · Başlık, 0/80 · Kategori (seçim) · Açıklama, 0/2000 · Kredi · Kontenjan (yalnız teklifte): "Aynı anda kaç kişiye yardım edebilirsin?" · Yapılış şekli (Uzaktan / Yüz yüze / İkisi de) · Konum, örnek metin "Ör. Merkez kütüphane, 2. kat" · [Yayınla]; düzenlerken [Kaydet].
- **Kredi alanının altı:** istekte "Birini kabul ettiğinde bakiyenden ayrılır."; teklifte "Her iş tamamlanınca %10 kesintiyle hesabına geçer." (oran `platform_fee_percent`).
- **Başlangıç değerleri:** yeni ilanda "Yardım istiyorum" ve "Uzaktan" seçili, kontenjan 1'dir.
- **Davranış:** "Uzaktan" seçilince Konum gizlenir. Düzenlerken tür değiştirilemez. Kategori listesinde ana kategori ve altında girintili alt kategorileri durur; ikisi de seçilebilir. Seçilen alt kategori "Dersler › Matematik" diye yazılır.
- **Hatalar:** "Başlık 5–80 karakter olmalı." · "Açıklama 20–2000 karakter olmalı." · "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kontenjan 1–99 arasında bir tam sayı olmalı." · "Konumu yaz." · "Bu alanı doldur."
- **Mesajlar:** "İlanın yayında." · "İlanın güncellendi."
- **Yayınlanınca** formun yerine yeni ilanın detayı (SCR-007) açılır.
- **Yeniden gönderme:** Yeni ilanda ilk gönderimden sonra tür seçimi pasif olur. İlan önceki denemede kaydedildiyse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa "İlanın yayında." gösterilir (ARCH-010).

- **Sınıf:** `ListingFormScreen(listing)`; `listing` boşsa yeni ilan. Alan adları: "Başlık", "Kategori", "Açıklama", "Kredi", "Kontenjan", "Yapılış şekli", "Konum".
- Düzenlerken tür seçimi görünür ama pasiftir.
- Konum en çok 100 karakterdir ve "Yüz yüze" ile "İkisi de"de zorunludur; "Uzaktan" seçiliyken boş gönderilir.
- "İlanın yayında." mesajı açılan ilan detayında gösterilir. [Kaydet] SCR-007'ye döner ve "İlanın güncellendi." gösterir.
- Kaydederken ilan kaldırılmışsa (güncelleme 0 satır etkilerse) form kapanır, ilan detayı güncel hâliyle açılır ve "Bu arada durum değişti. Ekran yenilendi." orada görünür. Yeni ilanın yeniden gönderilmesinde de böyledir.
- Kapasite güncellemesi `capacity_full` ile reddedilirse form sayfada ve girilen bütün değerler korunur. Kontenjan alanının altında "Kontenjan, süren iş sayısından az olamaz." yazılır. Bu kural zaman aşımından sonra yapılan güncellemede de geçerlidir.

### İlanlarım (SCR-009)

- **Ölçü ve hizalama:** Kenar notlu satırda durum ve başvuru/kontenjan metni başlığın altına açılır. Kredi, satırın üstüne hizalıdır (CMP-LIST-ITEM). Liste satırları kayar. İlan ver düğmesi ve listenin sonundaki boşluk SCR-006'daki gibidir; düğme güvenli alanın üstünde durur.

- **Yerleşim:** Üst çubuk "İlanlarım" · CMP-LIST-ITEM listesi, en yeni ilan üstte, 20'şer · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Yayında", altında varsa "2 başvuru bekliyor" ve teklifte "Kontenjan: 3 kişi, 2 yer dolu".
- **Davranış:** Satır SCR-007'yi açar; düzenleme ve durum değiştirme oradadır.
- **Boş:** "Henüz ilanın yok." ve [İlan ver].

- **Sınıf:** `MyListingsScreen` · **Giriş noktası:** Profil menüsünde "Kredi hareketleri"nin altındaki "İlanlarım" satırı; bu prompt ekler.
- Bütün durumlardaki ilanlar görünür. Bekleyen başvuru yoksa o satır, talep ilanında kontenjan satırı yoktur. Boş durum simgesi `search_off`.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-006 | A ve B ilanları; filtrede Dersler, Yüz yüze, alt sınır 10 ve üst 40; ayrı boş sonuç ve ilk hata |
| SCR-007 | A ilanı, Selin sahibi; Elif başvuran görünümü. Başvuru penceresinde not “İntegral çalışmak istiyorum.”; ayrı ilan sahibi ve bulunamadı |
| SCR-008 | İstek formu “Java ödevinde hata ayıklama”, açıklama “Döngüyü birlikte inceleyelim.”, fiyat 20, Uzaktan; teklif ve düzenleme varyantı |
| SCR-009 | Elif’in B ilanı ve bir bekleyen başvuru; ayrı boş liste |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-001] İlan oluşturma ve düzenleme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-017] Üniversite, bölüm, kategori ve oyun listelerini okuma | ✓ | ✓ | ✓ |
| [SEC-027] İlan görme | tümü | tümü | `active` ilanlar (sahibi askıda olan ve aralarında engelleme olan kişinin ilanı hariç); kendi ilanları ve tarafı olduğu rezervasyonun ilanı her durumda |

- **İstemci:** düzenleme ve durum menüsü yalnız ilan sahibinde görünür.
- **Backend (zorunlu):** P-04'teki `listings` politikaları ve sütun izinleri (`type` ve `status` istemciden yazılamaz); durum yalnız `set_listing_status` ile değişir.
- **Yetkisiz deneme:** reddedilir; listede ve detayda başkasının ilanı için böyle bir düğme yoktur.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `ListingService.fetchListing(String id) → Future<Listing?>`; `fetchCategories() → Future<List<Category>>`. İlanda `owner:profiles!owner_id` tekil nesnedir; `favorites` üzerinden ikinci bir ilişki bulunduğu için sütun adı yazılır.

`ListingService` (`lib/services/listing_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `search(text, type, filter, offset)` | `rpc get_listed_listings(p_search, p_university_id)` + sahibinin adı ve puanı; süzgeçler: `type`, `category_id` (ana kategoride kendisi ve alt kategorileri), `delivery_mode` (Uzaktan: `online`, `both`; Yüz yüze: `in_person`, `both`), `price` aralığı | `created_at` azalan, sonra `id` azalan; 20'şer |
| `fetchListing(id)` | `listings` + sahibinin kimlik bölümü bilgileri | — |
| `fetchActiveCount(id)` | `rpc get_listing_active_count` | — |
| `fetchMyOpenBooking(listingId)` | `bookings`, `applicant_id` kendisi, açık durumlar | — |
| `create(listing)` · `update(listing)` | `listings` ekleme · güncelleme | — |
| `setStatus(id, status)` | `rpc set_listing_status` | — |
| `fetchMine(offset)` | `listings`, `owner_id` kendisi; aynı sayfanın `requested`, `accepted`, `delivered` rezervasyonları ek sorguyla sayılır | `created_at` azalan, sonra `id` azalan; 20'şer |
| `fetchCategories()` | tablo okuma; `sort_order` | — |

Üniversiteler P-05'teki `AuthService.fetchUniversities()`, kesinti oranı P-06'daki `EconomyService.fetchSettings()` sonucunun `platform_fee_percent` anahtarı ile okunur.

`BookingService` (`lib/services/booking_service.dart`): bu promptta yalnız `apply(listingId, price, note)` → rezervasyon kimliği.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter`. UUID için paket eklenmez.
- Migration dosyası: `20261229000200_listings.sql`.
- Liste satırı (`ListingListItem`) ayrı bir bileşendir; Favoriler (P-18) onu kullanır.

## 9. Kapsam dışı

- Taslak ilan, ilana görsel ekleme, sıralama seçeneği.
- Favoriler (P-18), şikâyet (P-14), rezervasyon ekranları (P-10), Defter ekranı (P-13), ilan kaldırma (P-14).

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/listings/listings_screen_test.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`, `frontend/test/screens/listings/listing_form_screen_test.dart`, `frontend/test/screens/listings/my_listings_screen_test.dart`.

- `supabase/migrations/20261229000200_listings.sql`, `supabase/tests/070_listings.sql`
- `lib/models/listing.dart`, `category.dart`; `lib/services/listing_service.dart`, `booking_service.dart`; `lib/screens/listings/` (4 ekran, `listing_list_item.dart`, `apply_sheet.dart`, `filter_sheet.dart`); güncellenmiş `main.dart`, `app_state.dart`, `app_services.dart`, `home_shell.dart`, `profile_screen.dart`
- Güncellenmiş ortak bileşenler: `list_item.dart` (ikincil satırda yıldız simgesi: `Icons.star`, 16 birim), `paged_list.dart` (listenin sonundaki boşluk), `primary_button.dart` (düğme adının solunda simge), `app_select.dart` (seçilen alt kategorinin alandaki adı)
- Testler: `test/screens/listings/`; güncellenen bileşen, ortak durum ve profil menüsü için ilgili test dosyaları; `test/support/` altında sahte `ListingService` ve `BookingService`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

Sınır verileri: 1 ve 2147483647 geçerli fiyat. 2147483648 girilince alan altında "Kredi tutarı desteklenen sınırı aşıyor." gösterilir ve kayıt gönderilmez.

Backend kabul maddelerini pgTAP ile doğrula. Ardından Flutter analizini, ilgili widget testlerini ve elle senaryoları tamamla. Her aşamanın sonuçlarını çalıştırma günlüğünde ayrı ver.

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-030 AC1] Alan sınırlarına uyan ilan oluşur ve sahibinin ilanları arasında görünür. | widget testi |
| 2 | [FR-030 AC2] Yüz yüze ilan konum metni olmadan kaydedilemez. | widget testi |
| 3 | [FR-032 AC1] 0, negatif ya da ondalıklı fiyatla ilan kaydedilemez. | widget testi |
| 4 | [FR-030 AC3] Yayınlanmış ilanın türünü değiştirme denemesi backend tarafından reddedilir. | pgTAP |
| 5 | [FR-033 AC1] Kullanıcının kendi ilanına başvurusu backend tarafından reddedilir. | pgTAP |
| 6 | [FR-033 AC2] A, B'yi engellediğinde A'nın ilanları B'ye, B'nin ilanları A'ya listelenmez. | pgTAP |
| 7 | [FR-033 AC3] Süren rezervasyonları varken A, B'yi engellerse B o rezervasyonun ilanını açabilir; aynı ilanı İlanlar listesinde göremez. | pgTAP |
| 8 | [FR-034 AC1] Duraklatılan ilan aramada görünmez ve başvuru almaz; bekleyen başvurusu `requested` kalır. | pgTAP (`get_listed_listings`) |
| 9 | [FR-075 AC1] Birden fazla filtre seçildiğinde yalnız hepsine uyan ilanlar listelenir. | pgTAP, widget testi |
| 10 | [FR-075 AC2] 45 ilan olduğunda ilk yüklemede en yeni 20 ilan gelir; sonraki yüklemeler 20 ve 5 ilan getirir. | pgTAP, widget testi |
| 11 | [FR-075 AC3] "Uzaktan" filtresinde `online` ve `both` ilanlar gelir, `in_person` ilanlar gelmez. | pgTAP |
| 12 | [FR-075 AC4] "Dersler" filtresinde hem "Dersler" hem "Dersler › Matematik" kategorisindeki ilanlar gelir. | pgTAP |
| 13 | [FR-075 AC5] Başlığı "İngilizce konuşma pratiği" olan ilan, "ingilizce" ve "PRATİĞİ" aramalarında gelir. | pgTAP |
| 14 | [FR-040 AC2] Bakiyesi 20 olan öğrencinin 30 kredilik teklif ilanına başvurusu reddedilir. | widget testi (sahte servis hatası) |
| 15 | [FR-045 AC3] Başvuran ekranda 30 kredi görürken ilan sahibi fiyatı 50 yaparsa başvuru açılmaz ve bakiye değişmez. | widget testi (sahte servis hatası) |
| 16 | [T1] ROLE-STUDENT: Kendi ilanını düzenler → izin verilir | pgTAP |
| 17 | [T2] ROLE-STUDENT: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 18 | [T18] ROLE-STUDENT: Moderatörün kaldırdığı ilanını yeniden açar → reddedilir (fonksiyon) | pgTAP |
| 19 | [T39] ROLE-ADMIN: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 20 | 40 kredilik istekte başvuru penceresi %10 kesintiyle 36 kredi yazar | widget testi |
| 21 | Bakiyesi 20 olan kullanıcı 30 kredilik teklifte pasif [Başvur] ve "Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor." görür | widget testi |
| 22 | "Yayınla" zaman aşımına uğrayıp yeniden denenince tek ilan oluşur | widget testi, elle |
| 23 | Arama metni "%" olan sorgu, başlığında "%" geçmeyen ilanları getirmez | pgTAP |
| 24 | [FR-030 AC4] Kaydedildiği hâlde yanıtı gelmeyen ilan, içeriği değiştirilip yeniden gönderilince tek ilan vardır ve son içeriği taşır. | widget testi (sahte servis: önce zaman aşımı, sonra `alreadyExists`), elle |
| 25 | Yeni ilanda [Yayınla]'ya ilk basıştan sonra gönderim başarısız olursa tür seçimi pasif kalır, diğer alanlar değiştirilebilir | widget testi |
| 26 | [FR-031 AC6] Kapalı istek ilanında dolu yer sayısı 1 iken sahibinin menüsünde "Yeniden aç" pasiftir ve istek gönderilmez; 0 iken seçilebilir | widget testi |
| 27 | Kaydetme `capacity_full` döndürünce SCR-008 açık kalır, girilen değerler korunur ve kontenjan alanında "Kontenjan, süren iş sayısından az olamaz." görünür. | widget testi |
| 28 | [FR-075 AC6] Üniversite seçilince yalnız sahibi o üniversitede olan ilanlar gelir. | pgTAP, widget testi |
| 29 | [FR-031 AC8] Teklif ilanı 0 ya da 100 kapasiteyle kaydedilemez; 1 ve 99 kabul edilir. | pgTAP, widget testi |
| 30 | `p_department_id` verilince yalnız sahibi o bölümde olan ilanlar gelir; başka üniversitedeki aynı adlı bölüm sayılmaz | pgTAP |
| 31 | Kaydederken ilan kaldırılmışsa form kapanır; ilan detayı "Bu ilan moderatör tarafından kaldırıldı." ve "Bu arada durum değişti. Ekran yenilendi." ile açılır | widget testi |
| 32 | Başvuru `state_changed` döndürünce pencere kapanır, mesaj görünür, ilan ve bakiye yeniden okunur | widget testi |
| 33 | Filtrede en az kredi 0, 2147483648 ya da en çok krediden büyükken [Uygula] ilgili hatayı gösterir; pencere açık kalır ve liste yeniden sorgulanmaz | widget testi |
| 34 | Listenin sonuna kaydırılınca son satır [+ İlan ver] düğmesinin altında kalmaz | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | İlan detayında durum adı ve favori düğmesi, yeni ilan formunun başlangıç değerleri |
| 3 | 2026-12-20 | D-010 | Yayınlanan ilanın detayı açılır; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yeniden denenen ilanda `alreadyExists` |
| 5 | 2026-12-23 | D-022, D-023 | İçeriği değişen ilanın yeniden gönderilmesi; "Yeniden aç" seçeneğinin pasifliği ve testi |
| 6 | 2026-12-25 | — | Modül kimliği |
| 7 | 2026-12-25 | D-26 | Kontenjan düzenlemesi ve hata metni |
| 8 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 9 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 10 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 11 | 2026-12-28 | — | `newUuid()` P-07’de yazılır |
| 12 | 2026-12-30 | D-078, D-079, D-080, D-081, D-082, D-083 | Üniversite ve bölüm parametreleri, kontenjan sınırı, kaldırılan ilanda form, liste düğmeleri, başvuruda bakiye, filtre hataları; çıktı listesi ve okuma servisleri |
| 13 | 2026-12-30 | D-084 | İstekte başvuru penceresinin başlığı; değerlendirmesi olmayan ilan sahibi |
| 14 | 2027-01-01 | D-112 | Kaldırılan ilanda "Şikâyet et" yoktur; seçeneği P-14 ekler |
| 15 | 2027-01-01 | D-126 | Kaldırılan ilanda favori düğmesi yoktur; düğmeyi P-18 ekler |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-30 — rev 13 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261229000200_listings.sql`, `supabase/tests/070_listings.sql`, `frontend/lib/` (`screens/listings/`, `models/`, `services/`, `state/app_state.dart`, `theme/app_theme.dart`, `widgets/`, `home_shell.dart`, `screens/profile/`, `main.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` sekiz migration'ı hatasız uyguladı · pgTAP: 957/957 geçti (P-09 63) · `flutter analyze` temiz, `flutter test` 416/416. Dart kodu 57 ayrı yerde geçici olarak bozuldu; ilk denemede kaçan üçü için teste denetim eklendi ve üçü de yakalandı. Migration'ın bozulmuş sürümlerinin hepsi yakalandı. Servisler yerel Auth ve geçici PostgREST (v16.6) ile uçtan uca denendi: tekrarlanan anahtar, güncelleme, başkasının ilanı, bütün süzgeçler, "%" ve "_" araması, 45 ilanın üç sayfası, başvuru ve retleri, başvuru sayıları, durum değişiklikleri, kaldırılan ilan, askı. Uygulama Android öykünücüsünde yerel sunucuyla denendi: ilan kaydedildikten sonra yanıtı kesilen [Yayınla], içeriği değiştirilip yeniden gönderilince tek ilan ve son içerik kaldı; arama, başvuru ve klavye açıkken iki pencere. Ekranlar 360 × 800'de ve %130 yazı boyutunda görüntüyle denetlendi. Deneme verisi ve geçici sürüm silindi. Telefonda ve bulut projesinde denenmedi.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Promptta yazmayan üç görünüm ayrıntısını kullanıcı onayladı (ne) → D-085: pasif CMP-SEGMENT %40 opaktır; menüdeki pasif seçeneğin metni `color.text-secondary` rengindedir; üç nokta düğmesinin ekran okuyucu adı "Diğer seçenekler"dir. Üniversite ve bölüm okuması askı hatasını bildirmiyordu; `AuthService` düzeltildi (nasıl). Çıktı listesinde olmayan dosyalar: kategori seçenekleri ile kredi ve kontenjan metninin okunması `listing_fields.dart`'ta ortaktır; yıldız boyutu profil ekranlarından `list_item.dart`'a taşındı; `app_segment.dart` ad ve pasif durum aldı (nasıl). Veritabanı yazmayı 8 saniyede keser; bu, istemcide bağlantı hatası değil "Bir şeyler ters gitti. Tekrar dene." olarak görünür ve ilan kaydedilmez (nasıl). "Bitince" adımı (`db push`) geliştiricidedir.

### 2026-12-30 — rev 13 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** Proje sahibinin isteğiyle `db push --linked` çalıştırıldı; bekleyen tek migration (P-09) buluta uygulandı, sekiz migration da bulutta. Fonksiyonların tanımı ve çalıştırma izinleri, tablo kısıtları ve politikalar salt okunur sorguyla yereldekiyle karşılaştırıldı: 213 tanımın hepsi aynı (satır sonu biçimi dışında). `get_listed_listings` bulutta giriş yapmış kullanıcı rolüyle çalıştı, girişsiz REST isteği reddedildi. Mevcut beş profil ve denetim eşitliği korundu; bulutta henüz ilan yok. P-08'in otomatik tamamlama görevi bulutta 17 kez hatasız çalışmış. Telefonda denenmedi.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

### 2027-01-01 — rev 14 — elle değişiklik

- **Mod:** elle (günlük): karar D-112; kod P-14 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/listings/listing_detail_screen.dart`, `frontend/lib/widgets/info_row.dart`, `frontend/lib/widgets/more_menu.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 819/819. Başkasının ilanındaki üç nokta menüsü ve şikâyet telefonda yerel sunucuyla denendi; kaldırılan ilanda menünün görünmediğini widget testi doğrular.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

### 2027-01-01 — rev 15 — elle değişiklik

- **Mod:** elle (günlük): karar D-126; kod P-18 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/listings/listing_detail_screen.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 982/982. Kalbin duraklatılmış ve kapalı ilanda göründüğünü, kendi ilanında ve kaldırılan ilanda görünmediğini widget testi doğrular.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
