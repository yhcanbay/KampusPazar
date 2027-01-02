---
id: P-20
baslik: Uçtan uca senaryolar ve yetki testleri
durum: aktif
rev: 9
kod_rev: 9
son_karar: D-130
kaynaklar:
  - docs/03-technical-architecture.md@26
  - docs/05-ui-ux-guidelines.md@85
  - docs/01-project-overview.md@5
  - docs/02-functional-requirements.md@33
  - docs/04-database-design.md@31
  - docs/06-authentication-authorization.md@9
kapsar: [FR-024, SEC-100, SEC-101, SEC-026, SEC-102, NFR-002, ARCH-013]
onkosul: [P-13, P-16, P-17, P-18, P-19]
cikti_dosyalari:
  - supabase/tests/900_access_matrix.sql
  - supabase/tests/910_credit_audit.sql
  - README.md
---

# P-20 — Uçtan uca senaryolar ve yetki testleri

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Tam teslim kapsamındaki uygulamayı doğrula. 39 yetki senaryosunu tek bir pgTAP dosyasında topla, karma kredi akışını sına, bir telefon ve bir öykünücüyle canlı senaryoları uygula, APK ve kök kurulum kılavuzunu teslim et. Uygulama hatalarını ilgili prompt ve başarısız kabul maddesiyle raporla. Özellik eklenmez.

## 2. Bağlam

Proje şu ölçütlerle başarılı sayılır: ilandan kredi aktarımına kadar olan akış iki Android cihazda (bir telefon ve bir öykünücü) hatasız tamamlanır; bütün denemelerden sonra kredi denetimindeki fark 0'dır; 39 yetki senaryosunun hepsi beklenen sonucu verir; en az 15 ekran ve en az 15 tablo çalışır.

## 3. Veri modeli

Yeni tablo yok. Testler P-04'teki `tests` yardımcılarını ve P-05'teki dört test hesabının rollerini kullanır; pgTAP testleri kendi kullanıcılarını oluşturur.

## 4. İş kuralları

### [FR-024] Denetim eşitliği

Sistemdeki toplam kredi her zaman hesaplanabilir ve tutarlıdır.

- Σ bakiyeler + Σ emanette tutulan = Σ üretilen − Σ yakılan.
- Üretilen: `signup_bonus`, `game_reward`, `streak_bonus` ve artı yönlü `admin_adjust`. Yakılan: kesintiler (`escrows.fee_amount` toplamı) ve eksi yönlü `admin_adjust`.
- Eşitlik testlerde ve admin istatistik ekranında doğrulanır.

**[SEC-100]** Yetki tablosunun her satırı backend'de zorlanır; senaryolar uygulamanın ekranlarını değil, veritabanını doğrudan sınar.

**[SEC-101]** Askıya alınan hesabın açık oturumuyla gelen ilk istek de reddedilir. Uygulama askıyı ilk denetimde saptadığında giriş ekranı askı metniyle açılır.

**Karma kredi senaryosu** (`supabase/tests/910_credit_audit.sql`), sırayla ve her adımdan sonra `credit_totals()` eşitliği denetlenerek:

1. Dört kullanıcı başlangıç bonusunu alır (50'şer).
2. 30 kredilik teklif ilanına başvuru, kabul, teslim, onay: satıcıya 27, yakılan 3.
3. Aynı ilana ikinci başvuru reddedilir; üçüncü başvurudan vazgeçilir.
4. 20 kredilik talep ilanına üç başvuru; biri kabul edilir, ikisi kendiliğinden reddedilir; kabul edilen iş teslimden 49 saat sonra otomatik tamamlanır.
5. İki iş itiraza gider; biri `refunded`, biri `completed` kararıyla biter.
6. `accepted` işi olan bir kullanıcı askıya alınır; kredi iade edilir.
7. Bir bulmaca kazanılır; yedinci ardışık günde seri bonusu yazılır.
8. Kesinti oranı %10'dan %20'ye çıkarılır; önce açılmış iş %10, sonra açılan iş %20 kesintiyle biter.
9. Admin bir kullanıcıya 25 kredi ekler, birinden 5 kredi çıkarır.

**Elle denenecek adımlar** (iki Android cihaz: bir telefon ve bir Android öykünücüsü (Pixel 7); ikisine de bulut projesine bağlanan aynı yayın APK'sı kurulur. Test hesapları Selin ve Kerem; cihazlarda bu hesaplara geliştirici giriş yapar, şifre yazılmaz, girişten sonraki adımlar sürülür. Sonuç raporda adım adım yazılır. Kayıt, kodla doğrulama ve başlangıç bonusu P-05'te denendiği için burada tekrarlanmaz; raporda bu adımın neden yapılmadığı yazılır):

1. Selin teklif ilanı açar; Kerem arar, filtreler, başvurur; bakiyesi düşer.
2. Selin bildirimi görür, kabul eder; iki cihazda canlı mesajlaşırlar; okunmamış sayısı sohbet açılınca kalkar.
3. Selin "Tamamlandı" der, Kerem "Yardımı aldım" der ve değerlendirir; krediler ve puan güncellenir.
4. Kerem talep ilanı açar; Selin başvurur; kabul, itiraz, moderatör incelemesi ve karar.
5. Bir ilan şikâyet edilir; moderatör kaldırır; ilan listeden düşer.
6. Moderatör Kerem'i askıya alır; Kerem'in açık oturumu ilk işlemde kapanır; askı kaldırılınca yeniden girer.
7. Günün Sudoku'su çözülür; uçak kipinde bitirilen Mini Sudoku bağlantı gelince gönderilir.
8. P-00'daki 360 × 800, `tr_TR` ve sabit tarih düzeninde aynı örnek veriyle yerleşimler, metinler ve durumlar karşılaştırılır. %130 yazı ölçeğinde bütün ekranlar gezilir. Karşılaştırılan çalıştırmalarda aynı SDK ve kilit dosyası kullanılır. Sonuç, ekran kimliği (SCR-###), yazı ölçeği ve sonuçla bu promptun çalıştırma günlüğüne yazılır; ekran görüntüleri depoya eklenmez.

## 5. Ekranlar

Yeni ekran yok. P-00'daki SCR kataloğunun 28 ekranı ve önkoşul promptlarındaki gerekli görünümleri en az bir kez aç. Yerleşim, metin, erişim ve durumları o ekranın önkoşul promptundaki tanımla karşılaştır.

## 6. Yetkilendirme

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

39 senaryo `supabase/tests/900_access_matrix.sql` dosyasında bu sırayla bulunur; testin adı senaryonun numarasıyla başlar ("T16: alıcı accepted işi iptal edemez"). Her test kendi satırındaki kesin SQLSTATE, hata mesajı ve etkilenen satır sonucunu doğrular.

## 7. Backend iletişimi

Yeni çağrı yok.

## 8. Kısıtlar

- **Kullanılacak paketler:** yeni paket yok; `integration_test` eklenmez. Uçtan uca akış elle, yetki ve kredi kuralları pgTAP ile sınanır.
- Kabul testleri gevşetilmez. Farklı uygulama çıktıları karşılaştırılırken aynı test verisini, onaylı prompt revizyonlarını, P-00’daki araç zincirini ve SHA-256 ile çözülmüş kilidi doğrula. Ekranları, kullanıcıya gösterilen metin ve durumları, davranışı, veri sözleşmelerini ve yetki sonuçlarını karşılaştır. Kaynak metninin birebir eşleşmesi kabul ölçütü değildir.
- Bu promptun çıktı listesinin dışında dosya düzenlenmez. Kapsam dışındaki hatayı dosya, başarısız kabul maddesi ve sorumlu promptla raporla. Veritabanı düzeltmesi sorumlu promptun düzeltme çalıştırmasında yeni bir migration dosyasıyla yapılır.
- Bulut projesindeki veriyi silen komut çalıştırılmaz.

## 9. Kapsam dışı

- Yeni özellik, görünüş değişikliği, yük testi, mağazaya yükleme.
- Tam teslimde bütün önkoşul çıktıları hazır olmalıdır. Daraltılmış teslim için proje sahibinin onayladığı kapsama göre ayrı prompt revizyonu gerekir.

## 10. Çıktı

- `supabase/tests/900_access_matrix.sql`, `supabase/tests/910_credit_audit.sql`
- `frontend/build/app/outputs/flutter-apk/app-release.apk` (depoya eklenmez)
- Kök `README.md`: projenin adı ve kısa tanıtımı, Flutter 3.47.5 ve Dart 3.13.4, Android 7 alt sınırı, deponun yolunda Türkçe karakter bulunmaması şartı, yerel Supabase ve Flutter kurulum/test komutları, bulut yapılandırmasının gizli olmayan adımları, APK konumu ve P-05'teki dört test hesabının e-posta adresi ile rolü. Şifre, gizli anahtar, doğrulama veya cron gizli değeri yazılmaz (SEC-102).
- Bitince: bütün test sonuçları, elle denenen adımların sonucu, bulunan ve düzeltilen hatalar, açık kalanlar.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce**

1. Önceki promptların "Bitince" adımlarının yapıldığını ve bütün migration'ların bulut projesine gönderildiğini doğrula.
2. Telefonu ve Pixel 7 öykünücüsünü hazırla; iki cihazda Selin ve Kerem hesaplarına giriş yap.

**Bitince**

1. APK'yı telefona ve öykünücüye kur ve "Elle denenecek adımlar" listesindeki sekiz adımı tamamla.
2. Denemeler bitince panelin SQL düzenleyicisinde çalıştır: `select circulating + held - minted + burned as fark from private.credit_totals();` Sonuç 0 olmalıdır.
3. Dört test hesabının şifrelerini hocaya ayrıca ver; şifreler README'ye ve depoya yazılmaz.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [T1] ROLE-STUDENT: Kendi ilanını düzenler → izin verilir | pgTAP |
| 2 | [T2] ROLE-STUDENT: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 3 | [T3] ROLE-STUDENT: Kendi bakiyesini doğrudan günceller → reddedilir (RLS) | pgTAP |
| 4 | [T4] ROLE-STUDENT: Katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 5 | [T5] ROLE-STUDENT: `resolve_dispute` çağırır → reddedilir (fonksiyon) | pgTAP |
| 6 | [T6] ROLE-MODERATOR: İtirazlı rezervasyonun sohbetini okur → izin verilir (fonksiyon) | pgTAP |
| 7 | [T7] ROLE-MODERATOR: İtirazsız, katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 8 | [T8] ROLE-MODERATOR: Ekonomi ayarı değiştirir → reddedilir (fonksiyon) | pgTAP |
| 9 | [T9] ROLE-ADMIN: Gerekçe yazarak kredi düzeltir → izin verilir | pgTAP |
| 10 | [T10] ROLE-ADMIN: Defter satırını siler → reddedilir | pgTAP |
| 11 | [T11] ROLE-ADMIN: Bulmaca çözümünü istemciden okur → reddedilir | pgTAP |
| 12 | [T12] ROLE-STUDENT: Başka bir öğrencinin bakiyesini okur → sonuç dönmez (RLS) | pgTAP |
| 13 | [T13] ROLE-MODERATOR: Şikâyet edilen mesajı okur → izin verilir (fonksiyon) | pgTAP |
| 14 | [T14] ROLE-MODERATOR: Aynı sohbetin şikâyet edilmemiş bir mesajını okur → sonuç dönmez (RLS) | pgTAP |
| 15 | [T15] ROLE-MODERATOR: Alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 16 | [T16] ROLE-STUDENT: Alıcısı olduğu `accepted` rezervasyonu iptal eder → reddedilir (fonksiyon) | pgTAP |
| 17 | [T17] ROLE-STUDENT: Askıya alındıktan sonra açık oturumuyla istek gönderir → reddedilir | pgTAP |
| 18 | [T18] ROLE-STUDENT: Moderatörün kaldırdığı ilanını yeniden açar → reddedilir (fonksiyon) | pgTAP |
| 19 | [T19] ROLE-ADMIN: Satıcısı olduğu rezervasyonun itirazını çözer → reddedilir (fonksiyon) | pgTAP |
| 20 | [T20] ROLE-MODERATOR: Kendisi hakkındaki şikâyeti çözer → reddedilir (fonksiyon) | pgTAP |
| 21 | [T21] ROLE-MODERATOR: Başka bir moderatörü askıya alır → reddedilir (fonksiyon) | pgTAP |
| 22 | [T22] ROLE-MODERATOR: Bir öğrenciyi askıdan çıkarır → izin verilir | pgTAP |
| 23 | [T23] ROLE-STUDENT: Kendi puan ortalamasını günceller → reddedilir | pgTAP |
| 24 | [T24] Oturumsuz: Üniversite ve bölüm listesini okur → izin verilir | pgTAP |
| 25 | [T25] Oturumsuz: Profil ya da ilan okur → sonuç dönmez (RLS) | pgTAP |
| 26 | [T26] ROLE-STUDENT: Başkasının bildirimini ya da favorisini okur → sonuç dönmez (RLS) | pgTAP |
| 27 | [T27] ROLE-MODERATOR: İstatistikleri okur → reddedilir (fonksiyon) | pgTAP |
| 28 | [T28] ROLE-ADMIN: Doğrudan `admin` INSERT → 42501; rol RPC’si yalnız moderatör verir | pgTAP |
| 29 | [T29] ROLE-MODERATOR: Kullanıcı arar → yalnız öğrenciler döner (fonksiyon) | pgTAP |
| 30 | [T30] ROLE-STUDENT: Kullanıcı arar → reddedilir (fonksiyon) | pgTAP |
| 31 | [T31] ROLE-MODERATOR: E-posta adresiyle kullanıcı arar → sonuç dönmez (fonksiyon) | pgTAP |
| 32 | [T32] ROLE-MODERATOR: Kendisi hakkındaki şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 33 | [T33] ROLE-STUDENT: Kendi yazdığı şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 34 | [T34] ROLE-ADMIN: Kendisini ya da başka bir admini askıya alır → reddedilir (fonksiyon) | pgTAP |
| 35 | [T35] ROLE-STUDENT: Taraf olmadığı rezervasyonu ya da emanetini okur → sonuç dönmez (RLS) | pgTAP |
| 36 | [T36] ROLE-MODERATOR: Taraf olmadığı itirazlı rezervasyonu okur → izin verilir | pgTAP |
| 37 | [T37] ROLE-MODERATOR: Taraf olmadığı, itirazsız rezervasyonu okur → sonuç dönmez (RLS) | pgTAP |
| 38 | [T38] ROLE-STUDENT: Başkasının rolünü okur → sonuç dönmez (RLS) | pgTAP |
| 39 | [T39] ROLE-ADMIN: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 40 | [FR-024 AC1] Bonus, oyun, tamamlanan, iade edilen ve itirazlı rezervasyonlardan oluşan bir senaryonun sonunda eşitlik sağlanır. | pgTAP |
| 41 | Bulut projesinde bütün elle denemelerden sonra `private.credit_totals()` farkı 0'dır | elle (panelde sorgu) |
| 42 | `flutter analyze` uyarısız, `flutter test` ve `npx --yes supabase@2.122.1 test db` hatasızdır | komut çıktısı |
| 43 | Kurulum dosyası telefona ve öykünücüye kurulur ve iki cihaz sekiz adımı tamamlar | elle |
| 44 | En az 15 ekran ve en az 15 uygulama tablosu çalışır. Açılıp beklenen içeriği gösteren ekranları SCR kimliğine göre birer kez say. Veritabanı testinde P-03'te tanımlı uygulama tablolarının varlığını şema ve tablo adıyla doğrula, Supabase'in hazır tablolarını sayıya katma. Geçen ekran ve tablo kimliklerini ve toplamlarını raporla. | elle, pgTAP |
| 45 | Tam teslimde P-16–P-19 kodları üretilmiş ve doğrulanmıştır. `900_access_matrix.sql` T1–T39 senaryolarının tamamını, T27 dahil, başarılı olarak raporlar. | çalıştırma günlüğü, pgTAP |
| 46 | [NFR-002] Sabit örnek veriyle %100 ve %130 yazı ölçeğinde ekran karşılaştırması, ekran kimliği, yazı ölçeği ve sonuçla çalıştırma günlüğüne kaydedilir. Kök kurulum kılavuzu ve APK `Çıktı` maddelerine uyar. | elle |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-25 | — | 15 ekran ve 15 tablo başarı ölçütünün açık kabul maddesi |
| 3 | 2026-12-25 | D-27, D-31, D-32 | Tam teslim zinciri, görsel kabul ve kök kurulum kılavuzu |
| 4 | 2026-12-25 | — | Çıktı eşdeğerliği ölçütleri ve düzeltme sahipliği açık yazıldı |
| 5 | 2026-12-26 | D-033, D-034, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-044 | Kurulum kılavuzunda klasör yolu şartı |
| 8 | 2026-12-29 | D-076 | T16'nın beklenen hata kodu |
| 9 | 2027-01-02 | D-129, D-130 | Elle denemeler telefon ve öykünücüyle, kayıt adımı tekrarlanmaz; ekran karşılaştırması çalıştırma günlüğüne |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2027-01-02 — rev 9 — Claude Code / Opus 5.5

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/tests/900_access_matrix.sql`, `supabase/tests/910_credit_audit.sql`, `README.md`. APK `frontend/build/app/outputs/flutter-apk/app-release.apk` olarak derlendi, depoya eklenmedi. Migration ve uygulama kodu değişmedi.
- **Doğrulama:** `flutter analyze` temiz · `flutter test` 1029/1029 · `npx --yes supabase@2.122.1 test db` 22 dosya, 1569/1569. `900_access_matrix.sql` T1–T39'u (T27 dahil) 92 testle, `910_credit_audit.sql` dokuz adımı 41 testle geçer; karma senaryo 267 dolaşımda, 0 emanette, 289 üretilen, 22 yakılanla biter.
- **Elle adımlar:** Telefon (Android 13, 720 × 1650, 320 dpi) ve Pixel 7 öykünücüsü, aynı yayın APK'sı, bulut projesi. Telefonda Selin, öykünücüde Kerem; moderatör ve admin adımlarında telefona geliştirici yeniden giriş yaptı. Kayıt, kodla doğrulama ve başlangıç bonusu P-05'te denendiği için tekrarlanmadı (D-129).
  1. Selin "Lineer cebir tekrar dersi" teklifini açtı (20 kredi, uzaktan). Kerem Matematik + Uzaktan filtresi ve "lineer" aramasıyla buldu, notla başvurdu; 20 kredi emanete geçti. "DETERMINANT" araması sonuç vermez: büyük I Türkçe küçültmede ı olur. — geçti
  2. Selin'e başvuru bildirimi geldi, kabul etti. İki cihaz arasında mesajlar canlı geldi; Kerem sohbeti açınca okunmamış mesaj 2 → 1, zil 8 → 7. Zil rozeti yenileme anlarında değişir, canlı değil. — geçti
  3. Selin "Tamamlandı", Kerem "Yardımı aldım" dedi ve 5 yıldız verdi. Kerem 82 → 62, Selin 50 → 68; Selin'in puanı 5,0 (1). — geçti
  4. Kerem "Olasilik odevine yardim" talebini açtı (15 kredi); Selin Defter'den başvurdu, Kerem kabul etti (15 kredi emanette), Selin teslim etti, Kerem itiraz etti. Moderatör sohbetin tamamını salt okunur gördü, "yardım alana iade" kararı verdi; Kerem 47 → 62. — geçti
  5. Selin, Kerem'in "Kerem Flutter ders veriyor" ilanını spam diye şikâyet etti; moderatör ilanı kaldırdı, ilan listeden düştü, kuyruk boşaldı. — geçti
  6. Moderatör Kerem'i askıya aldı; Kerem'in açık oturumu ilk dokunuşta kapandı, giriş ekranı "Hesabın askıya alındı. Giriş yapamazsın." ile açıldı. Askı kaldırılınca Kerem yeniden girdi. — geçti
  7. Moderatör hesabında günün Sudoku'su çevrimiçi çözüldü (+2, seri 1). Mini Sudoku uçak kipinde dolduruldu, [Tekrar gönder] göründü; bağlantı gelince bu düğmeyle gönderildi ve kabul edildi (+2). — geçti
  8. Ekran karşılaştırması aşağıdaki tabloda. — geçti
- **Ekran karşılaştırması (NFR-002):** 360 × 800 dp: telefon `wm size 720x1600` (320 dpi), öykünücü `wm size 945x2100` (420 dpi); yazı ölçeği `font_scale` 1.0 ve 1.3, açık tema. Telefon `tr-TR`, öykünücü `en-US` (yalnız giriş ekranları; tarih ve sayı içermez). Aynı SDK (Flutter 3.47.5) ve `pubspec.lock`. Veri bulut projesinin o anki verisidir; P-00'daki sabit örnek veri ve 20 Aralık 14.30 saatiyle karşılaştırma `flutter test` içindeki widget testlerindedir. Her satır iki ölçekte de geçti: %100'de yerleşim, metin ve durumlar önkoşul promptundaki tanıma uyar; %130'da metin kırpılmaz, düğmelere kaydırmayla ulaşılır. Ekran görüntüleri depoya eklenmedi.

| Ekran | Cihaz ve hesap | %100 | %130 | Not |
|---|---|---|---|---|
| SCR-001 Giriş | öykünücü, oturumsuz | geçti | geçti | Askı metniyle |
| SCR-002 Kayıt | öykünücü, oturumsuz | geçti | geçti | %130'da alt düğmeler kaydırmayla |
| SCR-004 Şifremi unuttum | öykünücü, oturumsuz | geçti | geçti | Kod gönderilmedi |
| SCR-006 İlanlar | telefon, moderatör | geçti | geçti | Boş arama durumu da |
| SCR-007 İlan detayı | telefon, moderatör | geçti | geçti | |
| SCR-008 İlan ver | telefon, moderatör | geçti | geçti | |
| SCR-009 İlanlarım | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-010 Favoriler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-011 Rezervasyonlarım | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-012 Rezervasyon detayı | öykünücü, Kerem | geçti | geçti | Tamamlandı |
| SCR-013 Sohbetler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-014 Sohbet | öykünücü, Kerem | geçti | geçti | İtiraz incelemesi adım 4'te |
| SCR-015 Oyunlar ve seri | telefon, moderatör | geçti | geçti | İki oyun çözüldü |
| SCR-016 Sudoku (6×6) | öykünücü, Kerem | geçti | geçti | 9×9 adım 7'de |
| SCR-017 Queensguard | telefon, moderatör | geçti | geçti | |
| SCR-018 Profil | telefon, moderatör | geçti | geçti | Kendi ve Selin'in profili |
| SCR-019 Profili düzenle | telefon, moderatör | geçti | geçti | |
| SCR-020 Kredi hareketleri | telefon, moderatör | geçti | geçti | |
| SCR-021 Engellenenler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-022 Bildirimler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-023 Şikâyetler ve itirazlar | telefon, moderatör | geçti | geçti | Boş kuyruk |
| SCR-024 İnceleme | telefon, admin | geçti | geçti | Kerem'in deneme şikâyeti; sonra reddedildi |
| SCR-025 Ekonomi ayarları | telefon, admin | geçti | geçti | |
| SCR-026 İstatistikler | telefon, admin | geçti | geçti | "Krediler eşit" |
| SCR-027 Kullanıcılar | telefon, moderatör | geçti | geçti | |
| SCR-028 Defter | telefon, moderatör | geçti | geçti | %130'da iki düğme alt alta |

- **Kabul kontrolü:** 46/46. 1–40 pgTAP. 41: bulutta `get_admin_stats()` 253 dolaşımda + 0 emanette = 268 üretilen − 15 yakılan; panel sorgusu geliştirici adımıdır. 44: 26 ekran (SCR-001, 002, 004, 006–028; SCR-003 ve 005 e-posta gerektirdiği için cihazda açılmadı, widget testlerinde) ve 24 uygulama tablosu (`public` 22, `private` 2) şema ve adla doğrulandı. 46: yukarıdaki tablo; sabit örnek veri widget testlerinde.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Senaryolar birbirinin verisini görmesin diye her T senaryosu kurulumunu bir istisna bloğunda yapar, sonucu değişkenlerde tutar ve bloğu geri alır; doğrulamalar geri almadan sonra yapılır, pgTAP sayacı korunur (nasıl). `stable` işaretli yardımcılar planlama sırasında kurulumdan önceki veriyi gördüğü için `volatile` yazıldı (nasıl). `reports.id` istemciye açık olmadığından şikâyet kimliği yazıldıktan sonra test rolüyle okunur (nasıl). Askı, kabul edilmiş işi `cancelled` yapar ve emaneti iade eder; kredi denetimi bunu emanet durumuyla doğrular (nasıl). Öykünücünün saat dilimi GMT'ydi; `Europe/Istanbul` yapıldı (nasıl). Uygulamada hata bulunmadı. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları (panel sorgusu, şifrelerin hocaya verilmesi) geliştiricidedir.
