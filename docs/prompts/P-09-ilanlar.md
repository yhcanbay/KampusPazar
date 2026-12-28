---
id: P-09
baslik: İlanlar ve başvuru
durum: taslak
rev: 11
kod_rev: 0
son_karar: D-075
kaynaklar:
  - docs/02-functional-requirements.md@22
  - docs/03-technical-architecture.md@21
  - docs/04-database-design.md@26
  - docs/05-ui-ux-guidelines.md@41
  - docs/06-authentication-authorization.md@7
  - docs/modules/listings.md@4
kapsar: [MOD-LISTINGS, FR-030, FR-031, FR-032, FR-033, FR-034, FR-040, FR-045, FR-075, SCR-006, SCR-007, SCR-008, SCR-009, SEC-001, SEC-017, SEC-027, ARCH-013]
onkosul: [P-07, P-08]
cikti_dosyalari: []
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

Kategoriler uygulama açıkken bir kez okunur ve bellekte tutulur. Alt kategori her yerde "Dersler › Matematik" diye yazılır.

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

**[FR-031] Kapasite:** Teklif ilanında kontenjan 1 ya da daha büyük bir tam sayıdır. Talep ilanında alan gösterilmez ve 1 gönderilir. Dolu yer sayısı `get_listing_active_count`'tan gelir. Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur.

**[FR-033] Görünürlük:** Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde göremez. Tarafı olunan rezervasyonun ilanı, engelleme ya da askı olsa da açılır. Kendi ilanında başvuru düğmesi yoktur.

**[FR-034] Durum:** İlan sahibi ilanını duraklatır, kapatır, yeniden açar: "Duraklat" `active` → `paused`, "Yayınla" `paused` → `active`, "Kapat" `active` ya da `paused` → `closed`, "Yeniden aç" `closed` → `active`. `accepted` ya da `delivered` rezervasyonu olan talep ilanında "Yeniden aç" seçeneği pasiftir; bu, `get_listing_active_count` değerinin 0'dan büyük olmasından anlaşılır.

**[FR-040] Emanet:** Teklif ilanında kredi başvuru anında, talep ilanında kabul anında ayrılır; başvuru penceresi bunu söyler.

**[FR-045] Fiyat:** Başvuruyla birlikte ekranda görünen fiyat gönderilir. Kesinti önizlemesi `floor(fiyat × oran / 100)` ile hesaplanır.

**`public.get_listed_listings(p_search text default null)`** → `setof public.listings`; `stable`, `security definer`. Döndürdüğü ilanlar: `active`, sahibi `active` ve çağıranla sahibi arasında engelleme olmayanlar. Çağıranın kendi ilanları da gelir. `p_search` kırpılınca boş değilse yalnız `private.tr_lower(title)` ya da `private.tr_lower(description)` içinde `private.tr_lower(p_search)` geçenler; arama harfi harfinedir (`%` ve `_` özel anlam taşımaz). Diğer süzgeçler ve sıralama istemcinin sorgusuna eklenir.

**İşlem anahtarı:** P-07’deki `newUuid()` (`lib/services/uuid.dart`) ile üretilir. Anahtar, yeni ilan formu açılınca bir kez üretilir ve ilanın `id`'si olarak gönderilir; içerik değişse de yeniden denemede aynı kalır. `alreadyExists` hatası "ilan önceki denemede kaydedildi" demektir: formdaki son içerik aynı `id` ile `update` çağrısıyla gönderilir, o da başarılıysa ilan yayınlanmış sayılır. `update` başarısız olursa form korunur ve hata UX-007'ye göre gösterilir.

## 5. Ekranlar

Kredi alanı pozitif tam sayı ve en çok 2.147.483.647. Üst sınır ihlalinde alan altında "Kredi tutarı desteklenen sınırı aşıyor." gösterilir ve kayıt gönderilmez.

### İlanlar (SCR-006)

- **Ölçü ve hizalama:** Üst çubuğun altında arama alanı ve filtre düğmesi aynı 48 dp yüksekliğinde. Filtre eylemi sağda, arayla 8 dp. Tür seçici arama sırasının 12 dp altında tam genişliktedir. Satırlar kenar notlu. İlan ver eylemi sağ altta, alt menünün üzerinde durur. Filtre penceresindeki iki kredi alanı eşit genişlikte ve 12 dp aralıklıdır.

- **Yerleşim:** Üst çubuk "İlanlar" ve zil · arama alanı "İlanlarda ara", yanında filtre düğmesi (seçili filtre sayısı rozetle) · CMP-SEGMENT: Hepsi / İstekler / Teklifler · CMP-LIST-ITEM listesi · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Uzaktan", altında "Selin Koç · ★ 4,8". Puanı olmayan kullanıcıda yalnız ad.
- **Filtre penceresi:** "Filtrele" · Kategori (seçim; SCR-008'deki liste; başlangıçta "Bütün kategoriler") · Yapılış şekli (Hepsi / Uzaktan / Yüz yüze) · Üniversite (seçim; başlangıçta "Bütün üniversiteler") · En az kredi, En çok kredi · ikincil [Temizle], [Uygula]. Hata: "En az kredi, en çok krediden büyük olamaz."
- **Arama:** klavyedeki ara tuşuna basınca çalışır; alan boşken basılırsa arama kalkar. Seçili filtrelerle birlikte uygulanır.
- **Boş:** sonuç yoksa "Aramana uyan ilan yok." ve [Filtreleri temizle]; hiç ilan yoksa "Henüz ilan yok." ve [İlan ver].

- **Sınıf:** `ListingsScreen` (2. sekme) · **Erişim:** oturum açmış herkes. Zil P-13'te eklenir.
- Satıra dokununca SCR-007, [+ İlan ver] ve boş durumdaki [İlan ver] SCR-008 açılır. Kredi CMP-CREDIT ile sağdadır; kenar notu ilanın yayın tarihidir.
- Boş durum ayrımı: arama ya da filtre (CMP-SEGMENT seçimi dahil) etkinse "Aramana uyan ilan yok.", değilse "Henüz ilan yok.". [Filtreleri temizle] aramayı, filtreleri ve seçimi başlangıca döndürür.
- Filtre sayısı: kategori, yapılış şekli, üniversite, en az ve en çok kredi alanlarından dolu olanların sayısı (en çok 5). [Temizle] penceredeki alanları boşaltır; uygulamak için [Uygula] gerekir.
- `AppState.openListings({type})` bu sekmeyi seçer ve CMP-SEGMENT'i verilen türe getirir; arama ve filtreleri temizler.

### İlan detayı (SCR-007)

- **Ölçü ve hizalama:** Tür ve zaman satırından 8 dp sonra başlık ve kredi aynı üst hizadadır, araları 12 dp. Başlık alanı genişleyip satıra bölünür. Bilgi satırları sol etiket ve sağ değer kullanır, açıklama bunların altında ayrı bölümdür. Bölümler 16 dp arayla, kişi satırında avatar ile metin 12 dp arayla yerleşir. Alt eylem tam genişliktedir. Başvuruda tutar özeti, not ve eylemler aynı CMP-SHEET akışında görünür.

- **Yerleşim:** Üst çubuk "İlan", sağda favori (kalp) ve üç nokta · "Teklif · Bugün 12.10" · başlık (`text.title`) ve CMP-CREDIT · Kategori, Yapılış şekli, Konum, Kontenjan ("3 kişi, 1 yer dolu") satırları · Açıklama · ilan sahibi satırı: CMP-AVATAR, ad, "★ 4,8 (12) · Matematik, 4. sınıf" (SCR-018'i açar) · altta sabit ana düğme.
- **Görünmeyen satırlar:** uzaktan ilanda Konum, istek ilanında Kontenjan. İlan sahibi favori düğmesini görmez.
- **Durum adı:** duraklatılmış ve kapalı ilanda ilk satırın sonuna eklenir: "Teklif · Bugün 12.10 · Kapalı".

| Kim bakıyor | Ana düğme | Üç nokta menüsü |
|---|---|---|
| Başkası, teklif ilanı | [Başvur] | Şikâyet et |
| Başkası, istek ilanı | [Yardım etmek istiyorum] | Şikâyet et |
| Açık rezervasyonu olan | [Başvurunu gör] → SCR-012 | Şikâyet et |
| İlan sahibi | [Düzenle] | Duraklat ya da Yayınla · Kapat ya da Yeniden aç |
| İlan sahibi, kaldırılan ilan | yok | yok |
| Başkası, yayında olmayan ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | Şikâyet et |

- **Kapatma onayı:** "İlan kapatılsın mı? Bekleyen başvurular reddedilir."
- **Durumlar:** kaldırılan ilanda sahibine "Bu ilan moderatör tarafından kaldırıldı."; artık görünmeyen ilanda "Bu ilan artık yayında değil." ve [İlanlara dön].
- **Başvuru penceresi, teklif:** "Başvur: {başlık}" · "Bakiyenden **30 kredi** ayrılır ve iş bitene kadar emanette bekler. Başvurun kabul edilmezse geri döner." · "Başvurudan sonra bakiyen: 210 kredi" · Not (isteğe bağlı), 0/500 · [Başvur, 30 kredi]. Bakiye yetmiyorsa düğme pasiftir: "Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor."
- **Başvuru penceresi, istek:** "Kabul edilirsen ve iş tamamlanırsa 36 kredi alırsın (40 kredi, %10 kesinti)." · Not (isteğe bağlı) · [Başvur].
- **Kredi bu arada değiştiyse** (FR-045) başvuru açılmaz; ekran yeni krediyle yenilenir ve mesaj: "İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur."
- **Mesaj:** "Başvurun gönderildi."

- **Sınıf:** `ListingDetailScreen(listingId)`.
- Favori simgesini P-18, "Şikâyet et" seçeneğini P-14, [Başvurunu gör] düğmesini P-10 ekler. Bu promptta üç nokta yalnız ilan sahibinde görünür; açık rezervasyonu olan başvuranda ana düğme yoktur.
- "Açık rezervasyon": kullanıcının bu ilanda `requested`, `accepted`, `delivered` ya da `disputed` rezervasyonu.
- İlan okunamıyorsa (sorgu boş döner) "Bu ilan artık yayında değil." ve [İlanlara dön] (İlanlar sekmesi).

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Başvur] / [Yardım etmek istiyorum] | — | — | başvuru penceresi | — |
| penceredeki [Başvur] | teklifte bakiye yeterli | `apply_booking(id, ekrandaki fiyat, not)` | pencere kapanır, "Başvurun gönderildi.", ekran ve bakiye yenilenir | `price_changed`: pencere kapanır, ekran yenilenir, FR-045 mesajı · `insufficient_balance`: bakiye yenilenir, pencere pasif düğme ve bakiye metniyle kalır · `state_changed`, diğer: UX-007 |
| Duraklat, Yayınla, Yeniden aç | — | `set_listing_status` | ekran yenilenir | UX-007 |
| Kapat | onay penceresi, düğme [Kapat] | `set_listing_status(closed)` | ekran yenilenir | UX-007 |
| [Düzenle] | — | — | SCR-008, dolu form | — |

### İlan ver / İlanı düzenle (SCR-008)

- **Ölçü ve hizalama:** Tür seçici, alanlar ve eylemler tek sütunda. Gruplar arası 14 dp, bitişik yöntem seçenekleri tam içerik genişliğinde. Çok satırlı açıklama en az 96 dp yüksekliğinde, sayaç alanın altında sağda. Kaydet veya Yayınla tam içerik genişliğinde, klavyeyle birlikte kaydırılabilir.

- **Yerleşim:** Üst çubuk "İlan ver" ya da "İlanı düzenle" · CMP-SEGMENT: Yardım istiyorum (`request`) / Yardım ediyorum (`offer`) · Başlık, 0/80 · Kategori (seçim) · Açıklama, 0/2000 · Kredi · Kontenjan (yalnız teklifte): "Aynı anda kaç kişiye yardım edebilirsin?" · Yapılış şekli (Uzaktan / Yüz yüze / İkisi de) · Konum, örnek metin "Ör. Merkez kütüphane, 2. kat" · [Yayınla]; düzenlerken [Kaydet].
- **Kredi alanının altı:** istekte "Birini kabul ettiğinde bakiyenden ayrılır."; teklifte "Her iş tamamlanınca %10 kesintiyle hesabına geçer." (oran `platform_fee_percent`).
- **Başlangıç değerleri:** yeni ilanda "Yardım istiyorum" ve "Uzaktan" seçili, kontenjan 1'dir.
- **Davranış:** "Uzaktan" seçilince Konum gizlenir. Düzenlerken tür değiştirilemez. Kategori listesinde ana kategori ve altında girintili alt kategorileri durur; ikisi de seçilebilir. Seçilen alt kategori "Dersler › Matematik" diye yazılır.
- **Hatalar:** "Başlık 5–80 karakter olmalı." · "Açıklama 20–2000 karakter olmalı." · "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kontenjan 1 ya da daha büyük bir tam sayı olmalı." · "Konumu yaz." · "Bu alanı doldur."
- **Mesajlar:** "İlanın yayında." · "İlanın güncellendi."
- **Yayınlanınca** formun yerine yeni ilanın detayı (SCR-007) açılır.
- **Yeniden gönderme:** Yeni ilanda ilk gönderimden sonra tür seçimi pasif olur. İlan önceki denemede kaydedildiyse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa "İlanın yayında." gösterilir (ARCH-010).

- **Sınıf:** `ListingFormScreen(listing)`; `listing` boşsa yeni ilan. Alan adları: "Başlık", "Kategori", "Açıklama", "Kredi", "Kontenjan", "Yapılış şekli", "Konum".
- Düzenlerken tür seçimi görünür ama pasiftir.
- Konum en çok 100 karakterdir ve "Yüz yüze" ile "İkisi de"de zorunludur; "Uzaktan" seçiliyken boş gönderilir.
- "İlanın yayında." mesajı açılan ilan detayında gösterilir. [Kaydet] SCR-007'ye döner ve "İlanın güncellendi." gösterir.
- Düzenleme sırasında ilan kaldırıldıysa (güncelleme 0 satır etkilerse) UX-007'deki değişen kayıt kuralı uygulanır. Kapasite güncellemesi `capacity_full` ile reddedilirse form sayfada ve girilen bütün değerler korunur. Kontenjan alanının altında "Kontenjan, süren iş sayısından az olamaz." yazılır. Bu kural zaman aşımından sonra yapılan güncellemede de geçerlidir.

### İlanlarım (SCR-009)

- **Ölçü ve hizalama:** Kenar notlu satırda durum ve başvuru/kontenjan metni başlığın altına açılır. Kredi sağda ortalı durur. Liste satırları kayar. İlan ver düğmesi sağ altta ve içerikten ayrı sabit eylem alanındadır.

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

**Paylaşılan çağrılar.** `ListingService.fetchListing(String id) → Future<Listing?>`; `fetchCategories() → Future<List<Category>>`. İlanda `owner:profiles` tekil nesnedir.

`ListingService` (`lib/services/listing_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `search(text, type, filter, offset)` | `rpc get_listed_listings(p_search)` + sahibinin adı ve puanı; süzgeçler: `type`, `category_id` (ana kategoride kendisi ve alt kategorileri), `delivery_mode` (Uzaktan: `online`, `both`; Yüz yüze: `in_person`, `both`), sahibinin `university_id`'si, `price` aralığı | `created_at` azalan, sonra `id`; 20'şer |
| `fetchListing(id)` | `listings` + sahibinin kimlik bölümü bilgileri | — |
| `fetchActiveCount(id)` | `rpc get_listing_active_count` | — |
| `fetchMyOpenBooking(listingId)` | `bookings`, `applicant_id` kendisi, açık durumlar | — |
| `create(listing)` · `update(listing)` | `listings` ekleme · güncelleme | — |
| `setStatus(id, status)` | `rpc set_listing_status` | — |
| `fetchMine(offset)` | `listings`, `owner_id` kendisi; aynı sayfanın `requested`, `accepted`, `delivered` rezervasyonları ek sorguyla sayılır | `created_at` azalan, 20'şer |
| `fetchCategories()` · `fetchUniversities()` | tablo okuma; `sort_order` · ada göre | — |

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
- `lib/models/listing.dart`, `category.dart`; `lib/services/listing_service.dart`, `booking_service.dart`; `lib/screens/listings/` (4 ekran, `listing_list_item.dart`, `apply_sheet.dart`, `filter_sheet.dart`); güncellenmiş `app_state.dart`, `app_services.dart`, `home_shell.dart`, `profile_screen.dart`
- Testler: `test/screens/listings/`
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

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
