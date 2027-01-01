---
id: P-08
baslik: Rezervasyon ve emanet fonksiyonları
durum: aktif
rev: 10
kod_rev: 10
son_karar: D-123
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/06-authentication-authorization.md@9
  - docs/modules/bookings.md@5
kapsar: [MOD-BOOKINGS, FR-031, FR-033, FR-034, FR-040, FR-041, FR-042, FR-043, FR-044, FR-045, FR-046, FR-050, FR-051, FR-070, SEC-003, SEC-004, SEC-020, SEC-030, ARCH-001, ARCH-002, ARCH-013]
onkosul: [P-06]
cikti_dosyalari:
  - supabase/migrations/20261229000100_bookings.sql
  - supabase/tests/060_bookings.sql
  - supabase/tests/061_disputes.sql
  - supabase/tests/062_listing_status.sql
  - supabase/tests/063_reviews.sql
---

# P-08 — Rezervasyon ve emanet fonksiyonları

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Rezervasyonun bütün durum geçişlerini, emaneti, ilan durumunu, otomatik tamamlamayı, sohbetin açılmasını, sistem mesajlarını, rezervasyon bildirimlerini ve puan hesabını Postgres fonksiyonlarıyla yaz ve pgTAP ile test et. Bu promptta Dart kodu yazılmaz. P-06'daki `private.wallet_move` ve `private.setting`, P-04'teki yardımcılar hazır kabul edilir.

## 2. Bağlam

**[MOD-BOOKINGS]** Uygulamanın kalbi burasıdır: iki öğrenci arasındaki iş, kredi emanetteyken yürür. Ekranlar (P-09, P-10) yalnız bu fonksiyonları çağırır; kuralı fonksiyon belirler. Bir geçişin bütün sonuçları (durum, bakiye, emanet, defter, sohbet mesajı, bildirim) aynı fonksiyonda ve tek işlemdedir; biri başarısız olursa hiçbiri yazılmaz (ARCH-002).

**Alıcı ve satıcı** ilan türünden belirlenir ve rezervasyon boyunca değişmez:

| İlan türü | İlan sahibi | Başvuran | Alıcı (öder) | Satıcı (kazanır) |
|---|---|---|---|---|
| `offer` | yardım eden | yardım almak isteyen | başvuran | ilan sahibi |
| `request` | yardım isteyen | yardım etmek isteyen | ilan sahibi | başvuran |

## 3. Veri modeli

Tablolar ve durum listesi P-03'tedir: `bookings`, `escrows`, `listings`, `reviews`, `conversations`, `messages`, `notifications`, `profiles`.

**Durum geçişleri**

```
requested ──ilan sahibi kabul──► accepted ──satıcı tamamlandı──► delivered ──alıcı onayı / süre──► completed
   │  │                             │  │                             │
   │  └─ret / ilan kapandı─► rejected  └─alıcı itiraz─► disputed ◄───┘ alıcı itiraz
   └─başvuran vazgeçti─► cancelled ◄─satıcı iptal (accepted)          disputed ──moderatör──► completed | refunded
```

Her geçiş `status_changed_at` değerini `private.clock_now()` yapar; ayrıca `accepted_at`, `delivered_at`, `completed_at`, `cancelled_at` ve `cancelled_by` kendi geçişlerinde yazılır.

## 4. İş kuralları

### [FR-040] Emanete alma anı

Kredi, alıcı taahhüt ettiği anda bakiyesinden düşer ve emanete alınır.

- Teklif ilanında alıcı başvurandır; kredi **başvuru anında** emanete alınır. Bakiye yetmiyorsa başvuru yapılamaz.
- Talep ilanında alıcı ilan sahibidir; kredi **başvuruyu kabul ettiği anda** emanete alınır. Böylece beş kişi başvurduğunda kredi beş kez tutulmaz.

### [FR-041] İade

`rejected`, `cancelled` ve `refunded` durumlarında emanetteki kredinin tamamı alıcıya döner.

- İadeden kesinti yapılmaz.
- Kabul edilmeden önce başvuran vazgeçebilir. Kabul edildikten sonra yalnız satıcı iptal edebilir; böylece alıcı yardımı alıp iptal ederek kredisini geri alamaz.
- Satıcı işi yapmazsa alıcı itiraz eder (FR-044).
- Emanete hiç kredi alınmamışsa (kabul edilmemiş talep başvurusu) iade hareketi oluşmaz.

### [FR-042] Aktarım alıcı onayıyla

Satıcı "tamamlandı" der; kredi, alıcı "yardımı aldım" diye onayladığında satıcıya geçer.

- Kesinti `floor(price_snapshot × fee_percent_snapshot / 100)` yakılır, kalanı satıcıya yazılır. Yakılan tutar emanet kaydında `fee_amount` olarak saklanır.
- Örnek: 30 kredi, %10 → 3 kredi yakılır, satıcıya 27 kredi yazılır. 5 kredi, %10 → kesinti 0, satıcıya 5 kredi yazılır.

### [FR-043] Otomatik tamamlama

`delivered` durumunda `auto_complete_hours` (48) saat içinde alıcı onaylamaz ya da itiraz etmezse rezervasyon `completed` olur.

- Zamanlanmış görev saatte bir çalışır; aktarım ve kesinti FR-042 ile aynıdır.
- Her iş kendi başına tamamlanır. Tamamlanırken hata alan iş `delivered` kalır, kredisi emanette durur ve sonraki çalışmada yeniden denenir; öteki işler tamamlanır.

### [FR-044] İtiraz

Alıcı `accepted` ya da `delivered` durumundaki rezervasyona itiraz eder; moderatör karar verir.

- Alıcı itiraz ederken nedenini yazar; neden zorunludur, en çok 500 karakterdir ve `dispute_reason` olarak saklanır.
- Moderatör iki taraf arasındaki sohbetin tamamını görür, `completed` ya da `refunded` kararı verir ve gerekçe yazar; gerekçe zorunludur ve 1–500 karakterdir.
- Hiç kimse taraf olduğu rezervasyonun itirazını çözemez; bu kural admin için de geçerlidir.
- `completed` kararında kredi FR-042'deki kesintiyle satıcıya geçer; `refunded` kararında tamamı alıcıya döner.
- İtiraz nedenini ve karardan sonra moderatörün gerekçesini rezervasyonun iki tarafı da görür.
- Moderatörün sohbeti okuyabildiği, itirazı açana itiraz penceresinde, iki tarafa da sohbetteki sistem mesajında bildirilir (FR-051).

### [FR-045] Fiyat ve kesinti oranı dondurma

Rezervasyon açıldığında ilan fiyatı `price_snapshot`, o andaki kesinti oranı `fee_percent_snapshot` olarak saklanır.

- İlan fiyatının ya da kesinti oranının sonradan değişmesi bu rezervasyonu etkilemez.
- Başvuruyla birlikte başvuranın ekranında gördüğü fiyat da gönderilir. İlanın o andaki fiyatı farklıysa başvuru açılmaz; başvuran yeni fiyatı görüp yeniden başvurur.

### [FR-046] Değerlendirme

`completed` rezervasyonda iki taraf birbirini bir kez değerlendirir.

- 1–5 yıldız zorunlu, en çok 500 karakterlik yorum isteğe bağlıdır.
- Profilde ortalama puan, değerlendirme sayısı ve değerlendirmeler görünür; değerlendirmeler en yeni üstte, 20'şer yüklenir.
- Moderatörün kaldırdığı değerlendirme gizlenir; ortalamaya ve sayıya girmez. Aynı rezervasyon için yeniden değerlendirme yapılamaz.
- Gönderilen değerlendirme değiştirilemez ve gönderen tarafından silinemez.

### [FR-031] Kapasite

Kapasite, bir teklif ilanında aynı anda yürüyebilecek rezervasyon sayısını sınırlar.

- Teklif ilanında kapasite 1–99 arasında bir tam sayıdır; bunu tablo kısıtları denetler.
- Teklif ilanında `accepted` ve `delivered` durumundaki rezervasyonların toplamı kapasiteyi aşamaz. İtirazlı (`disputed`) rezervasyon yer tutmaz.
- Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur.
- Talep ilanında kapasite 1'dir; bir başvuru kabul edilince ilan `closed` olur ve bekleyen diğer başvurular otomatik olarak `rejected` olur.
- Talep ilanında kabul edilmiş rezervasyon iptal edilirse ilan sahibi ilanı yeniden açabilir (`closed` → `active`). İlan kendiliğinden açılmaz. `accepted` ya da `delivered` rezervasyonu olan talep ilanı yeniden açılamaz.

### [FR-034] İlan durumları

İlan sahibi ilanını duraklatır, kapatır ve yeniden açar; moderatör kaldırır.

Durumlar:

| Durum | Anlamı | Geçebileceği durum | Kim geçirir |
|---|---|---|---|
| `active` | Listelenir, başvuru alır | `paused`, `closed` | ilan sahibi |
| | | `closed` | sistem: talep ilanında bir başvuru kabul edilince (FR-031) |
| `paused` | Listelenmez, yeni başvuru almaz | `active`, `closed` | ilan sahibi |
| | | `closed` | sistem: talep ilanında bir başvuru kabul edilince (FR-031) |
| `closed` | Listelenmez, başvuru almaz | `active` | ilan sahibi (FR-031'deki sınırla) |
| `removed` | Moderatör kaldırdı | — | geri alınamaz |

- Her durumdaki ilan moderatör tarafından `removed` yapılabilir (FR-074).
- Duraklatılan ilanda bekleyen başvurular olduğu gibi kalır; ilan sahibi bunları kabul ya da reddedebilir.
- Kapatılan ya da kaldırılan ilanda bekleyen (`requested`) başvurular `rejected` olur ve emanetteki kredi iade edilir (FR-041).
- `accepted`, `delivered` ve `disputed` rezervasyonlar ilanın durumundan etkilenmez; sonuna kadar yürür.

### [FR-050] Kişi çifti başına tek sohbet

İki kullanıcı arasında en fazla bir sohbet vardır.

- Sohbet ilk rezervasyonla, rezervasyon `requested` olduğu anda açılır. Sonraki rezervasyonlar aynı sohbeti kullanır.

### [FR-051] Sistem mesajları

Rezervasyon olayları sohbete sistem mesajı olarak düşer ve ilgili rezervasyona bağlanır.

- Her olayın metni aşağıdaki tablodadır; kart, metnin üstünde ilanın başlığını gösterir.
- Sohbetteki rezervasyon kartına dokununca rezervasyon detayı açılır.

| Olay | Metin |
|---|---|
| Başvuru yapıldı (`requested`) | "{başvuran} başvurdu." |
| Kabul (`accepted`) | "Başvuru kabul edildi." |
| Ret (`rejected`) | "Başvuru reddedildi." |
| Başvuran vazgeçti (`cancelled`) | "Başvuru geri çekildi." |
| Satıcı ya da askıya alma nedeniyle sistem iptal etti (`cancelled`) | "İş iptal edildi." Emanet varsa ardından "Kredi geri döndü." |
| Teslim (`delivered`) | "{satıcı} işi tamamladığını bildirdi." |
| Alıcı onayladı (`completed`) | "Yardım onaylandı. Kredi aktarıldı." |
| Otomatik tamamlama (`completed`) | "48 saat yanıt gelmedi, iş kendiliğinden tamamlandı. Kredi aktarıldı." (süre `auto_complete_hours`) |
| İtiraz (`disputed`) | "İtiraz açıldı. Moderatör bu sohbeti okuyabilir." |
| Moderatör kararı (`completed`) | "Moderatör karar verdi: kredi aktarıldı." |
| Moderatör kararı (`refunded`) | "Moderatör karar verdi: kredi iade edildi." |

**[FR-033]** Kullanıcı kendi ilanına ve aralarında engelleme olan kişinin ilanına başvuramaz. Aralarında engelleme olan kişinin ilanına yapılan başvuru, durumu değişmiş ilandaki gibi reddedilir: "Bu arada durum değişti. Ekran yenilendi." (UX-007). Süren rezervasyonlar engellemeden etkilenmez.

**İç yardımcılar** (`private`, istemciye kapalı)

| Yardımcı | İşi |
|---|---|
| `hold_escrow(booking)` | `escrow_hold` hareketiyle alıcıdan `price_snapshot` düşer, `held` emanet satırı ekler |
| `refund_escrow(booking)` → bool | `held` emanet varsa tamamını `escrow_refund` ile alıcıya döner, emaneti `refunded` yapar ve `true` döner; emanet yoksa `false` |
| `release_escrow(booking)` → int | kesinti = `(price_snapshot::bigint * fee_percent_snapshot::bigint) / 100`; satıcıya `price_snapshot − kesinti` kadar `escrow_release` yazar; emaneti `released`, `fee_amount` = kesinti yapar; satıcıya geçen tutarı döner |
| `post_booking_message(booking, text)` | iki taraf arasındaki sohbeti bulur, yoksa açar (küçük kimlik `user_a_id`); `system` mesajı ekler |
| `notify(user, type, payload)` | `notifications` satırı ekler |
| `reject_pending(listing, except)` | ilanın `requested` rezervasyonlarını `rejected` yapar; emaneti iade eder, sistem mesajı ve `booking_rejected` bildirimi yazar |

**İstemcinin çağırdığı fonksiyonlar.** Kayıt yoksa ya da çağıran yanlış kişiyse `forbidden`, kayıt beklenen durumda değilse `state_changed`. Hata olursa hiçbir satır değişmez.

| Fonksiyon | Çağıran | Önce durum | Sonuç | Sistem mesajı | Bildirim |
|---|---|---|---|---|---|
| `apply_booking(p_listing_id, p_price, p_note)` → uuid | ilan sahibi olmayan | ilan `active` | `requested`; teklif ilanında emanet | "{başvuran} başvurdu." | ilan sahibine `booking_requested` |
| `accept_booking(p_id)` | ilan sahibi | `requested` | `accepted`; talep ilanında emanet, ilan `closed`, diğer başvurular `reject_pending` | "Başvuru kabul edildi." | başvurana `booking_accepted` |
| `reject_booking(p_id)` | ilan sahibi | `requested` | `rejected`, iade | "Başvuru reddedildi." | başvurana `booking_rejected` |
| `cancel_booking(p_id)` | başvuran | `requested` | `cancelled`, iade | "Başvuru geri çekildi." | ilan sahibine `booking_withdrawn` |
| `cancel_booking(p_id)` | satıcı | `accepted` | `cancelled`, iade | "İş iptal edildi. Kredi geri döndü." | alıcıya `booking_cancelled` |
| `mark_delivered(p_id)` | satıcı | `accepted` | `delivered` | "{satıcı} işi tamamladığını bildirdi." | alıcıya `booking_delivered` |
| `confirm_received(p_id)` | alıcı | `delivered` | `completed`, aktarım | "Yardım onaylandı. Kredi aktarıldı." | satıcıya `booking_completed` |
| `open_dispute(p_id, p_reason)` | alıcı | `accepted`, `delivered` | `disputed`, `dispute_reason` | "İtiraz açıldı. Moderatör bu sohbeti okuyabilir." | satıcıya `dispute_opened` |
| `resolve_dispute(p_id, p_outcome, p_note)` | taraf olmayan moderatör ya da admin | `disputed` | `completed` (aktarım) ya da `refunded` (iade); emanete `resolved_by`, `resolution_note`, `resolved_at` | "Moderatör karar verdi: kredi aktarıldı." ya da "Moderatör karar verdi: kredi iade edildi." | iki tarafa yalnız `dispute_resolved` |
| `set_listing_status(p_listing_id, p_status)` | ilan sahibi | FR-034 tablosu | ilanın durumu; `closed` olunca `reject_pending` | — | `reject_pending` yazar |
| `get_listing_active_count(p_listing_id)` → int | ilanı görebilen (`private.can_see_listing`) | — | `accepted` ve `delivered` rezervasyon sayısı | — | — |

**`apply_booking` denetimleri, bu sırayla:** ilan yoksa, `active` değilse, sahibi askıdaysa ya da arada engelleme varsa `state_changed` · kendi ilanıysa `forbidden` · not 500 karakterden uzunsa `invalid_input` · bu ilanda açık rezervasyonu varsa `state_changed` · `p_price` ilanın fiyatından farklıysa `price_changed` · teklif ilanında bakiye yetmiyorsa `insufficient_balance`. Dolu kontenjan başvuruyu engellemez; kabulü engeller. `fee_percent_snapshot` o anki `platform_fee_percent`'tir. Boş not `null` yazılır.

**`accept_booking` denetimleri:** teklif ilanında `accepted` + `delivered` sayısı kapasiteye ulaştıysa `capacity_full`; talep ilanında ilan sahibinin bakiyesi yetmiyorsa `insufficient_balance`. `paused` ilanda da kabul edilebilir.

**`cancel_booking` denetimleri, bu sırayla:** kayıt yoksa ya da çağıran ne başvuran ne satıcıysa `forbidden`; talep ilanının sahibi hiçbir durumda iptal edemediği için buna girer · durum, tabloda çağıranın satırındaki değilse `state_changed`. Teklif ilanında başvuran vazgeçerken başvurusu kabul edildiyse `state_changed` alır.

**Metin denetimleri:** itiraz nedeni ve karar gerekçesi kırpılınca 1–500 karakter değilse, `p_outcome` `completed` ya da `refunded` değilse `invalid_input`.

**`set_listing_status`:** `p_status` yalnız `active`, `paused`, `closed`; değilse `invalid_input`. İzinsiz geçiş ve aynı duruma geçiş `state_changed`. Talep ilanı `accepted` ya da `delivered` rezervasyonu varken `active` yapılamaz (`state_changed`).

**[FR-043] Otomatik tamamlama:** `private.auto_complete_bookings()`. `delivered` olup `delivered_at + auto_complete_hours` zamanı `private.clock_now()` değerini aşmayan rezervasyonları teker teker kilitleyerek `completed` yapar ve `confirm_received` ile aynı aktarımı uygular. Her rezervasyon kendi alt işleminde tamamlanır: herhangi bir hatada (ör. `credit_limit_exceeded`) yalnız o rezervasyonun değişiklikleri geri alınır, hata veritabanı günlüğüne uyarı olarak yazılır ve görev sıradakiyle sürer. Sistem mesajı: "48 saat yanıt gelmedi, iş kendiliğinden tamamlandı. Kredi aktarıldı." (sayı o anki ayardır). Bildirim: alıcıya `booking_auto_completed`, satıcıya `booking_completed`. `pg_cron` ile saat başı çalışır: `0 * * * *`.

**[FR-070] Bildirim içerikleri:** rezervasyon bildirimlerinin `payload`'ı `{"booking_id": …}`; `booking_completed`'da ayrıca satıcıya geçen tutar `"amount"`.

**Değerlendirme trigger'ları** (`reviews`): satır eklenince ve `removed_at` dolunca, değerlendirilen kişinin `rating_avg` ve `rating_count` değerleri kaldırılmamış değerlendirmelerden yeniden hesaplanır (hiç yoksa `rating_avg` boş, sayı 0). Satır eklenince değerlendirilene `review_received` bildirimi yazılır: `{"review_id": …, "rating": …}`.

## 5. Ekranlar

Bu promptta ekran yok.

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-003] Rezervasyon işlemleri | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu |
| [SEC-004] İtiraz çözme | ✓ taraf olmadığı | ✓ taraf olmadığı | ✗ |
| [SEC-020] Değerlendirme yazma | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş |
| [SEC-030] Rezervasyon ve emanet okuma | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | yalnız taraf olduğu |

- Hiç kimse taraf olduğu rezervasyonun itirazını çözemez; admin de dahil.
- Rol, taraf ve durum denetimi her fonksiyonun içindedir; tablolara istemciden yazma izni yoktur.

## 7. Backend iletişimi

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

Emanet oluşturan fonksiyon `escrows.amount` değerini kilitli rezervasyonun `price_snapshot` değerinden alır. Bu iki tablonun karşılaştırması `CHECK` koşulu olarak yazılmaz.

Bu promptta istemci çağrısı yok. Fonksiyonları çağıran ekranlar P-09, P-10 ve P-14'tedir.

## 8. Kısıtlar

Gün ve teslim sınırları üretimde `private.clock_now()` ile hesaplanır. PgTAP sabit saatleri ve yerel transaction kuralı P-00’daki ortak kabul saatine uyar.

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** yok. Postgres eklentisi: `pg_cron` (otomatik tamamlama).
- Migration dosyası: `20261229000100_bookings.sql`.
- Kilit sırası: ilan → rezervasyon → cüzdan. `accept_booking`, rezervasyondan ilanın kimliğini kilitsiz okur, önce ilanı sonra rezervasyonu kilitler ve durumu yeniden denetler.
- Aynı migration'da `private.check_listing_capacity()` adlı `SECURITY DEFINER` ve boş `search_path` kullanan `before update of capacity` tetikleyicisi yazılır. `offer` için kapasite değiştiğinde güncellenen ilan satırının kilidi altında `accepted` ve `delivered` sayısını okur. Yeni değer sayıdan küçükse `capacity_full`, aksi halde `new` döner. `request` için P-03'teki kapasite 1 kısıtı uygulanır.
- Türkçe metinler yukarıdaki tablodakilerin aynısıdır. Adlar `profiles.full_name` değeridir.

## 9. Kapsam dışı

- `messages` trigger'ı (`last_message_at`, `new_message` bildirimi), mesaj silme ve sohbet listesi (P-11).
- Askıya alınınca rezervasyonların iptali ve ilan kaldırma (P-14); ilan listesi ve arama (P-09).
- Bildirim ekranı (P-13).

**Adı geçen ama burada ya da önkoşullarda açıklanmayan kimlikler:**

- FR-074: İlan kaldırma, askıya alma ve askıyı kaldırma (P-14, P-15)

## 10. Çıktı

- `supabase/migrations/20261229000100_bookings.sql`
- `supabase/tests/060_bookings.sql`, `supabase/tests/061_disputes.sql`, `supabase/tests/062_listing_status.sql`, `supabase/tests/063_reviews.sql`
- Bitince: test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

2.147.483.647 kredilik fiyatın %10 kesintisi `214748364`, neti `1932735283`. Satıcı bakiyesi 2.147.483.647 iken bir kredi net aktarımı `credit_limit_exceeded` verir; rezervasyon `delivered`, emanet `held`, defter satır sayısı aynı kalır.

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-031 AC1] Kapasitesi 2 olan teklif ilanında iki rezervasyon `accepted` iken üçüncüyü kabul etme denemesi reddedilir. | pgTAP |
| 2 | [FR-031 AC2] Bu iki rezervasyondan biri `completed` olunca üçüncü kabul edilebilir. | pgTAP |
| 3 | [FR-031 AC3] Üç başvurusu olan talep ilanında biri kabul edilince ilan `closed`, diğer iki başvuru `rejected` olur. | pgTAP |
| 4 | [FR-031 AC4] Kabul edilmiş rezervasyon iptal edilince ilan `closed` kalır; sahibi yeniden açınca `active` olur ve yeni başvuru alır. | pgTAP |
| 5 | [FR-031 AC5] Kapasitesi 1 olan teklif ilanında tek rezervasyon `disputed` olunca yeni bir başvuru kabul edilebilir. | pgTAP |
| 6 | [FR-033 AC1] Kullanıcının kendi ilanına başvurusu backend tarafından reddedilir. | pgTAP |
| 7 | [FR-034 AC1] Duraklatılan ilan aramada görünmez ve başvuru almaz; bekleyen başvurusu `requested` kalır. | pgTAP |
| 8 | [FR-034 AC2] İki bekleyen ve bir `accepted` rezervasyonu olan teklif ilanı kapatılınca bekleyen ikisi `rejected` olur ve kredileri iade edilir; `accepted` olan değişmez. | pgTAP |
| 9 | [FR-034 AC3] İlan sahibinin `removed` ilanı yeniden açma denemesi reddedilir. | pgTAP |
| 10 | [FR-040 AC1] Bakiyesi 50 olan öğrenci 30 kredilik teklif ilanına başvurunca bakiyesi 20, emaneti 30 olur; defterde −30 tutarlı bir `escrow_hold` satırı oluşur. | pgTAP |
| 11 | [FR-040 AC2] Bakiyesi 20 olan öğrencinin 30 kredilik teklif ilanına başvurusu reddedilir. | pgTAP |
| 12 | [FR-040 AC3] Talep ilanına yapılan başvurular ilan sahibinin bakiyesini değiştirmez; kabul anında yalnız bir kez düşer. | pgTAP |
| 13 | [FR-041 AC1] 30 kredilik başvuru reddedilince alıcının bakiyesi 30 artar ve defterde `escrow_refund` satırı oluşur. | pgTAP |
| 14 | [FR-041 AC2] Alıcının `accepted` rezervasyonu iptal etme denemesi reddedilir: teklif ilanında `state_changed`, talep ilanında `forbidden`. | pgTAP |
| 15 | [FR-041 AC3] Satıcı `accepted` rezervasyonu iptal edince emanetin tamamı alıcıya döner. | pgTAP |
| 16 | [FR-042 AC1] Alıcı onaylayınca satıcının bakiyesi 27 artar ve defterde +27 tutarlı bir `escrow_release` satırı oluşur; emanetin `fee_amount` değeri 3 olur. | pgTAP |
| 17 | [FR-042 AC2] Satıcının onay fonksiyonunu çağırma denemesi reddedilir. | pgTAP |
| 18 | [FR-043 AC1] Teslimden 49 saat sonra çalışan görev rezervasyonu tamamlar ve krediyi aktarır. | pgTAP |
| 19 | [FR-043 AC2] Teslimden 47 saat sonra çalışan görev rezervasyonu değiştirmez. | pgTAP |
| 20 | [FR-043 AC3] `disputed` durumundaki rezervasyon otomatik tamamlanmaz. | pgTAP |
| 21 | [FR-044 AC1] Gerekçesiz karar kaydedilemez. | pgTAP |
| 22 | [FR-044 AC2] Öğrencinin itirazı çözme denemesi reddedilir. | pgTAP |
| 23 | [FR-044 AC3] Satıcının itiraz açma denemesi reddedilir. | pgTAP |
| 24 | [FR-044 AC4] Moderatörün ya da adminin, alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözme denemesi reddedilir. | pgTAP |
| 25 | [FR-044 AC5] Nedeni boş ya da 501 karakter olan itiraz açılamaz. | pgTAP |
| 26 | [FR-044 AC6] Satıcı kabul ettiği işi yapmadığında alıcı `accepted` durumunda itiraz eder; `refunded` kararıyla kredinin tamamını geri alır. | pgTAP |
| 27 | [FR-045 AC1] 30 kredilik ilana başvurulduktan sonra fiyat 50'ye çıkarsa emanet, iade ve aktarım 30 üzerinden yapılır. | pgTAP |
| 28 | [FR-045 AC2] 30 kredilik rezervasyon %10 oranla açıldıktan sonra oran %20 olursa kesinti yine 3 kredidir. | pgTAP |
| 29 | [FR-045 AC3] Başvuran ekranda 30 kredi görürken ilan sahibi fiyatı 50 yaparsa başvuru açılmaz ve bakiye değişmez. | pgTAP |
| 30 | [FR-046 AC1] Aynı kişi aynı rezervasyonu ikinci kez değerlendiremez. | pgTAP |
| 31 | [FR-046 AC2] `completed` olmayan rezervasyon değerlendirilemez. | pgTAP |
| 32 | [FR-046 AC3] 5 ve 4 yıldız alan kullanıcının ortalaması 4,5, değerlendirme sayısı 2 olur. | pgTAP |
| 33 | [FR-046 AC4] Bu iki değerlendirmeden 4 yıldızlı olan kaldırılınca ortalama 5, değerlendirme sayısı 1 olur. | pgTAP |
| 34 | [FR-046 AC5] Gönderilmiş değerlendirmenin yıldızını değiştirme denemesi reddedilir. | pgTAP |
| 35 | [FR-050 AC1] Aynı iki kişi arasında, ilan sahipliği yer değiştirse de, ikinci rezervasyon yeni sohbet oluşturmaz. | pgTAP |
| 36 | [FR-051 AC1] Her rezervasyon durumu değişikliği sohbette, o rezervasyona bağlı bir sistem mesajı oluşturur. | pgTAP |
| 37 | [T5] ROLE-STUDENT: `resolve_dispute` çağırır → reddedilir (fonksiyon) | pgTAP |
| 38 | [T15] ROLE-MODERATOR: Alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 39 | [T16] ROLE-STUDENT: Alıcısı olduğu `accepted` rezervasyonu iptal eder → reddedilir (fonksiyon, `state_changed`) | pgTAP |
| 40 | [T19] ROLE-ADMIN: Satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 41 | [T35] ROLE-STUDENT: Taraf olmadığı rezervasyonu ya da emanetini okur → sonuç dönmez (RLS) | pgTAP |
| 42 | [T36] ROLE-MODERATOR: Taraf olmadığı itirazlı rezervasyonu okur → izin verilir | pgTAP |
| 43 | [T37] ROLE-MODERATOR: Taraf olmadığı, itirazsız rezervasyonu okur → sonuç dönmez (RLS) | pgTAP |
| 44 | [FR-070 AC1] Başvuru kabul edilince başvurana bir `booking_accepted` bildirimi oluşur | pgTAP |
| 45 | Talep ilanına beş başvuru yapılıp biri kabul edilince tek emanet satırı vardır ve diğer dört başvuru `rejected` olur | pgTAP |
| 46 | 30 kredilik işte %10 kesintiyle satıcıya 27, 5 kredilik işte satıcıya 5 kredi geçer | pgTAP |
| 47 | Kabul, ret, iptal, tamamlama, iade ve itirazdan oluşan karışık senaryonun sonunda `private.credit_totals()` eşitliği sağlanır | pgTAP |
| 48 | Reddedilen her çağrıdan sonra bakiye, emanet, defter, mesaj ve bildirim sayıları değişmez | pgTAP |
| 49 | [FR-034 AC4] Duraklatılmış talep ilanında bekleyen başvuru kabul edilince ilan `closed` olur. | pgTAP |
| 50 | [FR-031 AC6] `accepted` ya da `delivered` rezervasyonu olan talep ilanını yeniden açma denemesi reddedilir. | pgTAP (iki durum ayrı ayrı) |
| 51 | [FR-031 AC7] Biri `accepted`, biri `delivered` iki süren işi olan teklif ilanında kapasite 1 olarak kaydedilemez. 2 olarak kaydedilebilir. Eşzamanlı kabul ve kapasite düzenlemesinde süren iş sayısı kaydedilen kapasiteyi aşmaz. | pgTAP ve iki oturumlu eşzamanlı deneme |
| 52 | [FR-043 AC4] Süresi dolan iki işten birinin aktarımı hata alınca o iş `delivered`, emaneti `held` kalır; öteki iş aynı çalışmada tamamlanır. Hatanın nedeni kalkınca ilk iş sonraki çalışmada tamamlanır. | pgTAP |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Engelleme varken başvurunun reddi (FR-033) |
| 3 | 2026-12-22 | D-017 | Duraklatılmış talep ilanının kabulle kapanması |
| 4 | 2026-12-23 | D-023 | Süren işi olan talep ilanının yeniden açılamaması için kabul maddesi |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-26 | Kapasite değişikliği ve kabul aynı ilan kilidinde |
| 7 | 2026-12-26 | D-035, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-29 | D-076, D-077 | İptalde dönen hata kodları, otomatik tamamlamada hata alan iş |
| 10 | 2026-12-30 | D-079 | Kapasitenin sınırları |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-29 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261229000100_bookings.sql`, `supabase/tests/060_bookings.sql`, `supabase/tests/061_disputes.sql`, `supabase/tests/062_listing_status.sql`, `supabase/tests/063_reviews.sql`
- **Doğrulama:** `db reset` yedi migration'ı hatasız uyguladı · pgTAP: 894/894 geçti (P-08 330) · `flutter analyze` temiz, `flutter test` 313/313 (Dart kodu değişmedi). Fonksiyonlar 110 ayrı yerde geçici olarak bozuldu. İlk denemede kaçan dokuz bozmadan yedisi için teste denetim eklendi ve hepsi yakalandı; ikisi davranışı değiştirmiyor (aynı koşul ikinci bir yerde de denetleniyor). Eşzamanlılık iki veritabanı oturumuyla denendi: kabul ile kapasite düzenleme (iki sırayla), tek yere iki kabul, talepte iki kabul, çift başvuru, vazgeçme ile kabul, kapatma ile başvuru, fiyat değişikliği ile başvuru, aynı cüzdandan iki başvuru, onay ile otomatik tamamlama, ilk sohbetin iki yönden açılması, aynı kişiye iki değerlendirme ve ortak başvuranları olan iki ilanın birlikte kapatılması (12 tur). Hepsi beklenen sonucu verdi, kilitlenme olmadı. Zamanlanmış görev yerelde `pg_cron` ile kendiliğinden çalıştı ve süresi dolan işi tamamladı. Deneme verisi silindi. Bulut projesinde denenmedi.
- **Kabul kontrolü:** 52/52 (7. maddede görünmezlik RLS ile denendi; arama fonksiyonu P-09'dadır).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Prompttaki yardımcılara iki iç fonksiyon eklendi: dolu yer sayısı `private.active_booking_count`, tamamlama adımı `private.complete_booking` (nasıl). Ret sırası yazılmayan fonksiyonlarda önce yetki, sonra metin ve değer, en son durum denetlenir (nasıl). Cüzdanlar toplu işlemlerde kullanıcı kimliği sırasıyla kilitlenir; otomatik tamamlama, o anda başka bir işlemin elindeki rezervasyonu beklemez ve sonraki çalışmaya bırakır (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

### 2026-12-29 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** Proje sahibinin isteğiyle `db push --linked` çalıştırıldı; bekleyen iki migration (P-07 ve P-08) buluta uygulandı, yedi migration da bulutta. Bulutta (Postgres 17.12) fonksiyonların tanımı ve çalıştırma izinleri, politikalar, trigger'lar, fotoğraf yolu kısıtı, dosya kovası ve zamanlanmış görev salt okunur sorguyla yereldekiyle karşılaştırıldı: 87 tanımın hepsi aynı (satır sonu biçimi dışında). Mevcut beş profil ve denetim eşitliği korundu. Otomatik tamamlama görevi bulutta etkin; ilk saat başı çalışması henüz görülmedi. Fonksiyonlar bulutta çağrılarak denenmedi.
- **Kabul kontrolü:** 52/52
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

### 2026-12-30 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; fonksiyonlar aynıdır, kapasitenin üst sınırı P-09'un `20261229000200_listings.sql` dosyasındadır.
- **Doğrulama:** pgTAP 957/957 geçti; kısıt `070_listings.sql` ile denetlenir (D-079).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
