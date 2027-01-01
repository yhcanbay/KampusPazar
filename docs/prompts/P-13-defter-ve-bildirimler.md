---
id: P-13
baslik: Defter ekranı ve bildirimler
durum: aktif
rev: 9
kod_rev: 9
son_karar: D-128
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@85
  - docs/06-authentication-authorization.md@9
  - docs/modules/listings.md@6
  - docs/modules/notifications.md@3
kapsar: [MOD-LISTINGS, MOD-NOTIFICATIONS, FR-006, FR-035, FR-070, SCR-022, SCR-028, SEC-006, SEC-021, SEC-027]
onkosul: [P-11, P-12]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/models/app_notification.dart
  - frontend/lib/models/daily_puzzle.dart
  - frontend/lib/screens/bookings/bookings_screen.dart
  - frontend/lib/screens/chat/chat_screen.dart
  - frontend/lib/screens/chat/conversations_screen.dart
  - frontend/lib/screens/games/games_screen.dart
  - frontend/lib/screens/games/sudoku_screen.dart
  - frontend/lib/screens/home/home_screen.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/lib/screens/listings/listings_screen.dart
  - frontend/lib/screens/notifications/notifications_screen.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/home_service.dart
  - frontend/lib/services/notification_service.dart
  - frontend/lib/state/app_state.dart
  - frontend/lib/theme/app_theme.dart
  - frontend/lib/widgets/format.dart
  - frontend/lib/widgets/list_item.dart
  - frontend/lib/widgets/margin_row.dart
  - frontend/lib/widgets/notification_bell.dart
  - frontend/test/screens/auth/verify_email_screen_test.dart
  - frontend/test/screens/bookings/booking_detail_screen_test.dart
  - frontend/test/screens/chat/conversations_screen_test.dart
  - frontend/test/screens/economy/economy_settings_screen_test.dart
  - frontend/test/screens/economy/ledger_screen_test.dart
  - frontend/test/screens/games/games_screen_test.dart
  - frontend/test/screens/home/home_screen_test.dart
  - frontend/test/screens/home/home_shell_test.dart
  - frontend/test/screens/listings/listing_detail_screen_test.dart
  - frontend/test/screens/listings/listings_screen_test.dart
  - frontend/test/screens/notifications/notifications_screen_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_auth_service.dart
  - frontend/test/support/fake_calls.dart
  - frontend/test/support/fake_home_service.dart
  - frontend/test/support/fake_notification_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/widgets/format_test.dart
---

# P-13 — Defter ekranı ve bildirimler

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Uygulamanın ana ekranı Defter'i, Bildirimler ekranını ve bildirim zilini yaz. Bildirimleri üreten bütün fonksiyon ve trigger'lar önkoşul promptlarda hazırdır; bu promptta veritabanı değişikliği yoktur.

## 2. Bağlam

**[MOD-LISTINGS]** **[MOD-NOTIFICATIONS]** Defter birinci sekmedir; giriş yapan kullanıcı onunla başlar. Bakiyesini, bölümündeki yardım isteklerini ve günün bulmacasını görür, oradan ilgili ekrana geçer. Bildirimlere zil simgesinden ulaşılır.

## 3. Veri modeli

Tablolar P-03'tedir: `notifications`, `wallets`, `bookings`, `listings`, `profiles`, `daily_puzzles`, `game_plays`.

**Dart sınıfı:** `AppNotification(id, type, payload, readAt, createdAt, subtitle)`.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `AppNotification` | `frontend/lib/models/app_notification.dart` | `String id, type`; `Map<String, Object?> payload`; `DateTime? readAt`; `DateTime createdAt`; `String? subtitle` |

## 4. İş kuralları

### [FR-035] Defter ekranı (ana ekran)

Giriş yapan kullanıcı bakiyesini, bölümündeki yardım isteklerini ve günün bulmacasını tek ekranda görür.

- "Yardım iste" talep ilanı açma ekranını, "İstekleri gör" talep ilanları seçili hâlde ilan listesini açar; oradaki arama ve filtreler temizlenir.
- "Bölümünden istekler" listesinde, kullanıcıyla aynı bölümdeki başka öğrencilerin `active` talep ilanlarının en yeni 5 tanesi, en yeni üstte görünür. FR-033 ve FR-075'teki görünürlük kuralları geçerlidir.
- Bu hafta yardım edilen kişi sayısı: pazartesi 00.00'dan (Türkiye saati) beri `completed` olan ve kullanıcının satıcı olduğu rezervasyonlardaki farklı alıcı sayısıdır.
- Günün bulmacası satırı Oyunlar ekranını açar.

### [FR-070] Bildirimler

Kullanıcı kendisini ilgilendiren olayları uygulama içinde görür.

- Bildirim türleri aşağıdaki tablodadır. Bildirimi yalnız backend yazar.
- Bir sohbetin okunmamış `new_message` bildirimi varken aynı kişiye yenisi yazılmaz. Okuma sınırı katılımcının ekrana alınmış son mesajının `(created_at, id)` ikilisidir. Sınır yalnız ileri taşınır. Daha yeni alınmamış mesajlar okunmamış kalır. Sohbetin `new_message` bildirimi ancak karşı taraftan sınırın ötesinde okunmamış mesaj kalmayınca okundu olur. Kullanıcı bütün bildirimlerini birden okundu işaretlerse bu bildirim de okundu olur; okuma sınırı ve okunmamış mesaj sayısı değişmez.
- Bildirimler en yeni üstte, 20'şer yüklenir. Hepsi tek işlemle okundu işaretlenebilir: işlem, kullanıcının listesinde görünen en yeni bildirime kadar hepsini kapsar, `new_message` dahil. Sohbetlerdeki okunmamış mesaj sayısı değişmez; liste yüklendikten sonra gelen bildirim okunmamış kalır.
- Kullanıcı bildirimi okundu işaretler; okunmamış sayısı gösterilir.
- Bildirimler yalnız uygulama içindedir; telefona anlık bildirim gönderilmez.

| Tür (`type`) | Kime | Başlık | Alt satır | Taşıdığı bilgi (`payload`) | Açtığı ekran |
|---|---|---|---|---|---|
| `booking_requested` | ilan sahibi | Yeni başvuru | başvuran, ilanın başlığı | `booking_id` | SCR-012 |
| `booking_accepted` | başvuran | Başvurun kabul edildi | ilanın başlığı | `booking_id` | SCR-012 |
| `booking_rejected` | başvuran | Başvurun reddedildi | ilanın başlığı | `booking_id` | SCR-012 |
| `booking_withdrawn` | ilan sahibi | Başvuru geri çekildi | başvuran, ilanın başlığı | `booking_id` | SCR-012 |
| `booking_cancelled` | iptal etmeyen taraf; askıda askıya alınmayan taraf | İş iptal edildi | ilanın başlığı | `booking_id` | SCR-012 |
| `booking_delivered` | alıcı | İş tamamlandı, onayını bekliyor | ilanın başlığı | `booking_id` | SCR-012 |
| `booking_completed` | satıcı | 27 kredi hesabına geçti | ilanın başlığı | `booking_id`, `amount` | SCR-012 |
| `booking_auto_completed` | alıcı | İş kendiliğinden tamamlandı | ilanın başlığı | `booking_id` | SCR-012 |
| `dispute_opened` | satıcı | İtiraz açıldı | ilanın başlığı | `booking_id` | SCR-012 |
| `dispute_resolved` | iki taraf | İtiraz sonuçlandı | ilanın başlığı | `booking_id` | SCR-012 |
| `new_message` | karşı taraf | Yeni mesaj | gönderenin adı | `conversation_id` | SCR-014 |
| `review_received` | değerlendirilen | Yeni değerlendirme: ★ 5 | değerlendirenin adı | `review_id`, `rating` | SCR-018 (Değerlendirmelerim görünümü: kullanıcının kendi kimliğiyle `UserProfileScreen`) |
| `streak_bonus` | kullanıcı | 7 günlük seri tamamlandı | 50 kredi hesabına geçti | `days`, `amount` | SCR-015 |

**[FR-006]** İlk oturumdaki hoş geldin mesajı P-06'da yazılmıştır ve bu ekranın üstünde görünür.

- Bölüm, `department_id` eşitliğidir; başka üniversitedeki aynı adlı bölüm sayılmaz. Kullanıcının kendi ilanı listede yer almaz.
- "Bu hafta", pazartesi 00.00'dan (Türkiye saati) başlar. Aynı kişiye tamamlanan iki iş bir kişi sayılır.
- `AppState.unreadNotifications`, okunmamış bildirim sayısıdır; oturum açılınca, uygulama öne gelince, sekme değişince, Defter ve Bildirimler yenilenince, sohbetten ve bildirimlerden çıkınca yenilenir.
- **[UX-008]** Bakiye ve iki okunmamış sayısı tek bir `AppState.refreshCounters()` ile birlikte yenilenir.

## 5. Ekranlar

### Defter (SCR-028)

- **Ölçü ve hizalama:** Kareli zemin ve tam boy kenar çizgisi. Tarih solda, bakiye ile zil aynı üst sırada, ilgili ikincil metin aşağıda. Yardım iste ve İstekleri gör aynı sırada 8 dp aralıklı; alan yetmezse aynı sırayı koruyarak alt alta geçer. Düğmelerden sonra bölüm başlamadan 26 dp, bölüm başlığı ve ilk satır arasında 12 dp bulunur. Bulmaca bölümü son liste satırının altında, kenar simgesi içerikle hizalıdır. Bulmaca satırının üst ve alt iç boşluğu 14 dp, adı ile alt satırı arası 2 dp'dir.

- **Yerleşim:** Üst çubuk yoktur. Kenar notunda bugünün tarihi · bakiye (`text.display`) ve "kredi", sağda bildirim zili · "Bu hafta 2 kişiye yardım ettin" · [Yardım iste], ikincil [İstekleri gör] · "Bölümünden istekler" başlığı ve en çok 5 CMP-LIST-ITEM (ikincil satır: ilan sahibinin adı) · kırmızı bulmaca satırı, kenar notunda bulmaca simgesi.
- **Bulmaca satırı:** Ad `text.body` `color.note`, alt satır `text.secondary` `color.text-secondary`, sağda `color.note` ok. Ad "Günün bulmacası, 2 kredi"dir (tutar `game_reward`). Yeni kredi kazanılamayacaksa (`game_reward` 0, bugünün ödül sınırı dolmuş ya da günün bütün bulmacaları çözülmüş) yalnız "Günün bulmacası" yazar. Satır her durumda Oyunlar ekranını açar. Alt satırda, aşağıdakilerden uyan ilki yazar:
  1. Günün bütün bulmacaları (bugün dosyası olan etkin oyunlar) çözüldüyse "Bugünkü bulmacaları bitirdin." Bugün hiç bulmaca dosyası yoksa bu durum sayılmaz.
  2. Seri bugün tamamlandıysa "Serini tamamladın. Yarın yeni bir seriye başlayabilirsin."
  3. Seri sürüyorsa "Serin 4 gün. 3 gün daha oyna, 50 kredi kazan."
  4. Seri yoksa "7 gün üst üste oyna, 50 kredi kazan."

  `streak_bonus` 0 ise son iki cümlenin sonu "50 kredi kazan." yerine "serini tamamla." olur; kalan gün en az 1'dir.
- **Boş:** "Bölümünde henüz istek yok." ve [Bütün istekleri gör].
- **Davranış:** Bu hafta yardım edilen kişi sayısı 0 ise satır görünmez.
- **Gün değişimi:** Uygulama öne geldiğinde, ekran son yüklendiğinden beri Türkiye'de gün değişmişse ekran kendiliğinden yenilenir.

- **Sınıf:** `HomeScreen` (1. sekme). Üst çubuk olmadığından içerik durum çubuğunun altından başlar.
- Kenar notlarında yalnız ilk satırda bugünün tarihi vardır: "Bugün" yerine gün ve ay ("20 Ara"), `color.note`. İlan satırlarında kenar notu ilanın yayın tarihidir (CMP-MARGIN-ROW).
- Bulmaca satırının kenar notu sütununda `extension_outlined` simgesi `color.note` rengindedir; sağındaki ok `chevron_right`'tır. Boş durumun simgesi `menu_book_outlined`, düğmesi ikincildir; bulmaca satırı boş durumun altında kalır.
- Günün bulmacaları, ödül sınırının dolup dolmadığı P-12'deki `GameService.fetchToday()` ile, ödül ve seri ayarları P-06'daki `EconomyService.fetchSettings()` ile, seri P-05'teki profil alanlarıyla okunur. Queensguard ekranı migration ile etkinleşene kadar sayılmaz. Seri gösterimi P-12'deki kurala uyar (dünden eski seri yok sayılır); seri cümlesi için P-12'deki `streakGoalText` kullanılır.

| Tetikleyici | Sonuç |
|---|---|
| [Yardım iste] | SCR-008, tür "Yardım istiyorum" |
| [İstekleri gör], [Bütün istekleri gör] | İlanlar sekmesi, CMP-SEGMENT "İstekler"; oradaki arama ve filtreler temizlenir (`AppState.openListings`) |
| istek satırı | SCR-007 |
| bulmaca satırı | SCR-015 |
| zil | SCR-022 |

- **Durumlar:** ekranın bütün verisi birlikte yüklenir; biri yüklenemezse UX-001 hata görünümü. Aşağı çekince hepsi yenilenir.

### Bildirimler (SCR-022)

- **Ölçü ve hizalama:** Kenar notu solda, başlık ve varsa alt satır içerik sütununda. Başlık ile alt satır arası 2 dp, satır çerçevesi 1 dp ayırıcı. Okundu ve okunmadı aynı satır ölçülerini kullanır.

- **Yerleşim:** Üst çubuk "Bildirimler", sağda "Hepsini okundu işaretle" simgesi · liste; kenar notu bildirimin tarihidir. Metinler FR-070'tedir.
- **Satır:** okunmamış bildirimin başlığı `color.primary` 700, okunmuşunki `color.text` 400.
- **Davranış:** Dokununca ilgili ekran hemen açılır, bildirim aynı anda okundu işaretlenir; işaretlenemezse hata gösterilmez ve bildirim okunmamış kalır. Yeni mesaj bildirimi sohbet açıldığında, FR-054 okuma sınırına göre işaretlenir. 20'şer yüklenir.
- **Hepsini okundu işaretle:** Listede görünen en yeni bildirime kadar bütün bildirimler okundu olur, "Yeni mesaj" bildirimleri de dahildir. Sohbet sekmesindeki sayı değişmez. Okunmamış bildirim yokken simge pasiftir.
- **Ekran okuyucu:** Zil "Bildirimler, 2 okunmamış", okunmamış bildirim yoksa "Bildirimler" diye okunur. Okunmamış satır "Okunmamış: Yeni mesaj, Selin Koç", okunmuş satır "Yeni mesaj, Selin Koç" diye okunur.
- **Okunamayan kayıt:** İlgili kayıt artık okunamıyorsa (ör. kaldırılan değerlendirme) bildirimin alt satırı boş kalır.
- **Boş:** "Henüz bildirimin yok."

- **Sınıf:** `NotificationsScreen`. Satırda alt satır (ilanın başlığı, kişinin adı) `text.secondary`'dir; "başvuran, ilanın başlığı" iki bilgiyi virgülle ayırır: "Elif Aydın, Calculus 1-2 eğitimi".
- `new_message` satırına dokunmak yalnız sohbeti açar; okundu durumunu P-11'deki mesaj sınırı belirler.
- "Hepsini okundu işaretle" simgesi `done_all`'dır, ekran okuyucu adı aynıdır. Yapılamazsa hata CMP-MESSAGE ile gösterilir.
- Boş durum simgesi `notifications_none`; düğme yoktur.

**Bildirim zili:** `NotificationBell` bileşeni (`notifications_outlined`), üzerinde CMP-BADGE ile `AppState.unreadNotifications`. Defter'de bakiye satırının sağında; İlanlar, Rezervasyonlarım, Sohbetler ve Profil'in (kendi) üst çubuğunun sağında durur.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-022 | Selin yeni mesajı 14.30 okunmamış; A başvuru kabulü 12.10 okunmuş, ayrı boş liste |
| SCR-028 | Elif, 240 kredi, 2 okunmamış bildirim, 2 tamamlanan iş. Bölüm isteği B ve oyun bonusu 2, seri 4. Ayrı boş bölüm, bütün bulmacalar çözülmüş ve bağlantı hatası |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-006] Bakiye ve defter okuma | tümü | yalnız kendi | yalnız kendi |
| [SEC-021] Bildirim okuma ve okundu işaretleme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-027] İlan görme | tümü | tümü | `active` ilanlar (sahibi askıda olan ve aralarında engelleme olan kişinin ilanı hariç); kendi ilanları ve tarafı olduğu rezervasyonun ilanı her durumda |

- **Backend (zorunlu):** P-04'teki politikalar. Bildirimde istemci yalnız `read_at` yazabilir; bildirim ekleyemez ve silemez.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `NotificationService.fetch(int offset) → Future<List<AppNotification>>`; `fetchUnreadCount() → Future<int>`; `markRead(String id) → Future<void>`; `markAllRead(DateTime through) → Future<void>`. `HomeService.fetchDepartmentRequests(String departmentId) → Future<List<Listing>>`; `fetchHelpedThisWeek() → Future<int>`.

`NotificationService` (`lib/services/notification_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetch(offset)` | `notifications`, kendi satırları | `created_at` azalan, sonra `id` azalan; 20'şer |
| `fetchUnreadCount()` | `read_at` boş olanların sayısı | — |
| `markRead(id)` | `read_at` güncelleme; yalnız boşsa | — |
| `markAllRead(through)` | `read_at` güncelleme; `created_at` değeri `through`'dan büyük olmayan ve `read_at` değeri boş olanlar. `through`, listedeki en yeni bildirimin `created_at` değeridir | — |

Alt satırlar aynı sayfanın `payload` kimlikleriyle toplu okunur: `booking_id` → ilan başlığı ve başvuranın adı; `conversation_id` → karşı tarafın adı; `review_id` → değerlendirenin adı.

`HomeService` (`lib/services/home_service.dart`):

| İşlem | Çağrı / sorgu |
|---|---|
| `fetchDepartmentRequests(departmentId)` | `rpc get_listed_listings(p_department_id)`; `type = request`, `owner_id` kendisi değil; `created_at` azalan, sonra `id` azalan; 5 satır |
| `fetchHelpedThisWeek()` | `bookings`; `seller_id` kendisi, `completed`, `completed_at` haftanın başından beri; farklı `buyer_id` sayısı |

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter`. Anlık bildirim paketi eklenmez.
- Migration yazılmaz.

## 9. Kapsam dışı

- Telefona anlık bildirim, bildirim silme, bildirim ayarları.
- Bildirimlerin canlı gelmesi: sayı yalnız P-00'daki yenileme anlarında değişir.

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/home/home_screen_test.dart`, `frontend/test/screens/notifications/notifications_screen_test.dart`.

- `lib/models/app_notification.dart`; `lib/services/notification_service.dart`, `home_service.dart`; `lib/screens/home/home_screen.dart`, `lib/screens/notifications/notifications_screen.dart`, `lib/widgets/notification_bell.dart`; güncellenmiş `app_state.dart`, `app_services.dart`, `home_shell.dart` ve zil eklenen dört sekme ekranı
- Testler: `test/screens/home/`, `test/screens/notifications/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-035 AC1] Ekrandaki bakiye, kullanıcının cüzdanındaki bakiyeyle aynıdır. | widget testi, elle |
| 2 | [FR-035 AC2] Başka bölümdeki öğrencinin talep ilanı, kullanıcının kendi ilanı ve teklif ilanları bu listede görünmez. | widget testi, elle |
| 3 | [FR-035 AC3] Bu hafta aynı kişiye iki, başka birine bir iş tamamlayan kullanıcıda sayı 2'dir. | widget testi, elle |
| 4 | [FR-070 AC1] Başvuru kabul edilince başvurana bir bildirim oluşur ve okunmamış sayısı bir artar. | widget testi, elle |
| 5 | [FR-070 AC2] Okundu işaretlenen bildirim okunmamış sayısından düşer. | widget testi, elle |
| 6 | [FR-070 AC4] Sohbeti Sohbet sekmesinden açan kullanıcının o sohbetle ilgili bildirimi okundu olur; sohbetten çıktıktan sonra gelen mesaj yeni bir bildirim oluşturur. | elle |
| 7 | [T26] ROLE-STUDENT: Başkasının bildirimini ya da favorisini okur → sonuç dönmez (RLS) | pgTAP (P-04) |
| 8 | Bildirim türlerinin hepsi için başlık ve alt satır FR-070 tablosundaki gibidir; her satır tablodaki ekranı açar | widget testi |
| 9 | Bölümünde istek olmayan kullanıcı "Bölümünde henüz istek yok." ve [Bütün istekleri gör] görür | widget testi |
| 10 | Bu hafta kimseye yardım etmemiş kullanıcıda haftalık satır görünmez | widget testi |
| 11 | "Hepsini okundu işaretle" sonrası zildeki sayı kalkar | widget testi |
| 12 | İki etkin Sudoku bitirilip Queensguard veritabanında pasif kaldığında Defter "Bugünkü bulmacaları bitirdin." yazar. Queensguard etkinleşip o günün dosyası geldiğinde çözülmemişse metin günlük bulmacayı gösterir. | widget testi |
| 13 | Yeni mesaj bildiriminden sohbet açılınca, ekrana alınmamış yeni mesaj kalmışsa bildirim okunmamış kalır. Son mesaj ekrana alınınca bildirim ve rozet güncellenir. | widget testi |
| 14 | Bugünün ödül sınırı dolmuş ve çözülmemiş bulmaca varken satırın adı "Günün bulmacası"dır, kredi yazmaz | widget testi |
| 15 | Serinin tamamlandığı gün çözülmemiş bulmaca varken alt satır "Serini tamamladın. Yarın yeni bir seriye başlayabilirsin." yazar | widget testi |
| 16 | Bütün bulmacalar çözülünce ad "Günün bulmacası", alt satır "Bugünkü bulmacaları bitirdin." olur; satır Oyunlar ekranını açar | widget testi |
| 17 | Uygulama Türkiye'de yeni bir günde öne gelince Defter yenilenir; aynı gün öne gelince ilan ve bulmaca istekleri yinelenmez | widget testi |
| 18 | Okundu isteği yanıtlanmadan ilgili ekran açılır; istek başarısız olursa hata mesajı çıkmaz ve bildirim okunmamış kalır | widget testi |
| 19 | [FR-070 AC5] Kullanıcı hepsini okundu işaretleyince mesaj bildirimi de okundu olur, okunmamış mesaj sayısı değişmez. Liste yüklendikten sonra gelen bildirim okunmamış kalır. | widget testi, elle |
| 20 | Ekran okuyucu zili "Bildirimler, 2 okunmamış", okunmamış satırı "Okunmamış: Yeni mesaj, Selin Koç" diye okur | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-014, D-019 | Değerlendirme bildiriminin açtığı görünüm, istekler açılınca filtrelerin temizlenmesi |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-29, D-30 | Defter etkin oyun kümesi ve mesaj bildirim sınırı |
| 5 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 7 | 2026-12-30 | D-078 | `fetchDepartmentRequests` bölüm parametresini kullanır |
| 8 | 2026-12-31 | D-102 | Seri bonusu 0 iken bulmaca satırının metni |
| 9 | 2026-12-31 | D-107, D-108, D-109, D-110, D-111 | Bulmaca satırının bütün durumları, yeni günde yenileme, bildirimin beklemeden açılması, hepsini okundu işaretlemenin sınırı, ekran okuyucu |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-31 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `services/`, `state/app_state.dart`, `screens/home/`, `screens/notifications/`, `widgets/notification_bell.dart`, `format.dart`, `list_item.dart`, `margin_row.dart` ve zil eklenen dört sekme ekranı), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır. Veritabanı değişmedi.
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 729/729 · pgTAP: 1115/1115 geçti (SQL değişmedi). Dart kodu 49 ayrı yerde geçici olarak bozuldu; ilk denemede dört bozma kaçtı (profilin yenilenmesi, görünmeyen sekmenin yeni günde yenilenmesi, zilden çıkınca sayının yenilenmesi, zildeki sayının iki kez okunması), testler güçlendirildi ve hepsi yakalandı. `NotificationService` ve `HomeService` yerel Auth ve geçici PostgREST ile denendi: her bildirim, uygulamanın kullandığı fonksiyonlarla doğuruldu; alt satırlar, kaldırılan değerlendirme, okunma saatinin veritabanından gelmesi, görünen en yeni bildirimden bir mikrosaniye sonra gelenin okunmamış kalması, başkasının bildirimi, aynı saatli bildirimlerde sayfalama, haftanın pazartesi 00.00 sınırı. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla kullanıldı: Defter, bildirimden açılan ekranlar, sohbet okununca bildirimin kapanması, sohbetten çıkınca gelen mesajın yeni bildirimi, hepsini okundu işaretleme, bağlantı kesikken bildirime dokunma ve yenileme, 320 birim genişlik ve %130 yazı ölçeği. Yeni günde öne gelme yalnız widget testiyle doğrulandı. Deneme verisi silindi. Gerçek telefonda denenmedi.
- **Kabul kontrolü:** 20/20
- **Sonuç:** başarılı
- **Sapmalar ve düzeltmeler:** Öykünücüde bulunan bir kusur düzeltildi (nasıl): ekran okuyucu "Bölümünden istekler" başlığını düğmelerden önce, haftalık satırla birlikte okuyordu. Promptta yazmayan teknik ayrıntılar (nasıl): `AppState` içindeki bakiye ve iki sayı aynı sınıfla okunur, geç gelen eski yanıt atılır; okunma saatini telefon değil Postgres verir; dokunulan bildirim, yanıt beklenmeden okunmuş görünür, istek başarısız olursa geri döner; Defter'deki zil, öteki sekmelerin üst çubuğundaki zille aynı hizadadır; liste satırının başlığı da "★" karakterini simge olarak çizer; sohbet ve Sudoku ekranları bakiye yerine bütün sayıları yeniler. Önceki promptların testleri, Defter açılışta veri okuduğu ve üst çubuklara zil geldiği için uyarlandı; doğruladıkları davranış değişmedi. 320 birim genişlikte ve %130 yazıda "Yeni değerlendirme: ★ 5" başlığında puan alt satıra geçebilir; metin kesilmez.

### 2026-12-31 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): telefonda deneme ve düzeltme
- **Değişen dosyalar:** `frontend/lib/theme/app_theme.dart`, `frontend/lib/screens/chat/chat_screen.dart`, `frontend/test/screens/notifications/notifications_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 729/729. Uygulamanın yayın sürümü gerçek telefonda (Android 13, 360 birim genişlik) bulutla denendi: Defter'in boş bölüm görünümü ve bulmaca satırı, bulmaca çözülünce bakiyenin yenilenmesi, beş sekmedeki zil, Bildirimler'in boş görünümü, [Yardım iste] ve [İstekleri gör]. Bulutta başka kullanıcının ilanı ve bildirim olmadığından dolu listeler telefonda görülmedi; onlar öykünücüde yerel sunucuyla denenmiştir.
- **Kabul kontrolü:** 20/20
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Telefonda bulunan bir kusur düzeltildi (nasıl): okunmamış bildirim yokken pasif olan "Hepsini okundu işaretle" simgesi etkin gibi görünüyordu. Pasif simge düğmesi artık öteki düğmeler ve sohbetteki gönder simgesi gibi %40 opaktır; kural ortak temaya alındı.
