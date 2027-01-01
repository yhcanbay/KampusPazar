---
id: P-14
baslik: Şikâyet, itiraz ve askıya alma
durum: aktif
rev: 10
kod_rev: 10
son_karar: D-122
kaynaklar:
  - docs/02-functional-requirements.md@32
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@80
  - docs/06-authentication-authorization.md@9
  - docs/modules/moderation.md@2
kapsar: [MOD-MODERATION, FR-034, FR-044, FR-046, FR-055, FR-073, FR-074, SCR-014, SCR-023, SCR-024, SEC-002, SEC-004, SEC-005, SEC-010, SEC-011, SEC-012, SEC-029, ARCH-013]
onkosul: [P-11]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/models/booking.dart
  - frontend/lib/models/booking_view.dart
  - frontend/lib/models/message.dart
  - frontend/lib/models/report_group.dart
  - frontend/lib/models/review.dart
  - frontend/lib/screens/bookings/booking_detail_screen.dart
  - frontend/lib/screens/chat/chat_bar.dart
  - frontend/lib/screens/chat/chat_messages.dart
  - frontend/lib/screens/chat/chat_screen.dart
  - frontend/lib/screens/chat/dispute_chat_screen.dart
  - frontend/lib/screens/chat/message_bubble.dart
  - frontend/lib/screens/chat/message_list.dart
  - frontend/lib/screens/chat/message_source.dart
  - frontend/lib/screens/chat/system_message_card.dart
  - frontend/lib/screens/listings/listing_detail_screen.dart
  - frontend/lib/screens/moderation/dispute_review_screen.dart
  - frontend/lib/screens/moderation/moderation_screen.dart
  - frontend/lib/screens/moderation/report_review_screen.dart
  - frontend/lib/screens/moderation/report_sheet.dart
  - frontend/lib/screens/moderation/review_page.dart
  - frontend/lib/screens/notifications/notifications_screen.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/screens/profile/user_profile_screen.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/booking_service.dart
  - frontend/lib/services/moderation_service.dart
  - frontend/lib/services/profile_service.dart
  - frontend/lib/widgets/format.dart
  - frontend/lib/widgets/info_row.dart
  - frontend/lib/widgets/list_item.dart
  - frontend/lib/widgets/more_menu.dart
  - frontend/lib/widgets/rating_stars.dart
  - frontend/test/models/booking_test.dart
  - frontend/test/models/booking_view_test.dart
  - frontend/test/models/report_group_test.dart
  - frontend/test/screens/chat/chat_screen_test.dart
  - frontend/test/screens/chat/dispute_chat_screen_test.dart
  - frontend/test/screens/listings/listing_detail_screen_test.dart
  - frontend/test/screens/moderation/dispute_review_screen_test.dart
  - frontend/test/screens/moderation/moderation_screen_test.dart
  - frontend/test/screens/moderation/report_review_screen_test.dart
  - frontend/test/screens/moderation/report_sheet_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/screens/profile/user_profile_screen_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_booking_service.dart
  - frontend/test/support/fake_moderation_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/widgets/format_test.dart
  - supabase/migrations/20261231000100_moderation.sql
  - supabase/tests/100_moderation.sql
  - supabase/tests/101_suspension.sql
---

# P-14 — Şikâyet, itiraz ve askıya alma

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Şikâyet etme penceresini, moderatörün şikâyet ve itiraz listesini, iki inceleme ekranını, itirazlı sohbetin salt okunur görünümünü ve bunların fonksiyonlarını (karar, içerik kaldırma, askıya alma) yaz. İtiraz kararını veren `resolve_dispute` P-08'de hazırdır.

## 2. Bağlam

**[MOD-MODERATION]** Her kullanıcı ilan, mesaj, değerlendirme ya da kullanıcı şikâyet edebilir. Moderatör ve admin Profil'deki "Moderasyon" bölümünden açık kayıtlara ulaşır, inceler ve karar verir. Askıyı kaldırma Kullanıcılar ekranındadır (P-15).

## 3. Veri modeli

Tablolar P-03'tedir: `reports`, `listings`, `messages`, `private.removed_message_texts`, `reviews`, `profiles.status`, `bookings`, `escrows`.

## 4. İş kuralları

### [FR-073] Şikâyet

Kullanıcı, ilan, mesaj ve değerlendirme şikâyet edilebilir.

- Şikâyet eden, aşağıdaki nedenlerden birini seçer ve en çok 500 karakterlik ayrıntı yazabilir. `other` seçilirse ayrıntı zorunludur.
- Aynı kişi, önceki şikâyeti açıkken aynı içeriği yeniden şikâyet edemez.
- Moderatör açık şikâyetleri en eskisi üstte görür. Aynı içerik hakkındaki açık şikâyetler birlikte gösterilir ve tek kararla kapanır.
- Karar üç türlüdür: içeriği kaldırmak, içeriği kaldırıp sahibini askıya almak (FR-074) ya da şikâyeti reddetmek. Kullanıcı şikâyetinde karar, askıya almak ya da reddetmektir.
- Kararı veren kişi ve karar zamanı kaydedilir; karara not yazılmaz.
- İçeriği bu arada kaldırılmış ya da hakkındaki kullanıcı zaten askıya alınmış şikâyet `resolved` olarak kapatılır. Sahibinin duraklattığı ya da kapattığı ilan kaldırılmış sayılmaz; moderatör onu yine kaldırabilir.
- Şikâyet edene sonuç bildirilmez.
- Kaldırılan içerik: ilan `removed` olur (FR-074), değerlendirme gizlenir (FR-046), mesajın yerinde "Bu mesaj kaldırıldı" görünür (FR-055).
- Hiç kimse kendisi ya da kendi içeriği hakkındaki şikâyeti göremez ve çözemez; bu kural admin için de geçerlidir.
- Mesaj şikâyetinde moderatör yalnız şikâyet edilen mesajı okuyabilir; sohbetin diğer mesajlarını göremez.

| Neden | Ekrandaki ad |
|---|---|
| `spam` | Spam ya da reklam |
| `abuse` | Hakaret ya da uygunsuz içerik |
| `fraud` | Dolandırıcılık ya da yanıltıcı bilgi |
| `academic_dishonesty` | Akademik dürüstlüğe aykırı |
| `other` | Diğer |

### [FR-074] İlan kaldırma, askıya alma ve askıyı kaldırma

Moderatör ilanı kaldırır (`removed`), kullanıcıyı askıya alır (`suspended`).

- Kaldırılan ilanın rezervasyonlarına FR-034 uygulanır.
- Moderatör yalnız öğrencileri askıya alır ve askıdan çıkarır. Moderatör hesapları için bunu yalnız admin yapar.
- Admin hesabı uygulamadan askıya alınamaz. Hiç kimse kendi hesabını askıya alamaz ve askıdan çıkaramaz.
- Askı, Kullanıcılar ekranından kaldırılır. Moderatör bu ekranda yalnız öğrencileri ve askı işlemini görür; rol ve kredi işlemlerini yalnız admin görür.
- Askıdaki kullanıcının ilanları gizlenir ve başvuru almaz; askı kalkınca önceki durumlarıyla yeniden görünür. İptal edilen rezervasyonlar geri gelmez.
- Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir.
- Askıya alınan kullanıcının taraf olduğu `requested` ve `accepted` rezervasyonlar `cancelled` olur ve emanetteki kredi alıcıya iade edilir.
- `delivered` rezervasyonlar normal akışla, `disputed` rezervasyonlar moderatör kararıyla biter.

**[FR-044] İtiraz incelemesi:** Moderatör iki taraf arasındaki sohbetin tamamını görür, `completed` ya da `refunded` kararı verir ve 1–500 karakterlik gerekçe yazar. Hiç kimse taraf olduğu rezervasyonun itirazını çözemez; admin de dahil. `completed` kararında kredi kesintiyle satıcıya geçer, `refunded` kararında tamamı alıcıya döner.

**[FR-034] İlan kaldırma:** Her durumdaki ilan `removed` yapılabilir ve geri alınamaz. Bekleyen başvuruları `rejected` olur, kredileri iade edilir; `accepted`, `delivered` ve `disputed` işler sürer. İlan yalnız şikâyet kararıyla kaldırılır.

**[FR-046] Değerlendirme kaldırma:** `removed_at` dolar; değerlendirme gizlenir, ortalama ve sayı trigger'la yeniden hesaplanır.

**[FR-055] Mesaj kaldırma:** Metin, daha önce taşınmadıysa `private.removed_message_texts`'e taşınır, `body` boşaltılır, `removed_at` dolar. Gönderen mesajı önceden silmiş olsa da kaldırılabilir; yerinde "Bu mesaj kaldırıldı" yazar.

**Fonksiyonlar.** Hepsi önce `private.is_staff()` denetler; değilse `forbidden`.

| Fonksiyon | Davranış |
|---|---|
| `public.get_open_reports()` | Açık şikâyetler, içerik başına tek satır, ilk şikâyeti en eski olan üstte. Çağıranın kendisi ya da içeriği hakkındakiler gelmez. Sütunlar: `report_id` (ilk şikâyet), `target_type`, `target_id`, `title` (ilanın başlığı; mesaj ve değerlendirmede yazanın, kullanıcıda kendi adı), `reasons` (nedenler, şikâyet sırasıyla, yinelenmeden), `report_count`, `first_reported_at` |
| `public.get_reported_message(p_report_id)` | Yalnız o şikâyetin mesajı: `sender_id`, `sender_name`, `body` (silinmişse saklanan metin), `created_at`, `deleted_at`, `removed_at`. Şikâyet mesaj hakkında değilse, açık değilse ya da çağıranın kendi mesajıysa `forbidden` |
| `public.get_dispute_messages(p_booking_id, p_before timestamptz default null, p_before_id uuid default null)` | Rezervasyon `disputed` değilse ya da çağıran tarafıysa `forbidden`. İki taraf arasındaki sohbetin mesajları, silinen ve kaldırılan metinlerle; `(created_at,id)` azalan, 30 satır. İki imleç de doluysa satır ikilisi sınırdan küçük olmalıdır. Yalnız biri doluysa `invalid_input`. Sütunlar: `id`, `sender_id`, `sender_name`, `kind`, `body`, `listing_title`, `created_at`, `deleted_at`, `removed_at` |
| `public.resolve_report(p_report_id, p_decision text)` | Aşağıdaki kararı uygular; aynı içeriğin bütün `open` şikâyetlerini tek işlemde kapatır, `handled_by` ve `handled_at` yazar |
| `public.set_user_suspension(p_user_id, p_suspended bool)` | Askıya alır ya da askıyı kaldırır. Kullanıcı zaten istenen durumdaysa `state_changed` |
| `private.suspend_user(p_user_id)` | Ortak askı işlemi: yetki denetimi, `status = suspended`, rezervasyonların iptali |
| `private.check_suspension_right(p_user_id)` | Aşağıdaki askı yetkisini denetler; askıya almada, askıyı kaldırmada ve `remove_and_suspend` kararında ortaktır |
| `private.lock_open_work(p_user_id)` | Hesabı, ilanlarını ve bekleyen ya da süren işlerini hep aynı sırayla kilitler |

`resolve_report` kararları:

| `p_decision` | Geçerli olduğu içerik | Ne yapar | Şikâyetin durumu |
|---|---|---|---|
| `remove_content` | ilan, mesaj, değerlendirme | içeriği kaldırır | `resolved` |
| `remove_and_suspend` | ilan, mesaj, değerlendirme | içeriği kaldırır ve sahibini askıya alır (zaten askıdaysa yalnız kaldırır) | `resolved` |
| `suspend` | kullanıcı | askıya alır | `resolved` |
| `dismiss` | hepsi | hiçbir şeyi değiştirmez | `dismissed` |
| `close` | hepsi; yalnız içerik zaten kaldırılmışsa ya da kullanıcı zaten askıdaysa | hiçbir şeyi değiştirmez | `resolved` |

- Şikâyet açık değilse `state_changed`. Çağıran, içeriğin sahibiyse `forbidden`. İçerik zaten kaldırılmışken `remove_…`, kullanıcı askıdayken `suspend`, içerik dururken `close` → `state_changed`. Türe uymayan karar `invalid_input`.
- **Askı yetkisi:** hedef `admin` ise ya da çağıranın kendisiyse `forbidden`; hedef `moderator` ise yalnız admin. Askıyı kaldırmada ve hedef zaten askıdayken `remove_and_suspend` kararında da aynı kural geçerlidir.
- **Askıya alınca:** kullanıcının alıcı ya da satıcı olduğu `requested` ve `accepted` rezervasyonlar `cancelled` olur (`cancelled_by` boş), emanet iade edilir, sohbete tek mesajda "İş iptal edildi." (emanet varsa "İş iptal edildi. Kredi geri döndü.") yazılır, askıya alınmayan tarafa `booking_cancelled` bildirimi gider. `delivered` ve `disputed` işlere dokunulmaz. Rezervasyonlar ilan ve rezervasyon kimliği sırasıyla kilitlenir.

## 5. Ekranlar

### Şikâyet penceresi (SCR-007, SCR-014 ve SCR-018)

- **Yerleşim:** "Şikâyet et" · CMP-OPTION-LIST, başlığı "Neden?", seçenekler FR-073'teki sırayla · "Ayrıntı (isteğe bağlı)", 0/500, örnek metin "Moderatöre yardımcı olacak bilgiyi yaz." · [Gönder]. "Diğer" seçiliyken alanın adı "Ayrıntı" olur. "Akademik dürüstlüğe aykırı" seçeneğinin altında "Ör. sınavda yardım istemek" yazar.
- **Davranış:** Kullanıcı, ilan, mesaj ve değerlendirme için aynıdır. Neden seçilmeden [Gönder] pasiftir. "Diğer" seçilince ayrıntı zorunlu olur; hata: "Ne olduğunu yaz."
- **Mesajlar:** "Şikâyetin alındı. Moderatör inceleyecek." · önceki şikâyeti açıksa "Bunu zaten şikâyet ettin."

- **Bileşen:** `showReportSheet(context, moderation, targetType, targetId)`; `moderation`, `ModerationService`'tir. Bu prompt şu yerlere "Şikâyet et" ekler:

| Yer | Nereden | Şikâyet edilen |
|---|---|---|
| SCR-007 | üç nokta menüsü; kendi ilanında ve moderatörün kaldırdığı ilanda görünmez | ilan |
| SCR-014 | karşı tarafın mesajına uzun basınca; menü çıkmaz, pencere doğrudan açılır | mesaj |
| SCR-014 | üst çubukta üç nokta menüsü | karşı taraf (kullanıcı) |
| SCR-018, başkasının profili | üst çubukta üç nokta menüsü; kendi profilinde görünmez | kullanıcı |
| SCR-018, değerlendirme satırı | satırın üç noktası; kendi yazdığı değerlendirmede görünmez | değerlendirme |

- `alreadyExists` hatasında "Bunu zaten şikâyet ettin." mesajı gösterilir; pencere kapanır.

### Şikâyetler ve itirazlar (SCR-023)

- **Ölçü ve hizalama:** Üst çubuğun altında iki eşit sekme. Liste kenar notlu; başlık, neden ve varsa şikâyet sayısı solda. Şikâyette ok, itirazda kredi sağda ve dikey ortalanır.

- **Yerleşim:** Üst çubuk "Şikâyetler ve itirazlar" · CMP-SEGMENT: "Şikâyetler (3)" / "İtirazlar (1)" (parantezde satır sayısı; liste boşsa "Şikâyetler (0)", liste yüklenirken sayı yazmaz) · liste. Yalnız açık kayıtlar görünür, en eskisi üstte; liste sayfalara bölünmez, hepsi birden yüklenir.
- **Şikâyet satırı:** "İlan: {başlık}", "Mesaj: {yazanın adı}", "Değerlendirme: {yazanın adı}" ya da "Kullanıcı: {ad}"; ikincil satırda neden; birden çok şikâyet varsa altında "2 şikâyet"; sağda sağ ok. Kenar notu ilk şikâyetin tarihidir. Satır SCR-024'ü açar.
- **İtiraz satırı:** ilanın başlığı; ikincil satırlarda "Yardım alan: Elif Aydın" ve altında "Yardım eden: Selin Koç"; sağda emanetteki kredi (CMP-CREDIT). Kenar notu itirazın açıldığı tarihtir (`status_changed_at`). Satır SCR-024'ü açar.
- **Davranış:** Aynı içerik hakkındaki açık şikâyetler tek satırdır. Kullanıcı, kendisiyle ilgili şikâyeti ve taraf olduğu itirazı bu listede görmez.
- **Boş:** "Bekleyen şikâyet yok." · "Bekleyen itiraz yok."

- **Sınıf:** `ModerationScreen` · **Erişim:** ROLE-MODERATOR, ROLE-ADMIN · **Giriş noktası:** Profil menüsünde "Moderasyon" başlığı altında "Şikâyetler ve itirazlar" satırı; bu prompt ekler. Sağındaki "4 açık" iki sekmenin satır sayılarının toplamıdır; 0 ise bilgi yazılmaz.
- Nedenler ekrandaki adlarıyla, birden çoksa virgülle yazılır. Boş durum simgesi `flag_outlined`.

### İnceleme: şikâyet (SCR-024)

- **Ölçü ve hizalama:** Üst çubuk altında başlık, içerik kartı veya olay bilgileri, karar ve gerekçe tek sütunda 16 dp aralıklı. İçerik kartı yatay 12 ve dikey 10 dp iç boşluklu. Bilgi satırında etiket solda, sağdaki değer satıra bölünebilir. Kaydet tam içerik genişliğinde sabit alt alandadır. Askı ve karar onayları CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "İnceleme" · "İlan şikâyeti" (`text.title`; diğerleri "Mesaj şikâyeti", "Değerlendirme şikâyeti", "Kullanıcı şikâyeti") · içerik kartı · Neden, Şikâyet eden ("Can Demir · Bugün 12.10", her biri ayrı satırda), Ayrıntı ("Can Demir: Sınav sorusu satıyor.") satırları · CMP-OPTION-LIST, başlığı "Karar" · altta sabit [Kararı kaydet].
- **İçerik kartı:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`. İlanda başlık, CMP-CREDIT, açıklama ve "Teklif · Onur Tekin" (SCR-007'yi açar); mesajda yalnız o metin ve yazanın adı; değerlendirmede beş yıldızlık puan, yorum (varsa) ve yazanın adı. Silinmiş mesajın metni de görünür. Kullanıcıda CMP-AVATAR, ad, "Fizik, 2. sınıf", üniversite, "★ 4,7 (9)" ve hakkında yazısı (varsa); SCR-018'i açar.

| Şikâyet edilen | Kararlar |
|---|---|
| ilan | İlanı kaldır · İlanı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| mesaj | Mesajı kaldır · Mesajı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| değerlendirme | Değerlendirmeyi kaldır · Değerlendirmeyi kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| kullanıcı | Kullanıcıyı askıya al · Şikâyeti reddet |

- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Moderatör, başka bir moderatör hakkındaki askı seçeneğini pasif görür: "Bu hesabı yalnız admin askıya alabilir." Admin hesabında bu seçenek iki rolde de pasiftir: "Admin hesabı askıya alınamaz."
- **Kaldırma onayları (UX-006):** "İlan kaldırılsın mı? Bekleyen başvurular reddedilir ve ilan yeniden açılamaz." · [İlanı kaldır]. "Mesaj kaldırılsın mı? Yerinde 'Bu mesaj kaldırıldı' yazar." · [Mesajı kaldır]. "Değerlendirme kaldırılsın mı? Puan ortalamasından da çıkar." · [Değerlendirmeyi kaldır]. Şikâyeti reddetmek onay sormaz; aynı içerik yeniden şikâyet edilebilir.
- **Askı onayı (UX-006):** "Kullanıcı askıya alınsın mı?" · "İlan kaldırılır, Onur Tekin'in erişimi kesilir. Bekleyen ve süren işleri iptal edilir, emanetteki krediler alıcılara döner." · [Askıya al]. İlk cümlecik yalnız içerik de kaldırılıyorsa, o içeriğin adıyla yazılır; bu durumda yalnız askı onayı sorulur, kaldırma onayı ayrıca sorulmaz.
- **İçerik bu arada kalktıysa:** içerik kartının yerinde "Bu içerik artık yok." yazar. Kullanıcı şikâyetinde, kullanıcı zaten askıdaysa kart kalır ve altında "Bu hesap zaten askıda." yazar. İki durumda da Neden, Şikâyet eden ve Ayrıntı satırları kalır, karar listesi çizilmez, altta yalnız [Şikâyeti kapat] bulunur. Sahibinin duraklattığı ya da kapattığı ilan kalkmış sayılmaz; kararlar değişmez.
- **Mesaj:** "Karar kaydedildi."

- **Sınıf:** `ReportReviewScreen(targetType, targetId)`. Mesajı okurken ve kararı kaydederken içeriğin en eski açık şikâyetinin kimliği kullanılır. Aynı içeriğin bütün açık şikâyetleri listelenir; "Neden", "Şikâyet eden" ve "Ayrıntı"da her şikâyet ayrı satırdır. Ayrıntının önünde her zaman şikâyet edenin adı yazar. Nedenin önünde ad yalnız birden çok şikâyet varsa bulunur ("Can Demir: Spam ya da reklam"). Hiçbir şikâyette ayrıntı yoksa "Ayrıntı" satırı çizilmez.
- Ekran açılırken ya da yenilenirken içeriğin açık şikâyeti kalmamışsa SCR-023'e dönülür ve UX-007'deki mesaj gösterilir.

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Kararı kaydet] | karar seçili; kaldırma ve askıda onay | `resolve_report` | SCR-023'e döner, "Karar kaydedildi." | `state_changed`: ekran yenilenir (içerik kalktıysa kalkmış hâliyle; şikâyet kapandıysa SCR-023'e dönülür), UX-007 mesajı |
| [Şikâyeti kapat] | içerik kalkmış ya da hesap askıda | `resolve_report(close)` | aynı | UX-007 |

- İçeriğin kalktığı nasıl anlaşılır: ilan `removed`; mesaj `removed_at` dolu; değerlendirme okunamıyor ya da `removed_at` dolu. Yalnız göndereni tarafından silinmiş mesaj kalkmış sayılmaz.
- Askı onayının ilk cümleciği içeriğe göre "İlan kaldırılır", "Mesaj kaldırılır", "Değerlendirme kaldırılır" olur; kullanıcı şikâyetinde cümle "Onur Tekin'in erişimi kesilir." diye başlar. Adın eki son ünlüye göre yazılır ("Selin Koç'un", "Elif Aydın'ın", "Ayşe Kaya'nın"); bunun için `widgets/format.dart`'a `possessive(String name)` eklenir.

### İnceleme: itiraz (SCR-024)

- **Ölçü ve hizalama:** SCR-024 ortak ölçüleri ve bu görünümün aşağıdaki öğe dizilişi uygulanır.

- **Yerleşim:** Üst çubuk "İnceleme" · "İtiraz" (`text.title`) · ilanın başlığı ve CMP-CREDIT · Yardım alan, Yardım eden, Kabul, Tamamlandı (teslim edildiyse), İtiraz nedeni satırları · ikincil [Sohbetin tamamını oku] (SCR-014, salt okunur) · CMP-OPTION-LIST, başlığı "Karar" · Gerekçe, 0/500, altında "İki taraf da görür." · altta sabit [Kararı kaydet].
- **Kararlar:** "Krediyi yardım alana iade et", altında "30 kredi" (`refunded`) · "Krediyi yardım edene aktar", altında "27 kredi, %10 kesinti" (`completed`).
- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Hata: "Gerekçe yaz."
- **Onay (UX-006):** aktarmada "Karar kaydedilsin mi? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. Karar geri alınamaz.", iadede "Karar kaydedilsin mi? {tutar} kredi yardım alana hemen iade edilir. Karar geri alınamaz." · [Kararı kaydet]. `{net}` ve `{kesinti}` rezervasyonun dondurulmuş fiyat ve oranından hesaplanır. `{tutar}` emanetin tamamıdır.
- **Mesaj:** "Karar kaydedildi."

- **Sınıf:** `DisputeReviewScreen(bookingId)`. "Gerekçe yaz." hatası, gerekçe boşken [Kararı kaydet]'e basılınca alanın altında görünür; alan ekranın dışındaysa liste oraya kayar.
- Başarıda SCR-023'e dönülür. İtiraz bu arada çözüldüyse (`state_changed` ya da ekran okunurken rezervasyon `disputed` değilse) SCR-023'e dönülür ve UX-007'deki mesaj gösterilir.

**İtiraz incelemesinde sohbet (SCR-014)**

- **Sınıf:** `DisputeChatScreen(booking)`; P-11'deki mesaj balonu ve sistem kartı bileşenlerini kullanır, canlı değildir.
- **Yerleşim:** üst çubuk "Sohbet incelemesi", üç nokta yoktur · gün ayırıcılarıyla mesajlar · yazma alanının yerinde "Bu sohbeti yalnız okuyabilirsin."
- **Mesaj:** yardım alanın mesajları solda (karşı tarafın mesajı görünümünde), yardım edeninkiler sağda (kendi mesajın görünümünde). Her mesajın üstünde yazanın adı bulunur. Taraflar, incelenen rezervasyona göre belirlenir.
- **Silinen ve kaldırılan mesaj:** metin görünür; başında gönderenin sildiğinde "Silindi:", moderatörün kaldırdığında "Kaldırıldı:" yazar. İkisi birden olduysa "Kaldırıldı:" yazar.
- **Davranış:** sistem mesajı kartlarına dokunulmaz; uzun basma menüsü yoktur. Yukarı kaydırınca önceki 30 mesaj yüklenir.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-023 | Bir açık ilan şikâyeti ve bir itiraz; iki sekme ve ayrı boş liste |
| SCR-024 | İlan şikâyeti, neden Akademik dürüstlüğe aykırı; A itirazı, emanet 30, yardım alan Elif ve eden Selin. Onay, içerik yok ve askı durumları ayrı |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-002] İlan kaldırma (`removed`) | ✓ | ✓ | ✗ |
| [SEC-004] İtiraz çözme | ✓ taraf olmadığı | ✓ taraf olmadığı | ✗ |
| [SEC-005] Mesaj okuma | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | yalnız katılımcı olduğu |
| [SEC-010] Kullanıcıyı askıya alma ve askıdan çıkarma | ✓ öğrenci ve moderatör; kendisi ve admin hesapları değil | ✓ yalnız öğrenci | ✗ |
| [SEC-011] Şikâyet oluşturma | ✓ | ✓ | ✓ |
| [SEC-012] Şikâyet çözme | ✓ kendisi hakkında olmayan | ✓ kendisi hakkında olmayan | ✗ |
| [SEC-029] Şikâyet okuma | ✓ kendisi hakkında olmayan | ✓ kendisi hakkında olmayan | ✗ kendi yazdığı dahil |

- **İstemci:** "Moderasyon" bölümünü yalnız moderatör ve admin görür. Moderatöre, başka bir moderatörün hesabında askı içeren kararlar; iki role de admin hesabında aynı kararlar pasif gösterilir. Hedefin rolleri `user_roles`'tan okunur (moderatör ve admin bütün rolleri okuyabilir).
- **Backend (zorunlu):** bütün denetimler yukarıdaki fonksiyonlarda; şikâyet ekleme ve okuma P-04'teki `reports` politikalarında.
- **Yetkisiz deneme:** `forbidden`; hiçbir kayıt değişmez.

## 7. Backend iletişimi

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

`ModerationService` (`lib/services/moderation_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama |
|---|---|---|
| `createReport(targetType, targetId, reason, details)` | `reports` ekleme; eklenen satır geri istenmez | — |
| `fetchOpenReports()` | `rpc get_open_reports` | ilk şikâyeti en eski üstte |
| `fetchDisputes()` | `bookings`, `disputed`, kendisi taraf değil; ilan, iki taraf, emanet | `status_changed_at` artan |
| `fetchDispute(bookingId)` | aynı sorgu, tek rezervasyon; `disputed` değilse boş döner | — |
| `fetchReportsOf(targetType, targetId)` | `reports`, `open`; yazanın adı | `created_at` artan |
| `fetchContent(targetType, targetId, reportId)` | ilan, değerlendirme ve kullanıcı kendi tablosundan, mesaj `fetchReportedMessage` ile; içerik kalkmışsa boş döner | — |
| `fetchAccount(userId)` | `profiles`; `status` ve roller | — |
| `fetchReportedMessage(reportId)` · `fetchDisputeMessages(bookingId, before)` | aynı adlı `rpc` | — |
| `resolveReport(reportId, decision)` · `resolveDispute(bookingId, outcome, note)` | `rpc resolve_report` · `rpc resolve_dispute` | — |

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket yok.
- Migration dosyası: `20261231000100_moderation.sql`. `reject_pending`, `refund_escrow`, `post_booking_message` ve `notify` yardımcıları P-08'den kullanılır, yeniden yazılmaz.

## 9. Kapsam dışı

- Askıyı kaldırma düğmesi ve Kullanıcılar ekranı (P-15; fonksiyonu burada yazılır), engelleme (P-16).
- Şikâyet edene sonuç bildirme, şikâyet kararına not yazma, kapanmış şikâyetlerin listesi, kaldırılan içeriği geri getirme.

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/moderation/moderation_screen_test.dart`, `frontend/test/screens/moderation/report_review_screen_test.dart`, `frontend/test/screens/moderation/dispute_review_screen_test.dart`, `frontend/test/screens/moderation/report_sheet_test.dart`, `frontend/test/screens/chat/dispute_chat_screen_test.dart`; model testi `frontend/test/models/report_group_test.dart`.

- `supabase/migrations/20261231000100_moderation.sql`, `supabase/tests/100_moderation.sql`, `supabase/tests/101_suspension.sql`
- `lib/models/report_group.dart`; `lib/services/moderation_service.dart`; `lib/screens/moderation/` (`moderation_screen.dart`, `report_review_screen.dart`, `dispute_review_screen.dart`, `report_sheet.dart`; iki inceleme ekranının ortak yükleme, kaydetme ve listeye dönme davranışı `review_page.dart`), `lib/screens/chat/` (`dispute_chat_screen.dart`; iki sohbet ekranının ortak mesaj kaynağı arayüzü `message_source.dart`, alt çubuğu `chat_bar.dart`), `lib/widgets/` (`info_row.dart`, `rating_stars.dart`, `more_menu.dart`); güncellenmiş `app_services.dart`, `format.dart`, `list_item.dart`, `profile_screen.dart`, `user_profile_screen.dart`, `listing_detail_screen.dart`, `chat_screen.dart` ve mesaj bileşenleri
- Testler: `test/screens/moderation/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

Backend kabul maddelerini pgTAP ile doğrula. Ardından Flutter analizini, ilgili widget testlerini ve elle senaryoları tamamla. Her aşamanın sonuçlarını çalıştırma günlüğünde ayrı ver.

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-044 AC1] Gerekçesiz karar kaydedilemez. | pgTAP, widget testi |
| 2 | [FR-044 AC2] Öğrencinin itirazı çözme denemesi reddedilir. | pgTAP |
| 3 | [FR-044 AC4] Moderatörün ya da adminin, alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözme denemesi reddedilir. | pgTAP |
| 4 | [FR-046 AC4] Bu iki değerlendirmeden 4 yıldızlı olan kaldırılınca ortalama 5, değerlendirme sayısı 1 olur. | pgTAP |
| 5 | [FR-055 AC3] Silinen mesajın metni karşı tarafın aldığı veride bulunmaz; itirazı inceleyen moderatör metni görür. | pgTAP |
| 6 | [FR-073 AC1] Şikâyet `open` durumunda oluşur; çözülünce `resolved`, reddedilince `dismissed` olur ve çözen kişi kaydedilir. | pgTAP |
| 7 | [FR-073 AC2] Öğrencinin şikâyet çözme denemesi reddedilir. | pgTAP |
| 8 | [FR-073 AC3] Şikâyet edilen mesajı açan moderatör, itirazı olmayan bu sohbetin başka bir mesajını okuyamaz. | pgTAP |
| 9 | [FR-073 AC4] Moderatörün kendisi hakkındaki şikâyeti çözme denemesi reddedilir; şikâyet listesinde de görünmez. | pgTAP |
| 10 | [FR-073 AC5] Aynı kişinin aynı ilana ikinci şikâyeti, ilki açıkken reddedilir; ilki kapandıktan sonra oluşur. | pgTAP |
| 11 | [FR-073 AC6] İki kişinin şikâyet ettiği ilan kaldırılınca iki şikâyet de `resolved` olur. | pgTAP |
| 12 | [FR-073 AC7] Ayrıntısı boş `other` şikâyeti oluşmaz. | pgTAP |
| 13 | [FR-073 AC8] Şikâyet eden öğrencinin kendi şikâyetinin sonucunu okuma denemesi sonuç döndürmez. | pgTAP |
| 14 | [FR-073 AC9] Zaten askıda olan kullanıcı hakkındaki açık şikâyet kapatılınca `resolved` olur. | pgTAP |
| 15 | [FR-074 AC1] Kaldırılan ilan listelerde ve aramada görünmez. | pgTAP |
| 16 | [FR-074 AC4] Biri `accepted`, biri `delivered` iki rezervasyonu olan kullanıcı askıya alınınca ilki `cancelled` olur ve kredi iade edilir; ikincisi 48 saat sonunda tamamlanır. | pgTAP |
| 17 | [FR-074 AC5] Moderatörün başka bir moderatörü ya da admini askıya alma denemesi reddedilir. | pgTAP |
| 18 | [FR-074 AC6] Askıya alınan kullanıcının `active` ilanı aramada görünmez; askı kalkınca yeniden görünür. | pgTAP |
| 19 | [FR-074 AC8] Adminin bir admin hesabını askıya alma denemesi reddedilir. | pgTAP |
| 20 | [FR-074 AC2] Askıya alınan kullanıcının giriş denemesi reddedilir. | elle; `check_request()` pgTAP |
| 21 | [FR-074 AC3] Oturumu açık kullanıcının askıya alındıktan sonraki ilk isteği reddedilir ve oturumu kapanır. | elle; `check_request()` pgTAP |
| 22 | [T5] ROLE-STUDENT: `resolve_dispute` çağırır → reddedilir (fonksiyon) | pgTAP |
| 23 | [T6] ROLE-MODERATOR: İtirazlı rezervasyonun sohbetini okur → izin verilir (fonksiyon) | pgTAP |
| 24 | [T7] ROLE-MODERATOR: İtirazsız, katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 25 | [T13] ROLE-MODERATOR: Şikâyet edilen mesajı okur → izin verilir (fonksiyon) | pgTAP |
| 26 | [T14] ROLE-MODERATOR: Aynı sohbetin şikâyet edilmemiş bir mesajını okur → sonuç dönmez (RLS) | pgTAP |
| 27 | [T15] ROLE-MODERATOR: Alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 28 | [T17] ROLE-STUDENT: Askıya alındıktan sonra açık oturumuyla istek gönderir → reddedilir | pgTAP |
| 29 | [T18] ROLE-STUDENT: Moderatörün kaldırdığı ilanını yeniden açar → reddedilir (fonksiyon) | pgTAP |
| 30 | [T19] ROLE-ADMIN: Satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 31 | [T20] ROLE-MODERATOR: Kendisi hakkındaki şikâyeti çözer → reddedilir (fonksiyon) | pgTAP |
| 32 | [T21] ROLE-MODERATOR: Başka bir moderatörü askıya alır → reddedilir (fonksiyon) | pgTAP |
| 33 | [T32] ROLE-MODERATOR: Kendisi hakkındaki şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 34 | [T33] ROLE-STUDENT: Kendi yazdığı şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 35 | [T34] ROLE-ADMIN: Kendisini ya da başka bir admini askıya alır → reddedilir (fonksiyon) | pgTAP |
| 36 | Admin hakkındaki kullanıcı şikâyetinde "Kullanıcıyı askıya al" pasiftir ve "Admin hesabı askıya alınamaz." yazar | widget testi |
| 37 | "Diğer" seçilip ayrıntı boşken [Gönder]'e basılınca "Ne olduğunu yaz." görünür | widget testi |
| 38 | İncelenen ilan bu arada kaldırıldıysa "Bu içerik artık yok." ve yalnız [Şikâyeti kapat] görünür | widget testi |
| 39 | İtiraz kararında 30 kredi ve %10 ile aktarım 27 kredi net tutar ve 3 kredi kesinti gösterir. İade seçilince aynı pencerede 30 kredinin yardım alana iade edileceği yazılır. | widget testi |
| 40 | [FR-074 AC9] Askıya alınan kullanıcı yeni canlı mesaj veya profil fotoğrafı alamaz. Sohbet yeniden bağlanırken ya da dosya işlemi yetki nedeniyle reddedildiğinde denetim giriş ekranını askı metniyle açar. | elle, P-04, P-07 ve P-11 kabulü |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Şikâyet ve itiraz listeleri sayfalara bölünmez |
| 3 | 2026-12-20 | D-010 | İçerik kaldırma ve askı birlikteyse tek onay; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yinelenen şikâyette `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-27, D-30, D-31 | Askı bildirimi, itiraz sohbeti imleci ve karar onayı |
| 7 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2027-01-01 | D-112, D-113, D-114, D-115, D-116 | Şikâyet penceresinin açılışı, sayı ve ad biçimleri, değerlendirme kartında puan, kalkan içeriğin ve çözülmüş itirazın ekranı |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000100_moderation.sql`, `supabase/tests/100_moderation.sql`, `supabase/tests/101_suspension.sql`, `frontend/lib/` (`models/`, `services/`, `screens/moderation/`, `screens/chat/`, `screens/listings/listing_detail_screen.dart`, `screens/profile/`, `widgets/`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on bir migration'ı hatasız uyguladı · pgTAP: 1296/1296 geçti (P-14 181) · `flutter analyze` temiz, `flutter test` 819/819. SQL 60, Dart kodu 53 ayrı yerde geçici olarak bozuldu; Dart'ta ilk denemede dört bozma kaçtı (kaydedilirken seçimin değişmesi, birden çok şikâyette hangi kimliğin gönderildiği, yoldaki yenilemenin iki denetimi), testler güçlendirildi ve hepsi yakalandı. SQL'de kaçanlar için test eklendi; kalanlar davranışı değiştirmeyen bozmalardı. Uygulama gerçek telefonda (Android 13, 360 birim genişlik) yerel Auth, Realtime, Storage ve geçici PostgREST (v16.6) ile denendi: dört yerden şikâyet, ikinci şikâyetin reddi, "Diğer"de zorunlu ayrıntı, iki sekme ve sayılar, 40'tan çok mesajlı itiraz sohbeti, kredinin aktarılması (27 ve 3), mesajın kaldırılması, başka moderatörün aynı anda verdiği karar, ilanı kaldırıp askıya alma (üç şikâyet birden kapandı, iki işin kredisi döndü), zaten askıdaki hesabın şikâyeti. Öykünücüde (Pixel 7, %130 yazı) admin hesabıyla: moderatörü askıya alma onayı, göndereni silmiş mesaj, duraklatılmış ilan, kalkmış ilan, kredinin iadesi. Deneme verisi silindi. Bulutla denenmedi; migration buluta gönderilmedi.
- **Kabul kontrolü:** 40/40. Elle maddeler: 20. ve 21. telefonda (askıdaki hesabın girişi ve açık oturumdaki ilk isteği reddedildi, oturum kapandı); 40. telefonda ve öykünücüde (askıdan sonraki canlı mesaj gelmedi, sohbet yeniden bağlanırken giriş ekranı askı metniyle açıldı, fotoğraf yüklemesi 403 ile reddedildi; fotoğraf yüklemesi uygulama arayüzünden değil doğrudan istekle denendi).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Beş eksik kodlamadan önce kullanıcıya soruldu (ne) → D-112…D-116. Test sırasında bulunan kusur düzeltildi (nasıl): gerekçe alanı ekranın altındayken "Gerekçe yaz." görünmüyor, düğme çalışmıyor sanılıyordu; liste artık alana kayar. Gövdeye işlenen teknik ekler (nasıl): iki yardımcı SQL fonksiyonu, `get_reported_message`'ın `sender_id` sütunu, `fetchDispute`, `fetchContent` ve `fetchAccount`, ekranların gerçek parametreleri, ortak dosyalar. Gövdede yazmayan ayrıntılar (nasıl): silinen ya da kaldırılan mesaja uzun basınca bir şey olmaz, çünkü şikâyet edilecek metin kalmamıştır; kullanıcı kartı profil ekranının başlığıyla çizilir; karar kaydedilirken seçim değişmez ve ekran yenilenmez; `UserProfileScreen` `AppState` alır.

### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000100_moderation.sql` bulut projesine hatasız uygulandı. Migration yalnız fonksiyon ve izin ekler, buluttaki veriler değişmedi. Buluttaki sekiz fonksiyonun gövdesi, `security definer` ve `search_path` ayarları dosyadakiyle aynı; beşini yalnız oturumlu kullanıcı çağırabilir, üç özel fonksiyon istemciye kapalıdır. Ekranlar bulutla denenmedi.
- **Kabul kontrolü:** 40/40
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
