---
id: P-10
baslik: Rezervasyon ekranları
durum: aktif
rev: 11
kod_rev: 11
son_karar: D-116
kaynaklar:
  - docs/02-functional-requirements.md@31
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@74
  - docs/06-authentication-authorization.md@8
  - docs/modules/bookings.md@5
kapsar: [MOD-BOOKINGS, FR-040, FR-041, FR-042, FR-043, FR-044, FR-045, FR-046, SCR-011, SCR-012, SEC-003, SEC-020]
onkosul: [P-09]
cikti_dosyalari:
  - frontend/lib/models/booking.dart
  - frontend/lib/models/booking_view.dart
  - frontend/lib/models/ledger_entry.dart
  - frontend/lib/models/listing.dart
  - frontend/lib/screens/bookings/booking_detail_screen.dart
  - frontend/lib/screens/bookings/bookings_screen.dart
  - frontend/lib/screens/bookings/dispute_sheet.dart
  - frontend/lib/screens/bookings/review_sheet.dart
  - frontend/lib/screens/economy/ledger_screen.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/lib/screens/listings/listing_detail_screen.dart
  - frontend/lib/services/booking_service.dart
  - frontend/lib/state/app_state.dart
  - frontend/lib/widgets/list_item.dart
  - frontend/lib/widgets/paged_list.dart
  - frontend/lib/widgets/person_row.dart
  - frontend/lib/widgets/primary_button.dart
  - frontend/test/models/booking_test.dart
  - frontend/test/models/booking_view_test.dart
  - frontend/test/screens/bookings/booking_detail_screen_test.dart
  - frontend/test/screens/bookings/bookings_screen_test.dart
  - frontend/test/screens/economy/ledger_screen_test.dart
  - frontend/test/screens/listings/listing_detail_screen_test.dart
  - frontend/test/support/fake_booking_service.dart
---

# P-10 — Rezervasyon ekranları

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Rezervasyonlarım ve Rezervasyon detayı ekranlarını, itiraz açma ve değerlendirme pencerelerini yaz. Bütün durum geçişleri P-08'deki fonksiyonlarla yapılır; bu promptta veritabanı değişikliği yoktur.

## 2. Bağlam

**[MOD-BOOKINGS]** Rezervasyonlarım üçüncü sekmedir. Kullanıcı neyi yapması gerektiğini "Sıra sende" bölümünden görür; detayda kabul eder, teslim eder, onaylar, itiraz eder ya da değerlendirir. Detayın giriş noktaları İlan detayı, Kredi hareketleri, Sohbet ve Bildirimlerdir. İlan detayı ile Kredi hareketleri bağlantılarını bu prompt, Sohbet bağlantısını P-11, Bildirimler bağlantısını P-13 ekler.

## 3. Veri modeli

Tablolar ve durum geçişleri P-03 ve P-08'dedir: `bookings`, `escrows`, `reviews`.

**Dart sınıfları:** `Booking(id, listingId, listingTitle, listingType, listingOwnerId, listingCapacity, applicant, buyer, seller, price, feePercent, status, note, createdAt, statusChangedAt, acceptedAt, deliveredAt, completedAt, cancelledAt, disputeReason, escrow, myReview)`, `Escrow(amount, feeAmount, status, resolutionNote)`.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `Booking` | `frontend/lib/models/booking.dart` | `String id, listingId, listingTitle, listingOwnerId`; `ListingType listingType`; `ListingOwner applicant, buyer, seller`; `int listingCapacity, price, feePercent`; `BookingStatus status`; `String? note, disputeReason`; `DateTime createdAt, statusChangedAt`; `DateTime? acceptedAt, deliveredAt, completedAt, cancelledAt`; `Escrow? escrow`; `Review? myReview` |
| `Escrow` | `frontend/lib/models/booking.dart` | `int amount`; `int? feeAmount`; `EscrowStatus status`; `String? resolutionNote` |
| `LedgerEntry` | `frontend/lib/models/ledger_entry.dart` | P-06'daki alanlara eklenir: `String? bookingId`; hareket bir rezervasyona bağlıysa (`ref_type` = `booking`) `ref_id` |

## 4. İş kuralları

İstemcinin uyacağı kurallar; sonucu belirleyen P-08'deki fonksiyonlardır.

1. **[FR-040]** Teklif ilanında kredi başvuru anında, talep ilanında kabul anında emanete alınır. Talep ilanının sahibi kabul etmeden önce bakiyesinin ne olacağını görür.
2. **[FR-041]** Kabulden önce başvuran vazgeçebilir; kabulden sonra yalnız satıcı iptal edebilir. Ret, iptal ve iadede kredinin tamamı alıcıya döner.
3. **[FR-042]** Satıcı "Tamamlandı" der; kredi, alıcı "Yardımı aldım" diye onaylayınca geçer. Kesinti `floor(fiyat × oran / 100)`: 30 kredi, %10 → 27 kredi geçer.
4. **[FR-043]** Alıcı `auto_complete_hours` saat içinde yanıt vermezse iş kendiliğinden tamamlanır. Süre teslim anından başlar.
5. **[FR-044]** Alıcı `accepted` ya da `delivered` işe nedenini yazarak itiraz eder; neden 1–500 karakterdir. İtiraz nedenini ve karar gerekçesini iki taraf da görür.
6. **[FR-045]** Ekrandaki fiyat ve kesinti, ilanınki değil rezervasyona yazılmış `price_snapshot` ve `fee_percent_snapshot` değerleridir.
7. **[FR-046]** Tamamlanan işte iki taraf birbirini bir kez değerlendirir: 1–5 yıldız zorunlu, en çok 500 karakter yorum isteğe bağlı. Gönderilen değerlendirme değiştirilemez ve silinemez.

## 5. Ekranlar

### Rezervasyonlarım (SCR-011)

- **Ölçü ve hizalama:** Üst çubuk altında tam genişlikte iki eşit sekme bulunur. Grup başlıkları içerik sütunuyla sol hizalanır. Satırlarda kenar notu solda, başlık ve kişi/durum metinleri ortadaki içerikte, kredi sağda. Bölümler arasında 16 dp boşluk bulunur.

- **Yerleşim:** Üst çubuk "Rezervasyonlarım" ve zil · CMP-SEGMENT: Süren / Geçmiş · CMP-LIST-ITEM listesi. Kenar notu, durumun son değiştiği tarihtir (`status_changed_at`); en yeni üstte.
- **Satır:** ilanın başlığı; ikincil "Selin Koç · Yardım alıyorsun" ya da "Yardım ediyorsun"; altında durum adı.
- **Süren:** "Sıra sende" ve "Karşı taraf bekleniyor" başlıklarıyla iki bölümdür. Sıra sende bölümünde durum adı `color.text` rengindedir ve 700 kalınlıktadır. Boş bölümün başlığı gösterilmez.

| Durum | Kullanıcı kim | Sıra kimde | Ekrandaki ad |
|---|---|---|---|
| `requested` | ilan sahibi | onda | Yeni başvuru |
| | başvuran | karşı tarafta | Yanıt bekleniyor |
| `accepted` | yardım eden (satıcı) | onda | Sürüyor |
| | yardım alan (alıcı) | karşı tarafta | Sürüyor |
| `delivered` | yardım alan (alıcı) | onda | Onayını bekliyor |
| | yardım eden (satıcı) | karşı tarafta | Onay bekleniyor |
| `disputed` | iki taraf | karşı tarafta | İtiraz inceleniyor |
| `completed` · `rejected` · `cancelled` · `refunded` | iki taraf | Geçmiş | Tamamlandı · Reddedildi · İptal edildi · İade edildi |

- **Geçmiş:** Kullanıcının değerlendirmediği tamamlanmış işte durum adının yanında "Değerlendir" yazar; bu satır SCR-012'yi değerlendirme penceresi açık olarak açar.
- **Yükleme:** Süren işler hepsi birden, Geçmiş 20'şer yüklenir.
- **Boş:** Süren: "Süren bir işin yok." ve [İlanlara göz at]. Geçmiş: "Henüz biten bir işin yok."

- **Sınıf:** `BookingsScreen` (3. sekme) · **Erişim:** oturum açmış herkes, yalnız tarafı olduğu işler. Zil P-13'te eklenir.
- Satırın sağında CMP-CREDIT ile rezervasyonun kredisi vardır; satır SCR-012'yi açar; "Değerlendir" yazan satır `openReview: true` ile açar. "Yardım alıyorsun" alıcıya, "Yardım ediyorsun" satıcıya yazılır.
- Geçmişte "Tamamlandı · Değerlendir" biçiminde yazılır; "Değerlendir" 700 kalınlıktadır.
- [İlanlara göz at] İlanlar sekmesini açar.

### Rezervasyon detayı (SCR-012)

- **Ölçü ve hizalama:** Durum başlığı ve açıklama 8 dp aralıkla. İlan ve kişi sıraları bölüm olarak ayrılır, ikonlar ve kredi öğeleri dikey ortalanır. Başvuru notu varsa kendi başlığının altında, Adımlar dikey zaman çizelgesidir. İki alt eylem aynı sırada eşit genişliğe sahiptir. %130 ölçekte sığmazsa sıraları korunarak alt alta geçer. Değerlendirme ve itiraz CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Rezervasyon", sağda sohbet simgesi (SCR-014) · durum adı (`text.title`) ve açıklama · ilan satırı (başlık, "Teklif · 30 kredi emanette", CMP-CREDIT; SCR-007'yi açar) · karşı taraf satırı (SCR-007'deki ilan sahibi satırıyla aynı; SCR-018'i açar) · Başvuru notu (varsa) · İtiraz nedeni ve Moderatörün gerekçesi (varsa) · Adımlar · altta sabit düğmeler.
- **Adımlar:** Başvuru, Kabul, İş tamamlandı ve sonuç; gerçekleşenlerde onay simgesi ve tarih, ötekilerde boş daire. İş sürerken dört adımın hepsi görünür. Son adımın adı iş bitene kadar "Sonuç", bitince durumun adıdır. Biten işte gerçekleşmemiş adımlar gösterilmez.
- **Açıklama metinleri** (burada metni olmayan durumda yalnız durum adı görünür):
  - Yeni başvuru, istek: "Kerem Tunç yardım etmek istiyor. Kabul edersen bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." İlan satırında "Kabulden sonra bakiyen 220 kredi"; bakiye yetmiyorsa yalnız "İstek".
  - Yeni başvuru, teklif: "Elif Aydın senden yardım istiyor. 30 kredisi emanette bekliyor."
  - Onayını bekliyor: "Selin Koç işi tamamladığını bildirdi. 22 Ara 16.20 tarihine kadar yanıt vermezsen iş kendiliğinden tamamlanır." (teslim anı + `auto_complete_hours`)
  - Yardım edene Yeni başvuru, Yanıt bekleniyor, Sürüyor ve Onay bekleniyor durumlarında: "Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti)." Durumun başka açıklaması varsa onun altında ayrı satırdadır.
  - İtirazda iki tarafa "İtiraz nedeni" başlığıyla itiraz nedeni, karardan sonra "Moderatörün gerekçesi" başlığıyla gerekçe de gösterilir (FR-044).

| Durum | Kim | Düğmeler |
|---|---|---|
| `requested` | ilan sahibi | [Reddet] · [Kabul et] |
| | başvuran | [Başvurudan vazgeç] |
| `accepted` | yardım eden | [İşi iptal et] · [Tamamlandı] |
| | yardım alan | [İtiraz et] |
| `delivered` | yardım alan | [İtiraz et] · [Yardımı aldım] |
| | yardım eden | yok |
| `completed` | değerlendirmemiş taraf | [Değerlendir] |
| diğer | | yok |

- **Düğmelerin görünümü:** Yan yana iki düğmeden soldaki ikincil, sağdaki birincildir. Tek başına duran [Başvurudan vazgeç] ve [İtiraz et] ikincil, [Değerlendir] birincildir.
- **Pasif [Kabul et]:** "Kontenjanın dolu. Önce süren işlerden biri bitmeli." · "Bakiyen yetmiyor. 10 kredin var, 20 kredi gerekiyor." Neden, düğmelerin üstünde hata simgesiyle `text.note` ve `color.error` ile yazar.
- **Onay soruları (UX-006):** istek ilanında "Başvuru kabul edilsin mi? Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." · teklif ilanında "Başvuru kabul edilsin mi? 30 kredi iş bitene kadar emanette kalır." · "İşi tamamladığını bildiriyor musun? Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca hesabına geçer." (düğmesi [Tamamlandı]) · "Yardımı aldığını onaylıyor musun? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. İşlem geri alınamaz." · "Başvuru reddedilsin mi?" · "Başvurudan vazgeçilsin mi?" (düğmesi [Vazgeç]) · "İş iptal edilsin mi? Kredi karşı tarafa geri döner."
- **Mesajlar:** "Başvuru kabul edildi." · "Başvuru reddedildi." · "Başvurundan vazgeçtin." · "İş iptal edildi." · "Karşı tarafın onayı bekleniyor."
- **Değerlendirme penceresi:** "Selin Koç ile deneyimin nasıldı?" · 5 yıldız (38 birim, `color.primary`; ekran okuyucu adları "1 yıldız" … "5 yıldız") · Yorum (isteğe bağlı), 0/500 · ikincil [Sonra], [Gönder]. [Yardımı aldım] onaylanınca kendiliğinden açılır; bu açılışta sorunun üstünde "Kredi aktarıldı." (`text.body` `color.text`) yazar, ayrıca CMP-MESSAGE gösterilmez. Yıldız seçilmeden [Gönder] pasiftir. Mesaj: "Değerlendirmen gönderildi."
- **İtiraz penceresi:** "İtiraz et" · "Karar verilene kadar 30 kredi emanette kalır. Kararı veren moderatör, **bu kişiyle sohbetinin tamamını okuyabilir.**" · "Ne oldu?", 0/500 · [İtirazı gönder]. Hata: "Ne olduğunu yaz." Mesaj: "İtirazın alındı."
- **İşlem sırasında durum değiştiyse** (`state_changed`; değerlendirmede `alreadyExists`) açık pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir, ekran ve bakiye yenilenir.

- **Sınıf:** `BookingDetailScreen(bookingId)`; `openReview: true` verilirse ve kullanıcı bu tamamlanmış işi değerlendirmediyse değerlendirme penceresi açık gelir. Sohbet simgesini P-11 ekler.
- **İlan satırı:** emanet `held` iken "Teklif · 30 kredi emanette", değilken yalnız "Teklif" ya da "İstek". Yeni başvuru durumundaki talep ilanında, ilan sahibine bunun yerine "Kabulden sonra bakiyen 220 kredi" yazar; bakiye fiyattan azsa ya da okunamadıysa yalnız "İstek" kalır.
- **Adımlar:** biten işte son adımın adı Tamamlandı, Reddedildi, İptal edildi ya da İade edildi'dir. Tarihler sırasıyla `created_at`, `accepted_at`, `delivered_at` ve `status_changed_at`'tir.
- Kayıt okunamıyorsa (sorgu boş döner) UX-007'deki beklenmeyen hata görünümü.

| Tetikleyici | Onay sorusu · düğmesi | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Kabul et] | istek: "Başvuru kabul edilsin mi? Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." · teklif: "Başvuru kabul edilsin mi? 30 kredi iş bitene kadar emanette kalır." · [Kabul et] | `accept_booking` | "Başvuru kabul edildi."; bakiye yenilenir | `capacity_full`, `insufficient_balance`: ekran yenilenir ve düğme pasif metniyle kalır · UX-007 |
| [Reddet] | "Başvuru reddedilsin mi?" · [Reddet] | `reject_booking` | "Başvuru reddedildi." | UX-007 |
| [Başvurudan vazgeç] | "Başvurudan vazgeçilsin mi?" · [Vazgeç] | `cancel_booking` | "Başvurundan vazgeçtin."; bakiye yenilenir | UX-007 |
| [İşi iptal et] | "İş iptal edilsin mi? Kredi karşı tarafa geri döner." · [İşi iptal et] | `cancel_booking` | "İş iptal edildi." | UX-007 |
| [Tamamlandı] | "İşi tamamladığını bildiriyor musun? Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca hesabına geçer." · [Tamamlandı] | `mark_delivered` | "Karşı tarafın onayı bekleniyor." | UX-007 |
| [Yardımı aldım] | "Yardımı aldığını onaylıyor musun? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. İşlem geri alınamaz." · [Yardımı aldım] | `confirm_received` | değerlendirme penceresi açılır, sorunun üstünde "Kredi aktarıldı." yazar | UX-007 |
| [İtiraz et] → [İtirazı gönder] | itiraz penceresi | `open_dispute` | "İtirazın alındı." | "Ne olduğunu yaz." · `state_changed`: pencere kapanır, UX-007 mesajı, ekran ve bakiye yenilenir · UX-007 |
| [Değerlendir] → [Gönder] | değerlendirme penceresi | `reviews` ekleme | "Değerlendirmen gönderildi." | `alreadyExists`: pencere kapanır, UX-007'deki değişen kayıt mesajı, ekran ve bakiye yenilenir · UX-007 |

- Her başarılı işlemden sonra ekran yenilenir. Bir işlem sürerken öteki düğmeler pasiftir. [Yardımı aldım] onayında `{kesinti}`, dondurulmuş fiyata kesinti oranı uygulanıp aşağı yuvarlanarak; `{net}` ise fiyattan bu kesinti çıkarılarak bulunur. Örnek 30 kredi ve %10 için "Yardım edene 27 kredi geçer, 3 kredi kesilir." yazılır. Kesinti yoksa `0` yazılır.
- [Kabul et]'in pasif nedeni düğmenin üstünde yazar: teklif ilanında `get_listing_active_count` ilanın kapasitesine (`listingCapacity`) ulaştıysa kontenjan metni, talep ilanında bakiye fiyattan azsa bakiye metni.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-011 | A rezervasyonu delivered ve B rezervasyonu requested; geçmiş görüntüde A completed. Her rol için kendi satırındaki Başvuru/Durum metni |
| SCR-012 | A delivered Elif, B requested Elif; A için değerlendirme ve itiraz pencereleri. Gerekçe “Eksik teslim”, puan 5. Durum ve rol tablosundaki her eylem ayrı görüntü |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-003] Rezervasyon işlemleri | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu |
| [SEC-020] Değerlendirme yazma | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş |

- **İstemci:** her durumda yalnız tablodaki düğmeler görünür.
- **Backend (zorunlu):** taraf ve durum denetimi P-08'deki fonksiyonlarda; değerlendirme ekleme P-04'teki politikada.
- Moderatör ve admin, taraf olmadıkları rezervasyonu bu ekranda açmaz; itirazı P-14'teki inceleme ekranında görür. Listelerde taraf süzgeci her zaman eklenir.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `BookingService.fetchBooking(String id) → Future<Booking?>`; `fetchOngoing() → Future<List<Booking>>`; `fetchPast(int offset) → Future<List<Booking>>`. Taraf ilişkileri `applicant`, `buyer`, `seller` tekil nesneleridir. `escrow` ve `my_review` nesne veya null. Fiyat ve kesinti anahtarları `price_snapshot` ve `fee_percent_snapshot`.

`BookingService`'e eklenenler:

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetchOngoing()` | `bookings`, alıcısı ya da satıcısı kendisi, açık dört durum; ilan ve iki tarafla | `status_changed_at` azalan |
| `fetchPast(offset)` | aynı, `completed`, `rejected`, `cancelled`, `refunded`; kendi değerlendirmesiyle | `status_changed_at` azalan, 20'şer |
| `fetchBooking(id)` | tek rezervasyon; ilan, iki taraf (kimlik bölümü bilgileri), emanet, kendi değerlendirmesi | — |
| `accept`, `reject`, `cancel`, `markDelivered`, `confirmReceived`, `openDispute(id, reason)` | aynı işi yapan P-08 fonksiyonu | — |
| `addReview(bookingId, revieweeId, rating, comment)` | `reviews` ekleme; boş yorum `null` | — |

`auto_complete_hours` değeri `EconomyService.fetchSettings()`'ten gelir.

**Rezervasyon detayı bağlantıları:** İlan detayında açık rezervasyonu olan başvurana [Başvurunu gör] (SCR-012); Kredi hareketlerinde `booking` satırına dokununca SCR-012.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket yok.
- Düğmeleri ve metinleri durum ile role göre belirleyen mantık ekrandan ayrı, test edilebilir bir dosyadadır: `lib/models/booking_view.dart`.
- Bu promptun çalıştırmasında migration yazılmaz. Rezervasyon fonksiyonu hatasını başarısız kabul maddesiyle P-08'e bildir. Migration gerektiren düzeltmeyi P-08 için ayrı çalıştırmada yeni dosyayla yap ve P-08 günlüğüne kaydet.

## 9. Kapsam dışı

- Sohbet ve sistem mesajlarının gösterimi (P-11); itirazın çözülmesi (P-14); bildirimler (P-13).
- Yardımın kendisi: uygulama dışında yapılır. Takvim ve saat seçme yoktur.

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/bookings/bookings_screen_test.dart`, `frontend/test/screens/bookings/booking_detail_screen_test.dart`.

- `lib/models/booking.dart`, `booking_view.dart`; güncellenmiş `booking_service.dart`, `home_shell.dart`, `app_state.dart` (sekmenin sırası), `listing_detail_screen.dart`, `ledger_screen.dart`, `ledger_entry.dart`, `wallet_service.dart`
- Ortak bileşenler: `lib/widgets/person_row.dart` (ilan detayındaki sahip satırı; iki ekran kullanır), güncellenmiş `list_item.dart` (satırın bir bölümünü kalın yazma)
- `lib/screens/bookings/`: 2 ekran, `dispute_sheet.dart`, `review_sheet.dart`
- Testler: `test/models/booking_view_test.dart`, `test/screens/bookings/`; değişen ekranlar için ilgili test dosyaları; `test/support/` altında güncellenmiş sahte `BookingService`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | Her durum ve rol için görünen ad, sıra ve düğmeler yukarıdaki iki tabloyla aynıdır | birim testi |
| 2 | [FR-040 AC1] Bakiyesi 50 olan öğrenci 30 kredilik teklif ilanına başvurunca bakiyesi 20, emaneti 30 olur; defterde −30 tutarlı bir `escrow_hold` satırı oluşur. | elle (iki hesapla) |
| 3 | [FR-042 AC1] Alıcı onaylayınca satıcının bakiyesi 27 artar ve defterde +27 tutarlı bir `escrow_release` satırı oluşur; emanetin `fee_amount` değeri 3 olur. | elle (iki hesapla) |
| 4 | [FR-041 AC2] Alıcının `accepted` rezervasyonu iptal etme denemesi reddedilir. | birim testi (düğme yok), pgTAP (P-08) |
| 5 | [FR-044 AC5] Nedeni boş ya da 501 karakter olan itiraz açılamaz. | widget testi |
| 6 | [FR-044 AC7] Karardan sonra iki taraf da itiraz nedenini ve gerekçeyi okur; başka bir öğrencinin okuma denemesi sonuç döndürmez. | widget testi; okuma denemesi pgTAP (P-04) |
| 7 | [FR-046 AC1] Aynı kişi aynı rezervasyonu ikinci kez değerlendiremez. | widget testi, pgTAP (P-08) |
| 8 | [FR-046 AC2] `completed` olmayan rezervasyon değerlendirilemez. | widget testi, pgTAP (P-08) |
| 9 | 22 Aralık 16.20'de otomatik tamamlanacak işte alıcı "22 Ara 16.20 tarihine kadar" metnini görür | widget testi |
| 10 | [Yardımı aldım] onaylanınca değerlendirme penceresi açılır ve sorunun üstünde "Kredi aktarıldı." yazar, ekranın altında mesaj çıkmaz; pencere [Değerlendir] ya da Geçmiş'ten açılınca bu satır yoktur; yıldız seçilmeden [Gönder] pasiftir | widget testi |
| 11 | İlan sahibi kabul ederken başvuran vazgeçmişse "Bu arada durum değişti. Ekran yenilendi." gösterilir ve ekran yenilenir | widget testi |
| 12 | Kontenjanı dolu teklif ilanında [Kabul et] pasiftir ve "Kontenjanın dolu. Önce süren işlerden biri bitmeli." yazar | widget testi |
| 13 | [Kabul et] ve [Tamamlandı] onay sorar; [Geri dön] seçilince istek gönderilmez ve durum değişmez | widget testi |
| 14 | 30 kredi ve %10 kesinti için [Yardımı aldım] onayı birebir "Yardımı aldığını onaylıyor musun? Yardım edene 27 kredi geçer, 3 kredi kesilir. İşlem geri alınamaz." gösterir. | widget testi |
| 15 | Bakiyesi 10 olan ilan sahibi 20 kredilik istekte pasif [Kabul et] ve "Bakiyen yetmiyor. 10 kredin var, 20 kredi gerekiyor." görür; ilan satırında "Kabulden sonra bakiyen" yazmaz | widget testi |
| 16 | İtiraz penceresinde `state_changed`, değerlendirme penceresinde `alreadyExists` gelince pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." görünür, rezervasyon ve bakiye yeniden okunur | widget testi |
| 17 | Geçmiş'te "Tamamlandı · Değerlendir" satırı detayı değerlendirme penceresi açık, değerlendirilmiş işin satırı kapalı açar | widget testi |
| 18 | İlan detayında açık rezervasyonu olan başvuran [Başvurunu gör] ile, Kredi hareketlerinde rezervasyona bağlı satır dokununca SCR-012 açılır; bonus satırı hiçbir şey açmaz | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | İtiraz nedeni ve gerekçe başlıkları |
| 3 | 2026-12-20 | D-010 | Süren ve Geçmiş bölümlerinin yüklenmesi, adımların sonu, açıklaması olmayan durumlar, [Vazgeç] |
| 4 | 2026-12-22 | D-011, D-012 | [Kabul et] ve [Tamamlandı] onayları; ikinci değerlendirmede `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-31 | Net ödeme ve kesintinin onayı |
| 7 | 2026-12-25 | — | Rezervasyon bağlantılarının ve migration düzeltmesinin sahipliği açık yazıldı |
| 8 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2026-12-30 | D-086, D-087, D-088, D-089 | Adımlar, açıklamalar, düğme görünümleri, yıldızlar, değişen durum ve Geçmiş'ten değerlendirme; kapasite ve rezervasyon kimliği alanları, çıktı listesi, dört kabul maddesi |
| 11 | 2026-12-30 | D-090 | "Kredi aktarıldı." değerlendirme penceresinin içinde |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-30 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `screens/bookings/`, `screens/listings/listing_detail_screen.dart`, `screens/economy/ledger_screen.dart`, `screens/home/home_shell.dart`, `services/booking_service.dart`, `state/app_state.dart`, `widgets/`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 506/506. Dart kodu geçici kopyalarda 51 ayrı yerde bozuldu, testler hepsini yakaladı. `BookingService` yerel Auth ve geçici PostgREST (v16.6) ile üç hesapla uçtan uca denendi: başvuru, kabul, teslim, onay, ret, vazgeçme, itiraz ve moderatör kararı, iki tarafın değerlendirmesi, ikinci değerlendirmenin reddi, taraf olmayanın ve moderatörün okuması, ilanın kredisi ve kesinti oranı sonradan değişince rezervasyonunkinin korunması, sıralama. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla iki hesapta denendi: 50 kredilik bakiye başvuruda 20'ye indi, onayda 27 kredi geçti ve 3 kredi kesildi; kabul ederken başvuranın vazgeçmesi, Kredi hareketlerinden rezervasyona geçiş, itiraz ve karar, klavye açıkken iki pencere, %130 yazı ölçeği. Deneme verisi silindi. Gerçek telefonda denenmedi.
- **Kabul kontrolü:** 17/18 (eksik: 10. "Kredi aktarıldı." mesajı çıkıyor, ama hemen açılan değerlendirme penceresinin arkasında kaldığı için görünmüyor)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** 10. maddedeki mesajın yeri kullanıcıya soruldu (ne). Ekran okuyucu yıldızın adını ve seçili olduğunu ayrı okuyordu; test yakaladı, birleştirildi (nasıl). Promptta yazmayan teknik ayrıntılar (nasıl): `PagedList.pageSize` boş olabilir, o zaman bütün satırlar birden yüklenir; Kredi hareketleri rezervasyondan dönünce yenilenir (UX-008); düğmelerin yan yana sığıp sığmadığını `PrimaryButton.widthOf` ölçer; Geçmiş'teki "Değerlendir" ikincil metin rengindedir. `wallet_service.dart` çıktı listesindedir ama değişmedi; `ref_type` ve `ref_id` zaten okunuyordu. `test/models/booking_test.dart` listede yoktu, eklendi. Bu promptun migration'ı yoktur.

### 2026-12-30 — rev 10 (geri yazmadan sonra rev 11) — Claude Code / Claude Opus 5.6

- **Mod:** düzeltme (bir önceki çalıştırmanın eksik kalan 10. maddesi)
- **Değişen dosyalar:** `frontend/lib/screens/bookings/booking_detail_screen.dart`, `frontend/lib/screens/bookings/review_sheet.dart`, `frontend/test/screens/bookings/booking_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 506/506. Onaydan sonra açılan pencerenin görüntüsüne %100 ve %130 yazı ölçeğinde bakıldı; satır görünüyor, taşma yok. Bu değişiklikten sonra öykünücüde yeniden denenmedi, gerçek telefonda denenmedi.
- **Kabul kontrolü:** 18/18
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** "Kredi aktarıldı." mesajını değerlendirme penceresi örtüyordu (ne) → D-090: satır pencerenin içinde, sorunun üstündedir.
