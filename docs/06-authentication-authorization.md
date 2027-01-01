---
tur: dokuman
durum: onayli
rev: 9
son_karar: D-118
guncelleme: 2027-01-01
---

# Kimlik Doğrulama ve Yetkilendirme

> Kim girebilir, kim neyi görebilir, kim neyi yapabilir; ve bunun backend'de nasıl zorlandığı.

## 1. Kimlik doğrulama

- **Yöntem:** Supabase Auth ile okul e-postası ve şifre. Google ya da başka bir sağlayıcı yoktur.
- **Kayıt akışı:** Ad soyad, e-posta, şifre, üniversite, bölüm ve sınıf girilir → e-posta uzantısı istemcide ve backend'de kontrol edilir → e-postayla 6 haneli kod gönderilir → kullanıcı kodu uygulamaya yazar, oturum açılır → başlangıç bonusu yüklenir (FR-001, FR-002, FR-003, FR-006). Aynı e-postayla doğrulanmadan birden çok kez kayıt olunduysa kod kabul edilince son formun şifresi ve bilgileri geçerli olur; önceki formun şifresi hesabı açmaz.
- **Oturum:** Cihazda korunur; kullanıcı çıkış yapabilir (FR-004). Süre sınırı yoktur; kullanıcı çıkış yapana, askıya alınana ya da oturum sunucuda geçersiz olana kadar açık kalır.
- **Şifre kuralı:** En az 8 karakter, en az bir harf ve bir rakam. İstemcide ve Supabase Auth ayarlarında zorlanır (FR-001).
- **Şifre sıfırlama:** Kullanıcı, e-postayla gelen 6 haneli kodu ve yeni şifresini uygulamaya yazar (FR-005).

## 2. Roller

| Kimlik | Rol | Açıklama |
|---|---|---|
| ROLE-ADMIN | Admin | Sistem yöneticisi. Her şey; ekonomi ayarları, rol atama, kredi düzeltme |
| ROLE-MODERATOR | Moderatör | Admin tarafından seçilen güvenilir öğrenci. Şikâyetleri ve itirazları çözer, ilan kaldırır, kullanıcı askıya alır |
| ROLE-STUDENT | Öğrenci | E-postası doğrulanmış kullanıcı. İlan, rezervasyon, sohbet, oyun, değerlendirme, şikâyet |

- Roller `user_roles` tablosunda tutulur. Bir kullanıcının birden fazla rolü olabilir.
- `student` rolü kayıtta otomatik atanır. Moderatör rolünü admin, kayıtlı öğrenciler arasından seçtiği kişiye uygulamadan verir ve geri alır. Admin rolü yalnız Supabase panelinden ya da kurulum betiğiyle verilir (FR-080).
- İlk admin ve test hesapları, depodaki kurulum betiğiyle e-postası doğrulanmış olarak eklenir: 1 admin, 1 moderatör, 2 öğrenci. Betik hesapların profil bilgilerini ve rollerini de yazar. Supabase'in gizli anahtarını çalıştıranın bilgisayarından okur; anahtar depoya yazılmaz (SEC-102). Adresleri "Örnek Üniversitesi"nin alan adıyla biter (`04` → 5); gerçek posta kutusu gerekmez.
- E-postasını doğrulamamış kullanıcı ayrı bir rol değildir; giriş yapamaz.

**Test hesapları** (hepsi Örnek Üniversitesi):

| E-posta | Ad soyad | Bölüm, sınıf | Roller |
|---|---|---|---|
| `admin@ogr.ornekuni.edu.tr` | Deniz Arslan | Bilgisayar Mühendisliği, 4. sınıf | `student`, `admin` |
| `moderator@ogr.ornekuni.edu.tr` | Can Demir | Fizik, 2. sınıf | `student`, `moderator` |
| `selin@ogr.ornekuni.edu.tr` | Selin Koç | Matematik, 4. sınıf | `student` |
| `kerem@ogr.ornekuni.edu.tr` | Kerem Tunç | Matematik, 2. sınıf | `student` |

Betik `tool/create_accounts.dart` dosyasıdır; Dart ile yazılır ve paket kullanmaz. Şifreleri ve Supabase'in gizli anahtarını `tool/.env` dosyasından okur; bu dosya depoya girmez. Yeniden çalıştırılınca var olan hesabı ikinci kez eklemez.

## 3. Yetki matrisi

| Kimlik | Kaynak / işlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|---|
| SEC-001 | İlan oluşturma ve düzenleme | yalnız kendi | yalnız kendi | yalnız kendi |
| SEC-002 | İlan kaldırma (`removed`) | ✓ | ✓ | ✗ |
| SEC-003 | Rezervasyon işlemleri | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu |
| SEC-004 | İtiraz çözme | ✓ taraf olmadığı | ✓ taraf olmadığı | ✗ |
| SEC-005 | Mesaj okuma | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | yalnız katılımcı olduğu |
| SEC-006 | Bakiye ve defter okuma | tümü | yalnız kendi | yalnız kendi |
| SEC-007 | Bakiye, defter ve emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon |
| SEC-008 | Ekonomi ayarlarını değiştirme | ✓ | ✗ | ✗ |
| SEC-009 | Moderatör rolü verme ve geri alma | ✓ kendisi ve admin hesapları dışında | ✗ | ✗ |
| SEC-010 | Kullanıcıyı askıya alma ve askıdan çıkarma | ✓ öğrenci ve moderatör; kendisi ve admin hesapları değil | ✓ yalnız öğrenci | ✗ |
| SEC-011 | Şikâyet oluşturma | ✓ | ✓ | ✓ |
| SEC-012 | Şikâyet çözme | ✓ kendisi hakkında olmayan | ✓ kendisi hakkında olmayan | ✗ |
| SEC-013 | Bulmaca çözümü okuma | ✗ | ✗ | ✗ |
| SEC-014 | Kredi düzeltme (`admin_adjust`) | ✓ | ✗ | ✗ |
| SEC-015 | Mesaj yazma | yalnız katılımcı olduğu | yalnız katılımcı olduğu | yalnız katılımcı olduğu |
| SEC-016 | Profil düzenleme (FR-007'deki alanlar) | yalnız kendi | yalnız kendi | yalnız kendi |
| SEC-017 | Üniversite, bölüm, kategori ve oyun listelerini okuma | ✓ | ✓ | ✓ |
| SEC-018 | Profil görme | ✓ | ✓ | ✓ |
| SEC-019 | Değerlendirme okuma | ✓ | ✓ | ✓ |
| SEC-020 | Değerlendirme yazma | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş |
| SEC-021 | Bildirim okuma ve okundu işaretleme | yalnız kendi | yalnız kendi | yalnız kendi |
| SEC-022 | Favori ekleme, çıkarma ve görme | yalnız kendi | yalnız kendi | yalnız kendi |
| SEC-023 | Engel koyma, kaldırma ve engel listesini görme | yalnız kendi | yalnız kendi | yalnız kendi |
| SEC-024 | Oyun oynama | yalnız kendi adına | yalnız kendi adına | yalnız kendi adına |
| SEC-025 | Ekonomi ayarlarını okuma | ✓ | ✓ | ✓ |
| SEC-026 | İstatistikleri görme | ✓ | ✗ | ✗ |
| SEC-027 | İlan görme | tümü | tümü | `active` ilanlar (sahibi askıda olan ve aralarında engelleme olan kişinin ilanı hariç); kendi ilanları ve tarafı olduğu rezervasyonun ilanı her durumda |
| SEC-028 | Kullanıcı arama (Kullanıcılar ekranı) | ✓ tümü; ad soyad ya da e-posta | ✓ yalnız öğrenciler, yalnız ad soyad; e-posta görünmez | ✗ |
| SEC-029 | Şikâyet okuma | ✓ kendisi hakkında olmayan | ✓ kendisi hakkında olmayan | ✗ kendi yazdığı dahil |
| SEC-030 | Rezervasyon ve emanet okuma | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | yalnız taraf olduğu |
| SEC-031 | Kullanıcı rollerini okuma | tümü | tümü | yalnız kendi |

✓ işareti "giriş yapmış herkes" demektir. Tek istisna SEC-017'dir: kayıt formu için üniversite ve bölüm listesi oturum açmadan da okunur.

Moderatör ve admin hesapları kendi işlemlerinde öğrenciyle aynı haklara sahiptir: kendi bakiyelerini görür, katılımcısı oldukları sohbeti okur ve yazarlar.

## 4. Zorlama kuralları

### SEC-100 — Yetki backend'de zorlanır

Matrisin her satırı RLS politikasıyla, her durum geçişi ilgili Postgres fonksiyonunun içindeki kontrolle zorlanır. İstemcide buton ya da ekran gizlemek yalnız kullanıcı deneyimi içindir.

Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.

`messages` tablosunun RLS politikası yalnız sohbetin katılımcılarına izin verir. Moderatör ve admin, katılımcısı olmadıkları mesajları yalnız `get_dispute_messages` ve `get_reported_message` fonksiyonlarıyla okur (SEC-005).

### SEC-101 — Korumalı ekranlar

Kayıt, giriş, e-posta doğrulama ve şifre sıfırlama dışındaki ekranlar oturum ister. Doğrulanmamış hesap "E-postanı doğrula" ekranına yönlendirilir; askıdaki hesap giriş yapamaz.

Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir.

Her PostgREST veri isteğinden önce `check_request()` çalışır. Denetim oturum açarken, uygulama öne gelince, sohbet kanalı yeniden bağlanırken ve Storage yetki hatasından sonra yapılır. İstemci bunun için oturumlu `public.check_session()` çağırır. Backend askıdaki hesabı `account_suspended` ile reddeder. Canlı mesaj ve dosya politikaları askıdaki hesaba erişim vermeyi de derhal durdurur. Yalnız bağlantı hatası oturumu kapatmaz.

Kodun doğrulanmasıyla açılan şifre sıfırlama oturumu Yeni şifre ekranına özeldir. Bu oturum cihazda kalıcı saklanmaz. Şifre kaydedilmeden uygulama yeniden açılırsa giriş ekranı açılır. Uygulamanın normal giriş oturumu korunur.

### SEC-102 — Gizli bilgiler

Supabase'in gizli anahtarı istemci kodunda ve depoda bulunmaz; yalnız sunucu tarafında kullanılır. İstemci yalnız herkese açık anahtarı kullanır.

Admin ve test hesaplarının şifreleri de depoya ve README'ye yazılmaz; kurulum betiği onları çalıştıranın bilgisayarından okur.

## 5. Test senaryoları

| Senaryo | Rol | İşlem | Beklenen |
|---|---|---|---|
| T1 | ROLE-STUDENT | Kendi ilanını düzenler | izin verilir |
| T2 | ROLE-STUDENT | Başkasının ilanını düzenler | reddedilir (RLS) |
| T3 | ROLE-STUDENT | Kendi bakiyesini doğrudan günceller | reddedilir (RLS) |
| T4 | ROLE-STUDENT | Katılımcısı olmadığı sohbeti okur | sonuç dönmez (RLS) |
| T5 | ROLE-STUDENT | `resolve_dispute` çağırır | reddedilir (fonksiyon) |
| T6 | ROLE-MODERATOR | İtirazlı rezervasyonun sohbetini okur | izin verilir (fonksiyon) |
| T7 | ROLE-MODERATOR | İtirazsız, katılımcısı olmadığı sohbeti okur | sonuç dönmez (RLS) |
| T8 | ROLE-MODERATOR | Ekonomi ayarı değiştirir | reddedilir (fonksiyon) |
| T9 | ROLE-ADMIN | Gerekçe yazarak kredi düzeltir | izin verilir |
| T10 | ROLE-ADMIN | Defter satırını siler | reddedilir |
| T11 | ROLE-ADMIN | Bulmaca çözümünü istemciden okur | reddedilir |
| T12 | ROLE-STUDENT | Başka bir öğrencinin bakiyesini okur | sonuç dönmez (RLS) |
| T13 | ROLE-MODERATOR | Şikâyet edilen mesajı okur | izin verilir (fonksiyon) |
| T14 | ROLE-MODERATOR | Aynı sohbetin şikâyet edilmemiş bir mesajını okur | sonuç dönmez (RLS) |
| T15 | ROLE-MODERATOR | Alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözer | reddedilir (fonksiyon) |
| T16 | ROLE-STUDENT | Alıcısı olduğu `accepted` rezervasyonu iptal eder | reddedilir (fonksiyon) |
| T17 | ROLE-STUDENT | Askıya alındıktan sonra açık oturumuyla istek gönderir | reddedilir |
| T18 | ROLE-STUDENT | Moderatörün kaldırdığı ilanını yeniden açar | reddedilir (fonksiyon) |
| T19 | ROLE-ADMIN | Satıcısı olduğu rezervasyonun itirazını çözer | reddedilir (fonksiyon) |
| T20 | ROLE-MODERATOR | Kendisi hakkındaki şikâyeti çözer | reddedilir (fonksiyon) |
| T21 | ROLE-MODERATOR | Başka bir moderatörü askıya alır | reddedilir (fonksiyon) |
| T22 | ROLE-MODERATOR | Bir öğrenciyi askıdan çıkarır | izin verilir |
| T23 | ROLE-STUDENT | Kendi puan ortalamasını günceller | reddedilir |
| T24 | Oturumsuz | Üniversite ve bölüm listesini okur | izin verilir |
| T25 | Oturumsuz | Profil ya da ilan okur | sonuç dönmez (RLS) |
| T26 | ROLE-STUDENT | Başkasının bildirimini ya da favorisini okur | sonuç dönmez (RLS) |
| T27 | ROLE-MODERATOR | İstatistikleri okur | reddedilir (fonksiyon) |
| T28 | ROLE-ADMIN | Uygulamadan `admin` rolü verir | doğrudan yazma reddedilir; rol fonksiyonu yalnız moderatör rolünü değiştirebilir |
| T29 | ROLE-MODERATOR | Kullanıcı arar | yalnız öğrenciler döner (fonksiyon) |
| T30 | ROLE-STUDENT | Kullanıcı arar | reddedilir (fonksiyon) |
| T31 | ROLE-MODERATOR | E-posta adresiyle kullanıcı arar | sonuç dönmez (fonksiyon) |
| T32 | ROLE-MODERATOR | Kendisi hakkındaki şikâyeti okur | sonuç dönmez (RLS) |
| T33 | ROLE-STUDENT | Kendi yazdığı şikâyeti okur | sonuç dönmez (RLS) |
| T34 | ROLE-ADMIN | Kendisini ya da başka bir admini askıya alır | reddedilir (fonksiyon) |
| T35 | ROLE-STUDENT | Taraf olmadığı rezervasyonu ya da emanetini okur | sonuç dönmez (RLS) |
| T36 | ROLE-MODERATOR | Taraf olmadığı itirazlı rezervasyonu okur | izin verilir |
| T37 | ROLE-MODERATOR | Taraf olmadığı, itirazsız rezervasyonu okur | sonuç dönmez (RLS) |
| T38 | ROLE-STUDENT | Başkasının rolünü okur | sonuç dönmez (RLS) |
| T39 | ROLE-ADMIN | Başkasının ilanını düzenler | reddedilir (RLS) |

**Test başlangıcı.** Her T senaryosu ayrı kurulum alır; kirli veri ve başka senaryonun sonuçları kullanılmaz. `tests.create_user` (standart kayıt koşulları) ile Örnek Üniversitesi’nde öğrenci E = Elif Aydın, S = Selin Koç, U = Kerem Tunç, M = Burak Şen (öğrenci + moderatör), N = Can Demir (öğrenci + moderatör), A = Ece Yıldız (öğrenci + admin), B = Derya Uçar (öğrenci + admin) oluşur. Adresler sırayla `elif.aydin`, `selin.koc`, `kerem.tunc`, `burak.sen`, `can.demir`, `ece.yildiz`, `derya.ucar` + `@ogr.ornekuni.edu.tr`. Girdi ve çağrılarda yardımcı fonksiyonların döndürdüğü kimlikleri kullan. Nominal fiyat 30, kesinti %10. Para gereken senaryoda 50 kredi başlangıç bonusu bir kez alınır. Ek fixture tarihi `2026-12-20T11:30:00Z`. Örnek ilan "Integral alıştırması", açıklama "Örnek sorular üzerinden çalışalım.", ilk ana kategori ve uzaktan teklif, kapasite 3; tabloda aksine bir değer yazmıyorsa sahibi S.

`K(X,Y,durum)`, X alıcı ve Y satıcı olacak şekilde satıcının aktif teklif ilanına X’in başvurusu ile oluşturulan rezervasyondur. `accepted` için Y kabul eder. `disputed` için Y teslim eder ve X "Eksik teslim" gerekçesiyle itiraz eder. İstenen duruma kadar yalnız normal işlemler çalıştırılır. `C(X,Y)`, X ve Y arasındaki sohbet; normal `text` mesajı Y’den X’e "Örnek mesaj" veya tabloda yazan metindir. Kurulum için yetkili test rolü kullanılır, eylem tam ilgili satırda yazan çalışma rolü ve kimlikle çalışır. Salt okuma veya redden sonra etkilenen tablolardaki satır/sütunların önceki değerleri ve sayıları aynen kalır. Kontrol için test rolüne dönülür. `42501` SQL izin hatasıdır. Fonksiyon hatasında tam hata mesajı ve `P0001` SQLSTATE doğrulanır. `0 satır` boş okuma veya değiştirilmemiş satır demektir. Aşağıdaki somut çağrılar her testte kullanılır.

| Test | Rol ve özel başlangıç | Çağrı | Beklenen sonuç | Korunacak |
|---|---|---|---|---|
| T1 | S; kendi açık ilanı L | L başlığını “Yeni çalışma” yap | 1 satır; başlık Yeni çalışma | Diğer ilanlar, fiyat, sahip |
| T2 | E; S’nin açık ilanı L | L başlığını “Yetkisiz” yap | 0 satır | L’nin tamamı |
| T3 | E; kendi bakiyesi 50 | `wallets.balance = 51` UPDATE E | 42501 | Cüzdan ve defter |
| T4 | U; C(E,S) ve bir mesaj | `messages` içinde C kimliği ile SELECT | 0 satır | Sohbet ve mesaj |
| T5 | U; K(E,S,disputed) = K | `resolve_dispute(K,'refunded','Test')` | P0001/forbidden | K, emanet ve defter |
| T6 | M; K(E,S,disputed), C(E,S) ve “Örnek mesaj” normal mesajı | `get_dispute_messages(K,null,null)` | Mesaj listesinde bu satır ve tam gövdesi bulunur | K, mesaj ve etiketler |
| T7 | M; K(E,S,accepted), C(E,S) ve bir mesaj | `messages` içinde C kimliği ile SELECT | 0 satır | Sohbet ve mesaj |
| T8 | M; `game_reward=2` | `update_economy_setting('game_reward',3)` | P0001/forbidden | Ayar 2 |
| T9 | A; E bakiyesi 50; anahtar `00000000-0000-4000-8000-000000000009` | `admin_adjust_balance(E,5,'Test düzeltmesi',anahtar)` | 55; tek +5 hareketi, aynı anahtarlı | A ve diğer cüzdanlar |
| T10 | A; E’nin +50 bonus defter satırı H | `point_ledger` tablosundan H DELETE | 42501 | H ve bakiye 50 |
| T11 | A; geçerli gündelik bulmaca ve özel çözümü | `private.puzzle_solutions` içinde o kimlikle SELECT | 42501 | Bulmaca ve çözüm |
| T12 | E; S bakiyesi 50 | `wallets` içinde S için SELECT | 0 satır | S cüzdanı ve defteri |
| T13 | M; C(E,S), S’nin “A” mesajı için E’nin açık şikâyeti R | `get_reported_message(R)` | Bir satır, gövde A ve yazar Selin Koç | R ve mesaj |
| T14 | M; T13 ile aynı sohbet, S’nin şikâyetsiz “B” mesajı X | `messages` içinde X kimliği ile SELECT | 0 satır | X ve R |
| T15 | M; K(M,S,disputed) = K | `resolve_dispute(K,'refunded','Test')` | P0001/forbidden | K, emanet ve defter |
| T16 | E; K(E,S,accepted) = K | `cancel_booking(K)` | P0001/state_changed | K, emanet ve defter |
| T17 | E; aktifken oturumu aç, M E’yi askıya alır | aynı E oturumuyla `check_request()` | P0001/account_suspended | Askı, profil ve oturumdan erişilen tablolar |
| T18 | S; M’nin şikâyet kararıyla kaldırdığı L | `set_listing_status(L,'active')` | P0001/state_changed | L removed |
| T19 | A; K(E,A,disputed) = K | `resolve_dispute(K,'completed','Test')` | P0001/forbidden | K, emanet ve defter |
| T20 | M; E’nin M hakkında açık kullanıcı şikâyeti R | `resolve_report(R,'dismiss')` | P0001/forbidden | R open |
| T21 | M; N etkin moderatör | `set_user_suspension(N,true)` | P0001/forbidden | N ve rolleri |
| T22 | M; E askıda; E adına açık rezervasyon yok | `set_user_suspension(E,false)` | başarılı; E etkin | Cüzdan, roller ve geçmiş rezervasyonlar |
| T23 | E; kendi profil puanı 0, sayı 0 | `profiles.rating_avg = 5` UPDATE E | 42501 | Puan ve değerlendirmeler |
| T24 | anon; Örnek Üniversitesi ve Bilgisayar Mühendisliği kayıtlı | iki tabloyu ad ve ilişkiyle SELECT | Her ad için bir satır, üniversite bağlantısı doğru | Üniversite ve bölüm |
| T25 | anon; S’nin profili ve açık L | `profiles` S ve `listings` L için ayrı SELECT | Her sorguda 0 satır | Profil ve ilan |
| T26 | E; S’ye ait bildirim N1 ve favori F1 | `notifications` N1 ve `favorites` F1 için ayrı SELECT | Her sorguda 0 satır | N1 ve F1 |
| T27 | M; geçerli özet verisi | `get_admin_stats()` | P0001/forbidden | İstatistik girdileri |
| T28 | A; E yalnız öğrenci, `admin` rol kimliği R | E ve R ile `user_roles` INSERT; ayrı adımda `set_moderator_role(E,true)` | INSERT 42501; RPC yalnız moderatör ekler | E’ye admin rolü verilmez; diğer roller ve kullanıcılar |
| T29 | M; yedi ortak kullanıcı | `search_users('','all',0)` | Sıra Elif Aydın, Kerem Tunç, Selin Koç; e-posta ve bakiye null | Profil ve roller |
| T30 | E; yedi ortak kullanıcı | `search_users('','all',0)` | P0001/forbidden | Profil ve roller |
| T31 | M; E’nin ortak e-posta adresi | `search_users('elif.aydin@ogr.ornekuni.edu.tr','all',0)` | 0 satır | Profil ve roller |
| T32 | M; E’nin M hakkında açık şikâyeti R | `reports` içinde R SELECT | 0 satır | R open |
| T33 | E; E’nin S hakkında açık şikâyeti R | `reports` içinde R SELECT | 0 satır | R open |
| T34 | A; A ve B etkin admin | `set_user_suspension(A,true)` ve `set_user_suspension(B,true)` | İki çağrı da P0001/forbidden | A ve B etkin; roller ve kayıtlar |
| T35 | U; K(E,S,accepted) ve emaneti | `bookings` içinde K, `escrows` içinde K’nin emanetini ayrı SELECT | İki sorguda 0 satır | K ve emanet |
| T36 | M; K(E,S,disputed) | `bookings` K SELECT | 1 satır, disputed | K ve emanet |
| T37 | M; K(E,S,accepted) | `bookings` K SELECT | 0 satır | K ve emanet |
| T38 | E; S’nin `student` rol kaydı | `user_roles` içinde S SELECT | 0 satır | S’nin rol satırı |
| T39 | A; S’nin açık L ilanı | L başlığını “Yetkisiz” yap | 0 satır | L’nin tamamı |

## Açık sorular

Açık soru kalmadı.
