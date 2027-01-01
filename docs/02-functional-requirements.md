---
tur: dokuman
durum: onayli
rev: 33
son_karar: D-123
guncelleme: 2027-01-01
---

# İşlevsel Gereksinimler

> Sistemin yapması gereken her şey, test edilebilir ve kimlikli maddeler hâlinde.

Kimin neyi yapabildiği `06`'daki yetki matrisinde tanımlıdır; burada yalnız atıf yapılır. Kredi miktarları ve süreler FR-023'teki ayarların başlangıç değerleridir.

**Öncelik:** Bütün gereksinimler yapılacaktır. Süre yetmezse yalnız şunlar, bu sırayla bırakılır: Queensguard (SCR-017), favoriler (FR-071), istatistik ekranı (FR-081), engelleme (FR-072). Kayıt, kredi, ilan, rezervasyon, sohbet, itiraz ve şikâyet bırakılmaz.

## MOD-AUTH — Kimlik doğrulama

### FR-001 — Okul e-postasıyla kayıt

- **Açıklama:** Öğrenci ad soyad, e-posta, şifre, üniversite, bölüm ve sınıf bilgileriyle kaydolur.
- **İş kuralları:**
  - E-posta, seçilen üniversitenin alan adıyla biter: `@` + `email_domain` (ör. `@ogr.ornekuni.edu.tr`).
  - Şifre en az 8 karakterdir; en az bir harf ve bir rakam içerir. Kural Supabase Auth tarafında da zorlanır.
  - Pasif üniversite (`is_active = false`) ile kayıt yapılamaz.
  - Bölüm, seçilen üniversitenin bölümlerinden biridir.
  - Kayıtta `student` rolü otomatik atanır ve bakiyesi 0 olan bir cüzdan oluşturulur.
  - Doğrulanmış hesabı olan bir e-postayla yeniden kayıt olunamaz; kullanıcıya bu söylenir ve e-posta gönderilmez.
  - Doğrulanmamış bir e-postayla yeniden kayıt olunabilir. Kod kabul edilince hesabın şifresi, ad soyadı, bölümü ve sınıfı, kodun yazıldığı telefonda son gönderilen kayıt formundaki gibi olur; önceki formun şifresiyle giriş yapılamaz.
- **Veri:** DM-PROFILES, DM-UNIVERSITIES, DM-DEPARTMENTS, DM-USER-ROLES, DM-WALLETS
- **Yetki:** SEC-101
- **Ekran:** SCR-002
- **Kabul kriterleri:**
  - [ ] AC1: Alan adı seçilen üniversiteyle eşleşen e-postayla kayıt oluşur ve doğrulama e-postası gönderilir.
  - [ ] AC2: Alan adı eşleşmeyen e-postayla kayıt oluşmaz.
  - [ ] AC3: Pasif üniversiteyle kayıt oluşmaz.
  - [ ] AC4: `abc12345` şifresiyle kayıt oluşur; `abc1234`, `abcdefgh` ve `12345678` ile oluşmaz.
  - [ ] AC5: Doğrulanmış bir e-postayla yeniden kayıt denemesi yeni hesap oluşturmaz ve "Bu e-postayla bir hesap var. Giriş yap." gösterilir.
  - [ ] AC6: Doğrulanmamış bir e-postayla başka şifre ve bilgilerle yeniden kayıt olunup kod girilince ikinci formdaki şifreyle giriş yapılır, ilk formdakiyle yapılamaz; ad soyad, bölüm ve sınıf ikinci formdaki gibidir.

### FR-002 — E-posta uzantısı backend'de de kontrol edilir

- **Açıklama:** Uzantı kontrolü istemcide yapılır ve ayrıca Supabase Auth tarafında zorlanır.
- **İş kuralları:**
  - Backend kontrolünü `auth.users` tablosundaki trigger yapar. Trigger e-posta uzantısını, üniversitenin aktif olduğunu ve bölümün o üniversiteye ait olduğunu denetler; profili, `student` rolünü ve cüzdanı da aynı işlemde oluşturur.
  - Kurallardan biri tutmazsa hesap hiç oluşmaz.
- **Veri:** DM-UNIVERSITIES, DM-DEPARTMENTS, DM-PROFILES, DM-USER-ROLES, DM-WALLETS
- **Yetki:** SEC-100
- **Ekran:** SCR-002
- **Kabul kriterleri:**
  - [ ] AC1: İstemci atlanıp doğrudan Supabase Auth'a gönderilen, uzantısı uymayan kayıt isteği reddedilir ve kullanıcı oluşmaz.
  - [ ] AC2: Başka bir üniversitenin bölümüyle gönderilen kayıt isteği reddedilir; kullanıcı, profil ve cüzdan oluşmaz.

### FR-003 — E-posta doğrulaması zorunlu

- **Açıklama:** E-postasını doğrulamamış hesap giriş yapamaz. Hesap, e-postayla gelen 6 haneli kod uygulamaya yazılarak doğrulanır.
- **İş kuralları:**
  - Kod 1 saat geçerlidir. Doğru kod girilince hesap doğrulanır ve oturum açılır; ayrıca giriş yapılmaz.
  - Doğrulanmamış hesapla giriş denendiğinde "E-postanı doğrula" ekranı açılır; ekranda "Tekrar gönder" seçeneği vardır.
  - "Tekrar gönder" yeni bir kod gönderir ve her kullanımdan sonra 60 saniye pasif kalır.
  - Son koddan sonra 60 saniye geçmeden yeniden kayıt olunur ya da kod istenirse e-posta gönderilmez; kullanıcıya biraz beklemesi söylenir.
  - E-postanın konusu: "KampüsMentör doğrulama kodun". Metni: "KampüsMentör hesabını doğrulamak için kodun: 123456. Kod 1 saat geçerlidir. Bu isteği sen yapmadıysan bu e-postayı dikkate alma."
- **Veri:** DM-PROFILES
- **Yetki:** SEC-101
- **Ekran:** SCR-003
- **Kabul kriterleri:**
  - [ ] AC1: Doğrulanmamış hesap doğru şifreyle giriş denediğinde oturum açılmaz ve "E-postanı doğrula" ekranı görünür.
  - [ ] AC2: "Tekrar gönder" yeni bir doğrulama e-postası gönderir.
  - [ ] AC3: Doğru kod girilince oturum açılır ve Defter ekranı görünür.
  - [ ] AC4: Yanlış ya da süresi dolmuş kodla hesap doğrulanmaz ve oturum açılmaz.
  - [ ] AC5: Son koddan sonra 60 saniye geçmeden yeniden kayıt olununca ya da kod istenince "Çok sık denedin. Biraz bekleyip tekrar dene." gösterilir; form korunur.

### FR-004 — Giriş, çıkış ve oturum

- **Açıklama:** Kullanıcı e-posta ve şifreyle giriş yapar; oturumu cihazda korunur; çıkış yapabilir.
- **İş kuralları:**
  - Oturumun süre sınırı yoktur; kullanıcı çıkış yapana, askıya alınana (FR-074) ya da oturum sunucuda geçersiz olana kadar açık kalır.
  - Oturum sunucuda geçersiz olursa (ör. şifre başka bir telefonda değiştirilince) giriş ekranı açılır ve nedeni yazar. Bağlantı hatası oturumu kapatmaz.
- **Veri:** DM-PROFILES
- **Yetki:** SEC-101
- **Ekran:** SCR-001, SCR-018
- **Kabul kriterleri:**
  - [ ] AC1: Giriş yapan kullanıcı uygulamayı kapatıp açtığında oturumu açık kalır.
  - [ ] AC2: Çıkış yapan kullanıcı uygulamayı yeniden açtığında oturumu kapalıdır.
  - [ ] AC3: Oturumu sunucuda geçersiz olan kullanıcıya giriş ekranı ve "Oturumun kapandı. Yeniden giriş yap." gösterilir.

### FR-005 — Şifremi unuttum

- **Açıklama:** Kullanıcı e-postasına gelen 6 haneli kodla yeni şifre belirler.
- **İş kuralları:**
  - Kod 1 saat geçerlidir. Kullanıcı kodu ve yeni şifresini aynı ekranda yazar.
  - Yeni şifre FR-001'deki şifre kuralına uyar ve eskisinden farklıdır.
  - Kodun doğrulanmasıyla açılan şifre sıfırlama oturumu Yeni şifre ekranına özeldir. Bu oturum cihazda kalıcı saklanmaz. Şifre kaydedilmeden uygulama yeniden açılırsa giriş ekranı açılır. Uygulamanın normal giriş oturumu korunur.
  - E-postanın hesabı olup olmadığı kullanıcıya söylenmez. Kod sık istendiği için gönderilemezse de ekran, kod gönderilmiş gibi davranır.
  - E-postanın konusu: "KampüsMentör şifre kodun". Metni: "Yeni şifre belirlemek için kodun: 123456. Kod 1 saat geçerlidir. Bu isteği sen yapmadıysan bu e-postayı dikkate alma."
- **Yetki:** SEC-101
- **Ekran:** SCR-004, SCR-005
- **Kabul kriterleri:**
  - [ ] AC1: Doğru kod ve kurala uyan yeni şifreyle kaydedince şifre değişir; yanlış ya da süresi dolmuş kodla değişmez.
  - [ ] AC2: Yeni şifre kaydedildikten sonra eski şifreyle giriş yapılamaz.
  - [ ] AC3: Kod doğrulandıktan sonra yeni şifre kaydedilmeden uygulama kapatılıp açılırsa giriş ekranı açılır, korumalı ekran görünmez.
  - [ ] AC4: Şifre kodu 60 saniye geçmeden yeniden istendiğinde ekran, hesabı olan ve olmayan e-postada aynı davranır; hata görünmez.

### FR-006 — Başlangıç bonusu

- **Açıklama:** Hesap doğrulanıp ilk kez oturum açılınca `signup_bonus` (50) kredi yüklenir.
- **İş kuralları:**
  - Hesap başına bir kez verilir; `signup_bonus_given` ile izlenir.
  - Bonus yüklenemezse oturum yine açılır; sonraki açılışta yeniden denenir.
- **Veri:** DM-PROFILES, DM-WALLETS, DM-POINT-LEDGER, DM-ECONOMY-SETTINGS
- **Yetki:** SEC-007
- **Ekran:** SCR-028
- **Kabul kriterleri:**
  - [ ] AC1: İlk girişten sonra bakiye 50'dir ve defterde bir `signup_bonus` satırı vardır.
  - [ ] AC2: Bonus işlemi ikinci kez çağrıldığında bakiye ve defter değişmez.

### FR-007 — Profil düzenleme

- **Açıklama:** Kullanıcı kendi profilini düzenler.
- **İş kuralları:**
  - Değiştirilebilen bilgiler: ad soyad, bölüm, sınıf, hakkında yazısı ve profil fotoğrafı.
  - E-posta ve üniversite değiştirilemez. Yeni bölüm, kullanıcının üniversitesinin bölümlerinden biridir.
  - Profil fotoğrafı JPG ya da PNG'dir ve en çok 2 MB olabilir; sınır backend'de de zorlanır.
  - Hesap silme yoktur.
- **Veri:** DM-PROFILES, DM-DEPARTMENTS
- **Yetki:** SEC-016, SEC-018
- **Ekran:** SCR-018, SCR-019
- **Kabul kriterleri:**
  - [ ] AC1: Kullanıcı bölümünü ve sınıfını değiştirince profilinde yeni bilgiler görünür.
  - [ ] AC2: Kullanıcının üniversitesini, puan ortalamasını, serisini ya da hesap durumunu doğrudan güncelleme denemesi reddedilir.
  - [ ] AC3: Başkasının profilini güncelleme denemesi reddedilir.
  - [ ] AC4: 2,1 MB'lık ya da GIF türünde bir fotoğraf yüklenemez.

## MOD-ECONOMY — Kredi ekonomisi

### FR-020 — Negatif bakiye yok

İlan fiyatı 1–2.147.483.647 kredidir. Bakiye ve saklanan işlem tutarları PostgreSQL `int`, bakiye 0–2.147.483.647 aralığındadır. Kredi farkı, toplama, çarpım ve işaret değiştirme işlemlerinde girdiler önce `bigint` olur. Düzenleme, bonus, ödül, iade ve aktarımda yeni bakiye cüzdan kilidi altında hesaplanır. Sonuç negatifse `insufficient_balance`, `int` üst sınırını aşarsa `credit_limit_exceeded` verilir. Taşma halinde bakiye, hareket, emanet, rezervasyon, bulmaca ve diğer işlem kayıtları bir bütün olarak geri alınır. `int` sınırı denetlemeden dar türe dönüşüm yapılmaz. Kullanıcı metni "Kredi tutarı desteklenen sınırı aşıyor."

- **Açıklama:** Hiçbir kullanıcının bakiyesi sıfırın altına düşmez.
- **İş kuralları:**
  - `wallets.balance >= 0` bir veritabanı kısıtıdır.
- **Veri:** DM-WALLETS
- **Yetki:** SEC-007
- **Kabul kriterleri:**
  - [ ] AC1: Bakiyeyi eksiye düşürecek işlem reddedilir; bakiye, emanet ve defter değişmez.

### FR-021 — Değişmez defter

- **Açıklama:** Her kredi hareketi `point_ledger`'a bir satır olarak yazılır.
- **İş kuralları:**
  - Defter satırı silinmez ve değiştirilmez.
  - Her satır, hareketten sonraki bakiyeyi (`balance_after`) taşır.
  - Kullanıcı kendi hareketlerini en yeni üstte, 20'şer görür.
- **Veri:** DM-POINT-LEDGER
- **Yetki:** SEC-006, SEC-007
- **Ekran:** SCR-020
- **Kabul kriterleri:**
  - [ ] AC1: Bakiyeyi değiştiren her işlem defterde tam bir satır oluşturur.
  - [ ] AC2: Defter satırını güncelleme ya da silme denemesi her rol için reddedilir.

### FR-022 — Krediyi yalnız fonksiyonlar değiştirir

- **Açıklama:** Bakiye, defter ve emanet yalnız `SECURITY DEFINER` Postgres fonksiyonlarıyla değişir.
- **İş kuralları:**
  - İstemcinin bu verilere yazma izni yoktur.
  - Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.
- **Veri:** DM-WALLETS, DM-POINT-LEDGER, DM-ESCROWS
- **Yetki:** SEC-007
- **Kabul kriterleri:**
  - [ ] AC1: Oturum açmış bir kullanıcının kendi bakiyesini doğrudan güncelleme denemesi reddedilir.
  - [ ] AC2: `service_role` dahil uygulama bağlantı rolleri kredi tablolarına doğrudan yazamaz. Yetkili fonksiyon yoluyla işlem yapılır ve defter satırı eklenir.

### FR-023 — Ekonomi ayarları

- **Açıklama:** Admin, ekonomi değerlerini admin ekranından değiştirir.
- **İş kuralları:**
  - Değişiklik sonraki işlemlerden itibaren geçerlidir; geçmiş işlemleri etkilemez.
  - Her değer tam sayıdır ve tablodaki sınırın dışına çıkamaz; sınır backend'de zorlanır.
  - Ayarlar tablodaki yedi anahtardır; uygulamadan ayar eklenmez ve silinmez.
  - Değeri 0 olan ödül ya da bonus için defter satırı yazılmaz.
  - Açılmış rezervasyonlar, açıldıkları andaki kesinti oranıyla tamamlanır (FR-045).

| Anahtar | Başlangıç değeri | Sınır | Anlamı |
|---|---|---|---|
| `signup_bonus` | 50 | 0–1000 | Doğrulama sonrası tek seferlik bonus |
| `game_reward` | 2 | 0–20 | Kazanılan her günlük bulmaca |
| `daily_game_reward_limit` | 3 | 0–3 | Günde ödül alınabilecek en çok bulmaca |
| `streak_days` | 7 | 2–30 | Seri bonusu için gereken ardışık gün |
| `streak_bonus` | 50 | 0–500 | Seri tamamlandığında yazılan kredi; oyunların asıl ödülü |
| `platform_fee_percent` | 10 | 0–50 | Tamamlanan işlemden yakılan oran (aşağı yuvarlanır) |
| `auto_complete_hours` | 48 | 1–168 | Teslimden sonra alıcı yanıt vermezse otomatik tamamlanma süresi |

- **Veri:** DM-ECONOMY-SETTINGS
- **Yetki:** SEC-008, SEC-025
- **Ekran:** SCR-025
- **Kabul kriterleri:**
  - [ ] AC1: `game_reward` 2'den 3'e çıkarıldığında sonraki kazanılan bulmaca 3 kredi yazar; eski defter satırları değişmez.
  - [ ] AC2: Kesinti oranı 51 ya da −1 olarak kaydedilemez.
  - [ ] AC3: Admin olmayan kullanıcının ayar değiştirme denemesi reddedilir.

### FR-024 — Denetim eşitliği

- **Açıklama:** Sistemdeki toplam kredi her zaman hesaplanabilir ve tutarlıdır.
- **İş kuralları:**
  - Σ bakiyeler + Σ emanette tutulan = Σ üretilen − Σ yakılan.
  - Üretilen: `signup_bonus`, `game_reward`, `streak_bonus` ve artı yönlü `admin_adjust`. Yakılan: kesintiler (`escrows.fee_amount` toplamı) ve eksi yönlü `admin_adjust`.
  - Eşitlik testlerde ve admin istatistik ekranında doğrulanır.
- **Veri:** DM-WALLETS, DM-ESCROWS, DM-POINT-LEDGER
- **Yetki:** SEC-006
- **Ekran:** SCR-026
- **Kabul kriterleri:**
  - [ ] AC1: Bonus, oyun, tamamlanan, iade edilen ve itirazlı rezervasyonlardan oluşan bir senaryonun sonunda eşitlik sağlanır.

### FR-025 — Admin kredi düzeltmesi

- **Açıklama:** Admin, gerekçe yazarak bir kullanıcıya kredi ekler ya da ondan kredi çıkarır.
- **İş kuralları:**
  - Hareket deftere `admin_adjust` türüyle yazılır; gerekçe `note` alanında saklanır, zorunludur ve 1–200 karakterdir. Kullanıcı gerekçeyi kredi hareketlerinde görür.
  - Düzeltme bakiyeyi sıfırın altına düşüremez (FR-020).
  - Aynı işlem anahtarıyla yeniden gönderilen düzeltme ikinci kez uygulanmaz. Kullanıcı, tutar ya da gerekçe ilk gönderilenden farklıysa düzeltme reddedilir (ARCH-010).
  - Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz.
- **Veri:** DM-POINT-LEDGER, DM-WALLETS
- **Yetki:** SEC-014
- **Ekran:** SCR-020, SCR-027
- **Kabul kriterleri:**
  - [ ] AC1: Gerekçesiz düzeltme reddedilir.
  - [ ] AC2: Bakiyesi 10 olan kullanıcıdan 15 kredi çıkarma denemesi reddedilir.
  - [ ] AC3: Düzeltme yapılan kullanıcı, kredi hareketlerinde tutarı ve gerekçeyi görür.
  - [ ] AC4: Aynı işlem anahtarıyla iki kez gönderilen 25 kredilik düzeltme bakiyeyi yalnız 25 artırır.
  - [ ] AC5: 25 kredilik düzeltmenin işlem anahtarı başka bir tutar, gerekçe ya da kullanıcıyla yeniden gönderilince düzeltme reddedilir; bakiye ve defter değişmez.
  - [ ] AC6: Zaman aşımı sonrası pencere yeniden açılınca önceki anahtar sorgulanır. Düzeltme uygulanmışsa güncel bakiye gösterilir. Sonuç doğrulanmamışsa yalnız aynı içerik ve anahtar tekrar gönderilebilir.
  - [ ] AC7: Aynı anahtarlı iki eşzamanlı çağrı en çok bir defter satırı yazar. Farklı hedef, tutar veya gerekçe taşıyan ikinci çağrı `state_changed` alır.
  - [ ] AC8: Uygulama yeniden başlamış olsa da adminin önceki düzeltme isteği aynı anahtarla açılır. Başka adminin oturumunda bekleyen kayıt görünmez.

## MOD-LISTINGS — İlanlar

İlan iki türdür. Alıcı ve satıcı ilan türünden belirlenir:

| Tür | Örnek | İlan sahibi | Başvuran | Alıcı (krediyi ödeyen) | Satıcı (krediyi kazanan) |
|---|---|---|---|---|---|
| `offer` (teklif) | "Calculus 1-2 eğitimi veriyorum, 30 kredi" | Yardım eden | Yardım almak isteyen | Başvuran | İlan sahibi |
| `request` (talep) | "Fizik ödevime yardım arıyorum, 20 kredi" | Yardım isteyen | Yardım etmek isteyen | İlan sahibi | Başvuran |

Rezervasyonu her zaman başvuran açar; ilan sahibi kabul ya da reddeder.

### FR-030 — İlan oluşturma

- **Açıklama:** Öğrenci teklif ya da talep ilanı açar.
- **İş kuralları:**
  - Girilen bilgiler: tür, başlık, açıklama, kategori, kredi, kapasite, yapılış şekli ve konum metni.
  - Yapılış şekli: `online` (uzaktan), `in_person` (yüz yüze), `both` (ikisi de).
  - Konum metni `in_person` ve `both` için zorunludur.
  - İlana bir ana kategori ya da alt kategori seçilir (ör. "Dersler" ya da "Dersler › Matematik").
  - İlan kaydedildiği anda yayına girer (`active`); taslak olarak kaydetme yoktur.
  - Yayınlanan ilanın türü değiştirilemez; alıcı ve satıcı türden belirlenir. Diğer bilgiler düzenlenebilir.
  - Kaydedildiği hâlde yanıtı gelmeyen ilan yeniden gönderilince ikinci ilan oluşmaz; formdaki son içerik aynı ilana yazılır (ARCH-010).
- **Veri:** DM-LISTINGS, DM-CATEGORIES
- **Yetki:** SEC-001
- **Ekran:** SCR-008
- **Kabul kriterleri:**
  - [ ] AC1: Alan sınırlarına uyan ilan oluşur ve sahibinin ilanları arasında görünür.
  - [ ] AC2: Yüz yüze ilan konum metni olmadan kaydedilemez.
  - [ ] AC3: Yayınlanmış ilanın türünü değiştirme denemesi backend tarafından reddedilir.
  - [ ] AC4: Kaydedildiği hâlde yanıtı gelmeyen ilan, içeriği değiştirilip yeniden gönderilince tek ilan vardır ve son içeriği taşır.

### FR-031 — Kapasite

- **Açıklama:** Kapasite, bir teklif ilanında aynı anda yürüyebilecek rezervasyon sayısını sınırlar.
- **İş kuralları:**
  - Teklif ilanında kapasite 1–99 arasında bir tam sayıdır.
  - Teklif ilanında `accepted` ve `delivered` durumundaki rezervasyonların toplamı kapasiteyi aşamaz. İtirazlı (`disputed`) rezervasyon yer tutmaz.
  - Teklif ilanı düzenlenirken yeni kapasite `accepted` ve `delivered` durumlarının toplamından azsa değişiklik bütünüyle `capacity_full` ile reddedilir. Kapasite güncellemesi ile başvuru kabulü aynı ilan satırının kilidi altında bu sayıyı yeniden okur.
  - Talep ilanında kapasite 1'dir; bir başvuru kabul edilince ilan `closed` olur ve bekleyen diğer başvurular otomatik olarak `rejected` olur.
  - Talep ilanında kabul edilmiş rezervasyon iptal edilirse ilan sahibi ilanı yeniden açabilir (`closed` → `active`). İlan kendiliğinden açılmaz. `accepted` ya da `delivered` rezervasyonu olan talep ilanı yeniden açılamaz.
- **Veri:** DM-LISTINGS, DM-BOOKINGS
- **Yetki:** SEC-003
- **Ekran:** SCR-007, SCR-008
- **Kabul kriterleri:**
  - [ ] AC1: Kapasitesi 2 olan teklif ilanında iki rezervasyon `accepted` iken üçüncüyü kabul etme denemesi reddedilir.
  - [ ] AC2: Bu iki rezervasyondan biri `completed` olunca üçüncü kabul edilebilir.
  - [ ] AC3: Üç başvurusu olan talep ilanında biri kabul edilince ilan `closed`, diğer iki başvuru `rejected` olur.
  - [ ] AC4: Kabul edilmiş rezervasyon iptal edilince ilan `closed` kalır; sahibi yeniden açınca `active` olur ve yeni başvuru alır.
  - [ ] AC5: Kapasitesi 1 olan teklif ilanında tek rezervasyon `disputed` olunca yeni bir başvuru kabul edilebilir.
  - [ ] AC6: `accepted` ya da `delivered` rezervasyonu olan talep ilanını yeniden açma denemesi reddedilir.
  - [ ] AC7: Biri `accepted`, biri `delivered` iki süren işi olan teklif ilanında kapasite 1 olarak kaydedilemez. 2 olarak kaydedilebilir. Eşzamanlı kabul ve kapasite düzenlemesinde süren iş sayısı kaydedilen kapasiteyi aşmaz.
  - [ ] AC8: Teklif ilanı 0 ya da 100 kapasiteyle kaydedilemez; 1 ve 99 kabul edilir.

### FR-032 — İlan fiyatı

- **Açıklama:** İlan fiyatı 1–2.147.483.647 arasında bir tam sayıdır.
- **Veri:** DM-LISTINGS
- **Yetki:** SEC-001
- **Ekran:** SCR-008
- **Kabul kriterleri:**
  - [ ] AC1: 0, negatif ya da ondalıklı fiyatla ilan kaydedilemez.

### FR-033 — Kimler başvuramaz

- **Açıklama:** Kullanıcı kendi ilanına ve aralarında engelleme olan kişinin ilanına başvuramaz.
- **İş kuralları:**
  - Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde, favorilerde ve Defter ekranında göremez.
  - Tarafı olunan rezervasyonun ilanı, engelleme ya da askı olsa da rezervasyondan açılır. Moderatör ve admin, inceledikleri ilanı engelden bağımsız görür.
  - Aralarında engelleme olan kişinin ilanına yapılan başvuru, durumu değişmiş ilandaki gibi reddedilir: "Bu arada durum değişti. Ekran yenilendi." (UX-007).
- **Veri:** DM-LISTINGS, DM-BLOCKS
- **Yetki:** SEC-003, SEC-027
- **Ekran:** SCR-006, SCR-007
- **Kabul kriterleri:**
  - [ ] AC1: Kullanıcının kendi ilanına başvurusu backend tarafından reddedilir.
  - [ ] AC2: A, B'yi engellediğinde A'nın ilanları B'ye, B'nin ilanları A'ya listelenmez.
  - [ ] AC3: Süren rezervasyonları varken A, B'yi engellerse B o rezervasyonun ilanını açabilir; aynı ilanı İlanlar listesinde göremez.

### FR-034 — İlan durumları

- **Açıklama:** İlan sahibi ilanını duraklatır, kapatır ve yeniden açar; moderatör kaldırır.
- **Durumlar:**

| Durum | Anlamı | Geçebileceği durum | Kim geçirir |
|---|---|---|---|
| `active` | Listelenir, başvuru alır | `paused`, `closed` | ilan sahibi |
| | | `closed` | sistem: talep ilanında bir başvuru kabul edilince (FR-031) |
| `paused` | Listelenmez, yeni başvuru almaz | `active`, `closed` | ilan sahibi |
| | | `closed` | sistem: talep ilanında bir başvuru kabul edilince (FR-031) |
| `closed` | Listelenmez, başvuru almaz | `active` | ilan sahibi (FR-031'deki sınırla) |
| `removed` | Moderatör kaldırdı | — | geri alınamaz |

- **İş kuralları:**
  - Her durumdaki ilan moderatör tarafından `removed` yapılabilir (FR-074).
  - Duraklatılan ilanda bekleyen başvurular olduğu gibi kalır; ilan sahibi bunları kabul ya da reddedebilir.
  - Kapatılan ya da kaldırılan ilanda bekleyen (`requested`) başvurular `rejected` olur ve emanetteki kredi iade edilir (FR-041).
  - `accepted`, `delivered` ve `disputed` rezervasyonlar ilanın durumundan etkilenmez; sonuna kadar yürür.
- **Veri:** DM-LISTINGS, DM-BOOKINGS, DM-ESCROWS
- **Yetki:** SEC-001, SEC-002
- **Ekran:** SCR-007, SCR-009
- **Kabul kriterleri:**
  - [ ] AC1: Duraklatılan ilan aramada görünmez ve başvuru almaz; bekleyen başvurusu `requested` kalır.
  - [ ] AC2: İki bekleyen ve bir `accepted` rezervasyonu olan teklif ilanı kapatılınca bekleyen ikisi `rejected` olur ve kredileri iade edilir; `accepted` olan değişmez.
  - [ ] AC3: İlan sahibinin `removed` ilanı yeniden açma denemesi reddedilir.
  - [ ] AC4: Duraklatılmış talep ilanında bekleyen başvuru kabul edilince ilan `closed` olur.

### FR-035 — Defter ekranı (ana ekran)

- **Açıklama:** Giriş yapan kullanıcı bakiyesini, bölümündeki yardım isteklerini ve günün bulmacasını tek ekranda görür.
- **İş kuralları:**
  - "Yardım iste" talep ilanı açma ekranını, "İstekleri gör" talep ilanları seçili hâlde ilan listesini açar; oradaki arama ve filtreler temizlenir.
  - "Bölümünden istekler" listesinde, kullanıcıyla aynı bölümdeki başka öğrencilerin `active` talep ilanlarının en yeni 5 tanesi, en yeni üstte görünür. FR-033 ve FR-075'teki görünürlük kuralları geçerlidir.
  - Bu hafta yardım edilen kişi sayısı: pazartesi 00.00'dan (Türkiye saati) beri `completed` olan ve kullanıcının satıcı olduğu rezervasyonlardaki farklı alıcı sayısıdır.
  - Günün bulmacası satırı Oyunlar ekranını açar.
- **Veri:** DM-LISTINGS, DM-PROFILES, DM-WALLETS, DM-BOOKINGS, DM-GAME-PLAYS
- **Yetki:** SEC-006, SEC-027
- **Ekran:** SCR-028
- **Kabul kriterleri:**
  - [ ] AC1: Ekrandaki bakiye, kullanıcının cüzdanındaki bakiyeyle aynıdır.
  - [ ] AC2: Başka bölümdeki öğrencinin talep ilanı, kullanıcının kendi ilanı ve teklif ilanları bu listede görünmez.
  - [ ] AC3: Bu hafta aynı kişiye iki, başka birine bir iş tamamlayan kullanıcıda sayı 2'dir.

### FR-071 — Favoriler

- **Açıklama:** Öğrenci ilanları favorilerine ekler, çıkarır ve favori listesini görür.
- **İş kuralları:**
  - Yayında olmayan ilan favori listesinde görünmez; yeniden yayınlanınca geri gelir.
  - Liste ilanın yayın tarihine göre sıralanır; favoriye eklenme zamanı sırayı etkilemez.
- **Veri:** DM-FAVORITES
- **Yetki:** SEC-022
- **Ekran:** SCR-007, SCR-010
- **Kabul kriterleri:**
  - [ ] AC1: Favoriye eklenen ilan favori listesinde görünür, çıkarılınca görünmez.
  - [ ] AC2: Aynı ilan ikinci kez eklendiğinde listede bir kez görünür.
  - [ ] AC3: Favorideki ilan duraklatılınca listeden düşer, yeniden yayınlanınca geri gelir.

### FR-075 — Arama ve filtre

- **Açıklama:** İlanlar metin, kategori, tür, yapılış şekli, üniversite ve fiyat aralığına göre aranır.
- **İş kuralları:**
  - Yalnız `active` ilanlar listelenir; sahibi askıda olan ilan listelenmez.
  - Sonuçlar en yeni ilan üstte olacak biçimde sıralanır ve 20'şer yüklenir.
  - "Uzaktan" ya da "Yüz yüze" filtresi, yapılış şekli `both` olan ilanları da getirir.
  - Başlangıçta üniversite filtresi seçili değildir; bütün üniversitelerin ilanları listelenir.
  - Ana kategori filtresi, alt kategorilerindeki ilanları da getirir.
  - Metin araması ilanın başlığına ve açıklamasına bakar; büyük ve küçük harf ayırmaz (İ/i ve I/ı dahil).
- **Veri:** DM-LISTINGS, DM-CATEGORIES, DM-UNIVERSITIES
- **Yetki:** SEC-017, SEC-027
- **Ekran:** SCR-006
- **Kabul kriterleri:**
  - [ ] AC1: Birden fazla filtre seçildiğinde yalnız hepsine uyan ilanlar listelenir.
  - [ ] AC2: 45 ilan olduğunda ilk yüklemede en yeni 20 ilan gelir; sonraki yüklemeler 20 ve 5 ilan getirir.
  - [ ] AC3: "Uzaktan" filtresinde `online` ve `both` ilanlar gelir, `in_person` ilanlar gelmez.
  - [ ] AC4: "Dersler" filtresinde hem "Dersler" hem "Dersler › Matematik" kategorisindeki ilanlar gelir.
  - [ ] AC5: Başlığı "İngilizce konuşma pratiği" olan ilan, "ingilizce" ve "PRATİĞİ" aramalarında gelir.
  - [ ] AC6: Üniversite seçilince yalnız sahibi o üniversitede olan ilanlar gelir.

## MOD-BOOKINGS — Rezervasyonlar

```mermaid
stateDiagram-v2
    [*] --> requested
    requested --> accepted: ilan sahibi kabul eder
    requested --> rejected: ilan sahibi reddeder ya da ilan kapanır
    requested --> cancelled: başvuran vazgeçer
    accepted --> delivered: satıcı tamamlandı der
    accepted --> cancelled: satıcı iptal eder
    accepted --> disputed: alıcı itiraz eder
    delivered --> completed: alıcı onaylar ya da 48 saat geçer
    delivered --> disputed: alıcı itiraz eder
    disputed --> completed: moderatör krediyi aktarır
    disputed --> refunded: moderatör krediyi iade eder
```

Taraflardan biri askıya alınırsa `requested` ve `accepted` rezervasyonlar sistem tarafından `cancelled` yapılır (FR-074).

### FR-040 — Emanete alma anı

- **Açıklama:** Kredi, alıcı taahhüt ettiği anda bakiyesinden düşer ve emanete alınır.
- **İş kuralları:**
  - Teklif ilanında alıcı başvurandır; kredi **başvuru anında** emanete alınır. Bakiye yetmiyorsa başvuru yapılamaz.
  - Talep ilanında alıcı ilan sahibidir; kredi **başvuruyu kabul ettiği anda** emanete alınır. Böylece beş kişi başvurduğunda kredi beş kez tutulmaz.
- **Veri:** DM-BOOKINGS, DM-ESCROWS, DM-WALLETS, DM-POINT-LEDGER
- **Yetki:** SEC-003, SEC-007, SEC-030
- **Ekran:** SCR-007, SCR-011, SCR-012
- **Kabul kriterleri:**
  - [ ] AC1: Bakiyesi 50 olan öğrenci 30 kredilik teklif ilanına başvurunca bakiyesi 20, emaneti 30 olur; defterde −30 tutarlı bir `escrow_hold` satırı oluşur.
  - [ ] AC2: Bakiyesi 20 olan öğrencinin 30 kredilik teklif ilanına başvurusu reddedilir.
  - [ ] AC3: Talep ilanına yapılan başvurular ilan sahibinin bakiyesini değiştirmez; kabul anında yalnız bir kez düşer.

### FR-041 — İade

- **Açıklama:** `rejected`, `cancelled` ve `refunded` durumlarında emanetteki kredinin tamamı alıcıya döner.
- **İş kuralları:**
  - İadeden kesinti yapılmaz.
  - Kabul edilmeden önce başvuran vazgeçebilir. Kabul edildikten sonra yalnız satıcı iptal edebilir; böylece alıcı yardımı alıp iptal ederek kredisini geri alamaz.
  - Satıcı işi yapmazsa alıcı itiraz eder (FR-044).
  - Emanete hiç kredi alınmamışsa (kabul edilmemiş talep başvurusu) iade hareketi oluşmaz.
- **Veri:** DM-ESCROWS, DM-POINT-LEDGER, DM-WALLETS
- **Yetki:** SEC-007
- **Ekran:** SCR-012
- **Kabul kriterleri:**
  - [ ] AC1: 30 kredilik başvuru reddedilince alıcının bakiyesi 30 artar ve defterde `escrow_refund` satırı oluşur.
  - [ ] AC2: Alıcının `accepted` rezervasyonu iptal etme denemesi reddedilir.
  - [ ] AC3: Satıcı `accepted` rezervasyonu iptal edince emanetin tamamı alıcıya döner.

### FR-042 — Aktarım alıcı onayıyla

- **Açıklama:** Satıcı "tamamlandı" der; kredi, alıcı "yardımı aldım" diye onayladığında satıcıya geçer.
- **İş kuralları:**
  - Kesinti `floor(price_snapshot × fee_percent_snapshot / 100)` yakılır, kalanı satıcıya yazılır. Yakılan tutar emanet kaydında `fee_amount` olarak saklanır.
  - Örnek: 30 kredi, %10 → 3 kredi yakılır, satıcıya 27 kredi yazılır. 5 kredi, %10 → kesinti 0, satıcıya 5 kredi yazılır.
  - Onay penceresinde yardım edene geçen net tutar ve kesilen tutar ayrı ayrı gösterilir.
- **Veri:** DM-BOOKINGS, DM-ESCROWS, DM-POINT-LEDGER, DM-WALLETS, DM-ECONOMY-SETTINGS
- **Yetki:** SEC-003, SEC-007
- **Ekran:** SCR-012
- **Kabul kriterleri:**
  - [ ] AC1: Alıcı onaylayınca satıcının bakiyesi 27 artar ve defterde +27 tutarlı bir `escrow_release` satırı oluşur; emanetin `fee_amount` değeri 3 olur.
  - [ ] AC2: Satıcının onay fonksiyonunu çağırma denemesi reddedilir.

### FR-043 — Otomatik tamamlama

- **Açıklama:** `delivered` durumunda `auto_complete_hours` (48) saat içinde alıcı onaylamaz ya da itiraz etmezse rezervasyon `completed` olur.
- **İş kuralları:**
  - Zamanlanmış görev saatte bir çalışır; aktarım ve kesinti FR-042 ile aynıdır.
  - Her iş kendi başına tamamlanır. Tamamlanırken hata alan iş `delivered` kalır, kredisi emanette durur ve sonraki çalışmada yeniden denenir; öteki işler tamamlanır.
- **Veri:** DM-BOOKINGS, DM-ESCROWS, DM-ECONOMY-SETTINGS
- **Kabul kriterleri:**
  - [ ] AC1: Teslimden 49 saat sonra çalışan görev rezervasyonu tamamlar ve krediyi aktarır.
  - [ ] AC2: Teslimden 47 saat sonra çalışan görev rezervasyonu değiştirmez.
  - [ ] AC3: `disputed` durumundaki rezervasyon otomatik tamamlanmaz.
  - [ ] AC4: Süresi dolan iki işten birinin aktarımı hata alınca o iş `delivered`, emaneti `held` kalır; öteki iş aynı çalışmada tamamlanır. Hatanın nedeni kalkınca ilk iş sonraki çalışmada tamamlanır.

### FR-044 — İtiraz

- **Açıklama:** Alıcı `accepted` ya da `delivered` durumundaki rezervasyona itiraz eder; moderatör karar verir.
- **İş kuralları:**
  - Alıcı itiraz ederken nedenini yazar; neden zorunludur, en çok 500 karakterdir ve `dispute_reason` olarak saklanır.
  - Moderatör iki taraf arasındaki sohbetin tamamını görür, `completed` ya da `refunded` kararı verir ve gerekçe yazar; gerekçe zorunludur ve 1–500 karakterdir.
  - Hiç kimse taraf olduğu rezervasyonun itirazını çözemez; bu kural admin için de geçerlidir.
  - `completed` kararında kredi FR-042'deki kesintiyle satıcıya geçer; `refunded` kararında tamamı alıcıya döner.
  - İtiraz kararı onayında iade için alıcıya dönecek tam tutar, aktarım için satıcıya geçecek net tutar ve kesinti gösterilir.
  - İtiraz nedenini ve karardan sonra moderatörün gerekçesini rezervasyonun iki tarafı da görür.
  - Moderatörün sohbeti okuyabildiği, itirazı açana itiraz penceresinde, iki tarafa da sohbetteki sistem mesajında bildirilir (FR-051).
- **Veri:** DM-BOOKINGS, DM-ESCROWS, DM-MESSAGES
- **Yetki:** SEC-003, SEC-004, SEC-005, SEC-030
- **Ekran:** SCR-012, SCR-023, SCR-024
- **Kabul kriterleri:**
  - [ ] AC1: Gerekçesiz karar kaydedilemez.
  - [ ] AC2: Öğrencinin itirazı çözme denemesi reddedilir.
  - [ ] AC3: Satıcının itiraz açma denemesi reddedilir.
  - [ ] AC4: Moderatörün ya da adminin, alıcısı ya da satıcısı olduğu rezervasyonun itirazını çözme denemesi reddedilir.
  - [ ] AC5: Nedeni boş ya da 501 karakter olan itiraz açılamaz.
  - [ ] AC6: Satıcı kabul ettiği işi yapmadığında alıcı `accepted` durumunda itiraz eder; `refunded` kararıyla kredinin tamamını geri alır.
  - [ ] AC7: Karardan sonra iki taraf da itiraz nedenini ve gerekçeyi okur; başka bir öğrencinin okuma denemesi sonuç döndürmez.

### FR-045 — Fiyat ve kesinti oranı dondurma

- **Açıklama:** Rezervasyon açıldığında ilan fiyatı `price_snapshot`, o andaki kesinti oranı `fee_percent_snapshot` olarak saklanır.
- **İş kuralları:**
  - İlan fiyatının ya da kesinti oranının sonradan değişmesi bu rezervasyonu etkilemez.
  - Başvuruyla birlikte başvuranın ekranında gördüğü fiyat da gönderilir. İlanın o andaki fiyatı farklıysa başvuru açılmaz; başvuran yeni fiyatı görüp yeniden başvurur.
- **Veri:** DM-BOOKINGS, DM-LISTINGS, DM-ECONOMY-SETTINGS
- **Ekran:** SCR-007
- **Kabul kriterleri:**
  - [ ] AC1: 30 kredilik ilana başvurulduktan sonra fiyat 50'ye çıkarsa emanet, iade ve aktarım 30 üzerinden yapılır.
  - [ ] AC2: 30 kredilik rezervasyon %10 oranla açıldıktan sonra oran %20 olursa kesinti yine 3 kredidir.
  - [ ] AC3: Başvuran ekranda 30 kredi görürken ilan sahibi fiyatı 50 yaparsa başvuru açılmaz ve bakiye değişmez.

### FR-046 — Değerlendirme

- **Açıklama:** `completed` rezervasyonda iki taraf birbirini bir kez değerlendirir.
- **İş kuralları:**
  - 1–5 yıldız zorunlu, en çok 500 karakterlik yorum isteğe bağlıdır.
  - Profilde ortalama puan, değerlendirme sayısı ve değerlendirmeler görünür; değerlendirmeler en yeni üstte, 20'şer yüklenir.
  - Moderatörün kaldırdığı değerlendirme gizlenir; ortalamaya ve sayıya girmez. Aynı rezervasyon için yeniden değerlendirme yapılamaz.
  - Gönderilen değerlendirme değiştirilemez ve gönderen tarafından silinemez.
- **Veri:** DM-REVIEWS, DM-PROFILES
- **Yetki:** SEC-019, SEC-020
- **Ekran:** SCR-012, SCR-018
- **Kabul kriterleri:**
  - [ ] AC1: Aynı kişi aynı rezervasyonu ikinci kez değerlendiremez.
  - [ ] AC2: `completed` olmayan rezervasyon değerlendirilemez.
  - [ ] AC3: 5 ve 4 yıldız alan kullanıcının ortalaması 4,5, değerlendirme sayısı 2 olur.
  - [ ] AC4: Bu iki değerlendirmeden 4 yıldızlı olan kaldırılınca ortalama 5, değerlendirme sayısı 1 olur.
  - [ ] AC5: Gönderilmiş değerlendirmenin yıldızını değiştirme denemesi reddedilir.

## MOD-CHAT — Sohbet

### FR-050 — Kişi çifti başına tek sohbet

- **Açıklama:** İki kullanıcı arasında en fazla bir sohbet vardır.
- **İş kuralları:**
  - Sohbet ilk rezervasyonla, rezervasyon `requested` olduğu anda açılır. Sonraki rezervasyonlar aynı sohbeti kullanır.
- **Veri:** DM-CONVERSATIONS
- **Yetki:** SEC-005, SEC-015
- **Ekran:** SCR-013
- **Kabul kriterleri:**
  - [ ] AC1: Aynı iki kişi arasında, ilan sahipliği yer değiştirse de, ikinci rezervasyon yeni sohbet oluşturmaz.

### FR-051 — Sistem mesajları

- **Açıklama:** Rezervasyon olayları sohbete sistem mesajı olarak düşer ve ilgili rezervasyona bağlanır.
- **İş kuralları:**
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

- **Veri:** DM-MESSAGES, DM-BOOKINGS
- **Ekran:** SCR-014
- **Kabul kriterleri:**
  - [ ] AC1: Her rezervasyon durumu değişikliği sohbette, o rezervasyona bağlı bir sistem mesajı oluşturur.
  - [ ] AC2: İstemcinin `system` türünde mesaj yazma denemesi reddedilir.

### FR-052 — Kim yazabilir

- **Açıklama:** Sohbeti yalnız iki katılımcısı okur ve yazar.
- **İş kuralları:**
  - Taraflardan biri diğerini engellerse sohbet salt okunur olur.
- **Veri:** DM-CONVERSATIONS, DM-MESSAGES, DM-BLOCKS
- **Yetki:** SEC-005, SEC-015
- **Ekran:** SCR-014
- **Kabul kriterleri:**
  - [ ] AC1: Katılımcı olmayan öğrencinin sohbeti okuma denemesi sonuç döndürmez, yazma denemesi reddedilir.
  - [ ] AC2: Engellemeden sonra iki taraf da yazamaz, eski mesajları okuyabilir.

### FR-053 — Canlı mesajlar

- **Açıklama:** Yeni mesajlar sohbet ekranı açıkken yenileme yapmadan görünür.
- **İş kuralları:**
  - Supabase Realtime (Postgres Changes) kullanılır ve RLS'ye tabidir.
  - Sohbet açılınca en yeni 30 mesaj gelir; eski mesajlar 30'ar yüklenir.
  - Sohbetlerde sıralama `(last_message_at, conversation_id)`, mesajlarda `(created_at, id)` ikilisiyle yapılır. Bir sayfa devam ederken ikilinin iki değeri de gönderilir. Mesajlar ekranda eski tarihten yeniye ilerler.
  - İlk yüklemede ve yeniden bağlanmada önce canlı abonelik kurulur, olaylar birleştirme için bekletilir. İlk açılışta en yeni 30 mesaj alınır. Yeniden bağlantıda son gösterilen mesajdan sonraki bütün mesajlar, 30'ar ve eskiden yeniye, arada boşluk kalmadan alınır. Sorgu ile canlı olaylar mesaj kimliğiyle birleştirilir. Senkronizasyon tamamlanmadan okuma sınırı ileri alınmaz. Yeniden bağlantı sorgusu, abonelik hazır olduğunda sunucuda bulunan en yeni mesaj ile sınırlanır. Daha sonra gelen olaylar canlı akıştan eklenir.
  - Canlı bağlantı en çok 5 saniye beklenir. Kurulamazsa mesajlar yine gösterilir ve uyarı çıkmaz; bağlantı gelince sohbet, yeniden bağlantıdaki gibi eşitlenir.
- **Veri:** DM-MESSAGES
- **Yetki:** SEC-005
- **Ekran:** SCR-014
- **Kabul kriterleri:**
  - [ ] AC1: İki cihazda açık sohbette bir tarafın yazdığı mesaj diğerinde yenileme yapılmadan görünür.
  - [ ] AC2: 70 mesajlık sohbette ilk yüklemede en yeni 30 mesaj gelir; sonraki yüklemeler 30 ve 10 mesaj getirir.
  - [ ] AC3: Açık sohbet bağlantı kesikken 65 yeni mesaj alırsa yeniden bağlantıda 30, 30, 5 mesaj alınır. Eşit zaman damgalarında da kayıt kaybolmaz ve yinelenmez.

### FR-054 — Okunmamış sayısı

- **Açıklama:** Sohbet listesinde her sohbetin, alt menüdeki Sohbet sekmesinde bütün sohbetlerin okunmamış mesaj sayısı gösterilir.
- **İş kuralları:**
  - Okuma sınırı katılımcının ekrana alınmış son mesajının `(created_at, id)` ikilisidir. Sınır yalnız ileri taşınır. Daha yeni alınmamış mesajlar okunmamış kalır. Sohbetin `new_message` bildirimi ancak karşı taraftan sınırın ötesinde okunmamış mesaj kalmayınca okundu olur. Kullanıcı bütün bildirimlerini birden okundu işaretlerse bu bildirim de okundu olur; okuma sınırı ve okunmamış mesaj sayısı değişmez. (FR-070)
  - Mesaj, sohbet ekranı öndeyken ve uygulama açıkken okundu sayılır. Kullanıcı yukarıda eski mesajları okurken gelen mesaj da okundu sayılır.
  - Yalnız karşı tarafın yazdığı mesajlar sayılır; sistem mesajları, silinen ve kaldırılan mesajlar sayılmaz.
- **Veri:** DM-CONVERSATIONS, DM-MESSAGES
- **Ekran:** SCR-013
- **Kabul kriterleri:**
  - [ ] AC1: Okunmamış 3 mesajı olan sohbet listede 3 gösterir; sohbet açıldıktan sonra sayı kalkar.
  - [ ] AC2: Yalnız yeni sistem mesajı olan sohbet okunmamış sayısı göstermez.
  - [ ] AC3: Bir sohbette 3, diğerinde 2 okunmamış mesajı olan kullanıcının Sohbet sekmesinde 5 görünür.
  - [ ] AC4: Ekrana alınan ilk iki mesaj okunduğunda arada gelen üçüncü, henüz ekrana alınmadıysa, okunmamış kalır. Üçüncü alınınca sayı ve mesaj bildirimi güncellenir.

### FR-055 — Mesaj içeriği ve silme

- **Açıklama:** Mesajlar yalnız metindir; gönderen kendi mesajını silebilir.
- **İş kuralları:**
  - Uzunluk 1–2000 karakterdir.
  - Silinen mesajın yerinde iki tarafta da "Bu mesaj silindi" görünür.
  - Moderatörün kaldırdığı mesajın yerinde, gönderen onu önceden silmiş olsa da, iki tarafta da "Bu mesaj kaldırıldı" görünür.
  - Silinen ya da kaldırılan mesajın metni, istemcinin okuyamadığı ayrı bir tabloya taşınır; mesaj satırında kalmaz ve taraflara gönderilmez. Moderatör ve admin metni itirazda ve o mesaj hakkındaki şikâyette görebilir (SEC-005).
- **Veri:** DM-MESSAGES, DM-REMOVED-MESSAGE-TEXTS
- **Yetki:** SEC-015
- **Ekran:** SCR-014
- **Kabul kriterleri:**
  - [ ] AC1: Boş ya da 2001 karakterlik mesaj gönderilemez.
  - [ ] AC2: Karşı tarafın mesajını silme denemesi reddedilir.
  - [ ] AC3: Silinen mesajın metni karşı tarafın aldığı veride bulunmaz; itirazı inceleyen moderatör metni görür.

## MOD-GAMES — Günlük oyunlar

| Oyun | Kod | Kaynak adres (`https://playcoronet.com` altında) | Veri |
|---|---|---|---|
| Sudoku | `sudoku` | `/games/sudoku/dailies/{tarih}.json` | 9×9 tahta; `givens` (0 = boş), `solution`, `difficulty` |
| Mini Sudoku | `sudoku_mini` | `/games/sudoku/mini/dailies/{tarih}.json` | 6×6 tahta; alanlar Sudoku ile aynı |
| Queensguard | `queensguard` | `/games/queensguard/dailies/{tarih}.json` | `size`, `regions`, `solution` (`solution[satır]` = taç sütunu), `difficulty` |

`{tarih}` yıl-ay-gün biçimindedir (ör. `2026-12-19`). Kaynak anahtar istemez.

### FR-060 — Bulmaca sunucuda çekilir ve gece yarısı yenilenir

- **Açıklama:** Sunucu etkin oyunların bulmacalarını alır ve Türkiye saatiyle 00:00'da yeniler.
- **İş kuralları:**
  - Coronet her tarih için ayrı bir bulmaca yayımlar ve oyuncuya kendi takvim gününün bulmacasını gösterir. Uygulama da aynı düzeni izler: gün, Türkiye saatine göre takvim günüdür.
  - Zamanlanmış bir Edge Function her gün 23:00'te ertesi günün etkin oyun dosyalarını çekip `daily_puzzles`'a yazar. (Dosyalar bir önceki gün 13:00'ten beri yayındadır.) 00:05'ten başlayarak her saatin 5. dakikasında, bugünün yalnız eksik bulmacaları yeniden istenir; eksik yoksa istek gönderilmez.
  - Ertesi günün bulmacası 00:00'dan önce istemciye görünmez.
  - Yalnız bugünün bulmacası oynanır. 00:00'dan sonra önceki günün bulmacası için gönderilen çözüm kabul edilmez; kullanıcı yeni bulmacaya yönlendirilir.
  - İstemci Coronet API'sini hiçbir zaman doğrudan çağırmaz.
  - Dosya yoksa (404) o oyun, dosya alınana kadar oynanamaz.
  - Beklenen biçimde olmayan dosya alınamamış sayılır. Sudoku ve Mini Sudoku'da çözümünde boş hücre bulunan ya da çözümü `givens` ile uyuşmayan dosya da böyledir.
  - Yalnız etkin (`games.is_active = true`) oyunların dosyaları çekilir ve bu oyunlar Oyunlar ile Defter hesaplarında kullanılır. İlk verilerde Sudoku ve Mini Sudoku etkin, Queensguard pasiftir. Queensguard ekranı teslim edilince onun migration dosyası oyunu etkinleştirir.
- **Veri:** DM-GAMES, DM-DAILY-PUZZLES, DM-PUZZLE-SOLUTIONS
- **Ekran:** SCR-015
- **Kabul kriterleri:**
  - [ ] AC1: Görev aynı gün iki kez çalışırsa oyun başına tek bulmaca kaydı bulunur.
  - [ ] AC2: Bir dosya 404 dönerse diğer iki oyunun bulmacası yine kaydedilir.
  - [ ] AC3: 23:30'da istemci ertesi günün bulmacasını okuyamaz; 00:00'da okuyabilir.
  - [ ] AC4: 20 Aralık bulmacası için 21 Aralık 00:01'de gönderilen doğru çözüm reddedilir; ödül yazılmaz ve seri ilerlemez.
  - [ ] AC5: Etkin olmayan oyun için dosya isteği gönderilmez. Oyun listede, doğrudan oynama işleminde ve Defter tamamlanma hesabında yer almaz.
  - [ ] AC6: 00:05'te alınamayan dosya için sonraki saatin 5. dakikasında yeniden istek gönderilir. Etkin oyunların hepsinin bulmacası varken istek gönderilmez.

### FR-061 — Çözüm gizli

- **Açıklama:** Bulmacanın çözümü istemciye gönderilmez.
- **İş kuralları:**
  - Çözüm, istemcinin okuyamadığı ayrı bir şemada tutulur.
  - İstemciye yalnız `givens` ya da `size` + `regions` ile zorluk bilgisi gider.
  - Kaynak dosyalar herkese açıktır. Çözümün uygulama dışından görülebilmesi kabul edilen bir risktir; buna karşı ek önlem alınmaz.
- **Veri:** DM-PUZZLE-SOLUTIONS, DM-DAILY-PUZZLES
- **Yetki:** SEC-013
- **Kabul kriterleri:**
  - [ ] AC1: İstemcinin aldığı bulmaca verisinde `solution` alanı yoktur.
  - [ ] AC2: Admin dahil hiçbir rol çözüm tablosunu istemciden okuyamaz.

### FR-062 — Oynama ve doğrulama

- **Açıklama:** Kullanıcı bulmacayı doğru çözene kadar oynar; kaybetme yoktur. Doğru çözüm sunucuda doğrulanır.
- **İş kuralları:**
  - Süre, deneme sayısı ve hata sayısı sonucu etkilemez ve saklanmaz.
  - Yanlış çözüm hiçbir kayıt oluşturmaz; kullanıcı kaldığı yerden devam eder.
  - Yarım kalan bulmaca telefonda saklanır; kullanıcı gün bitene kadar kaldığı yerden devam eder. Gün değişince silinir. Başka telefona taşınmaz.
  - Tahta kurallara uygun biçimde dolunca çözüm kendiliğinden gönderilir; ayrı bir gönderme düğmesi yoktur.
  - Açılmış bulmaca bağlantısız da çözülebilir. Çözüm herhangi bir hatayla gönderilemezse tahta korunur ve kullanıcı yeniden gönderir. Gönderilememiş dolu tahta, yeniden açılınca kendiliğinden gönderilmez.
  - Sunucunun yanlış bulduğu dolu Sudoku tahtası, kullanıcı bir hücreyi değiştirmeden yeniden gönderilmez; ekrandan çıkıp dönünce de böyledir.
  - Kazanılan bulmaca yeniden açılmaz.
  - Doğru çözüm gönderilince kullanıcı o bulmacayı kazanmış olur ve `game_plays`'e tek bir satır yazılır.
  - İlk başarılı gönderimde kullanıcıya dönen sonuç `game_plays.result_snapshot` alanına aynı transaction içinde yazılır. Aynı Türkiye gününde aynı kullanıcı ve bulmaca için yeniden gönderim bu JSON nesnesini döner. Ayarlar veya seri daha sonra değişse de ilk yanıtın değerleri korunur. Önceki günün gönderimi, kazanılmış olsa da `puzzle_expired` ile reddedilir.
  - Sudoku ve Mini Sudoku: gönderilen dizi `solution` ile aynıdır ve bütün `givens` korunmuştur.
  - Queensguard: her satırda, her sütunda ve her bölgede tam bir taç vardır; hiçbir iki taç çapraz dahil komşu değildir.
- **Veri:** DM-GAME-PLAYS, DM-PUZZLE-SOLUTIONS
- **Yetki:** SEC-013, SEC-024
- **Ekran:** SCR-016, SCR-017
- **Kabul kriterleri:**
  - [ ] AC1: Tek hücresi yanlış Sudoku çözümü kabul edilmez ve `game_plays`'te satır oluşmaz.
  - [ ] AC2: Çapraz komşu iki taç içeren Queensguard çözümü kabul edilmez.
  - [ ] AC3: Önce yanlış, ardından doğru çözüm gönderen kullanıcı bulmacayı kazanır ve ödülü tam alır.
  - [ ] AC4: Yarım bırakılan bulmaca, uygulama kapatılıp aynı gün açıldığında dolu hücreleriyle gelir; ertesi gün yeni bulmaca boş gelir.
  - [ ] AC5: Bağlantı yokken tamamlanan doğru çözüm, bağlantı gelince yeniden gönderildiğinde kabul edilir ve ödül yazılır.
  - [ ] AC6: İlk yanıt kaybolduktan sonra aynı gün yeniden gönderim, arada başka oyun kazanılsa ve ayarlar değişse bile ilk başarı yanıtını aynen döndürür. Yeni kazanma, ödül veya seri hareketi yazılmaz.

### FR-063 — Günlük ödül

- **Açıklama:** Kazanılan her bulmaca küçük bir ödül, `game_reward` (2) kredi getirir.
- **İş kuralları:**
  - Bir kullanıcı bir bulmacadan bir kez ödül alır.
  - Günde en çok `daily_game_reward_limit` (3) bulmaca ödül getirir. Sınır dolduktan sonra oynanabilir, ödül yazılmaz.
  - Çözüm süresi ödülü etkilemez.
- **Veri:** DM-GAME-PLAYS, DM-WALLETS, DM-POINT-LEDGER, DM-ECONOMY-SETTINGS
- **Yetki:** SEC-007
- **Ekran:** SCR-015, SCR-016, SCR-017
- **Kabul kriterleri:**
  - [ ] AC1: 10 saniyede de 40 dakikada da kazanılan bulmaca 2 kredi yazar.
  - [ ] AC2: Sınır 2 iken günün üçüncü bulmacasını kazanan kullanıcıya ödül yazılmaz; `rewarded = false` kaydedilir.
  - [ ] AC3: Kazanılmış bulmaca için yeniden gönderilen çözüm ödül yazmaz.

### FR-064 — Seri

- **Açıklama:** En az bir bulmaca kazanılan ardışık günler seriyi oluşturur. Seri bonusu oyunların asıl ödülüdür; kullanıcıyı her gün gelip oynamaya özendirir.
- **İş kuralları:**
  - Günün ilk kazanılan bulmacası seriyi bir artırır; süre ve günlük ödül sınırı seriyi etkilemez.
  - Seri `streak_days` (7) güne ulaştığında `streak_bonus` (50) kredi yazılır ve sayaç sıfırlanır.
  - Bir gün hiç bulmaca kazanılmazsa seri bozulur; sonraki kazanılan bulmaca yeni serinin ilk günüdür.
- **Veri:** DM-PROFILES, DM-WALLETS, DM-POINT-LEDGER, DM-ECONOMY-SETTINGS
- **Yetki:** SEC-007
- **Ekran:** SCR-015
- **Kabul kriterleri:**
  - [ ] AC1: Yedinci ardışık günün ilk kazanılan bulmacasında 2 kredi ödül ile 50 kredi bonus ayrı defter satırları olarak yazılır ve `current_streak` 0 olur.
  - [ ] AC2: Aynı gün kazanılan ikinci bulmaca seriyi artırmaz.
  - [ ] AC3: Serisi 4 olan kullanıcı bir gün oynamayıp ertesi gün kazanırsa serisi 1 olur.

## MOD-NOTIFICATIONS — Bildirimler

### FR-070 — Bildirimler

- **Açıklama:** Kullanıcı kendisini ilgilendiren olayları uygulama içinde görür.
- **İş kuralları:**
  - Bildirim türleri aşağıdaki tablodadır. Bildirimi yalnız backend yazar.
  - Bir sohbetin okunmamış `new_message` bildirimi varken aynı kişiye yenisi yazılmaz. Kullanıcı sohbeti nereden açarsa açsın, mesajlar FR-054 sınırına kadar okundu olarak işaretlenir. Karşı tarafın daha yeni okunmamış mesajı kalmayınca bildirimi de okundu olur.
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
| `review_received` | değerlendirilen | Yeni değerlendirme: ★ 5 | değerlendirenin adı | `review_id`, `rating` | SCR-018 (Değerlendirmelerim: kendi profilinin başkalarına görünen hâli) |
| `streak_bonus` | kullanıcı | 7 günlük seri tamamlandı | 50 kredi hesabına geçti | `days`, `amount` | SCR-015 |

- **Veri:** DM-NOTIFICATIONS
- **Yetki:** SEC-021
- **Ekran:** SCR-022
- **Kabul kriterleri:**
  - [ ] AC1: Başvuru kabul edilince başvurana bir bildirim oluşur ve okunmamış sayısı bir artar.
  - [ ] AC2: Okundu işaretlenen bildirim okunmamış sayısından düşer.
  - [ ] AC3: Aynı sohbette art arda gelen üç mesaj, okunmamış bildirim varken tek bildirim oluşturur.
  - [ ] AC4: Sohbeti Sohbet sekmesinden açan kullanıcının o sohbetle ilgili bildirimi okundu olur; sohbetten çıktıktan sonra gelen mesaj yeni bir bildirim oluşturur.
  - [ ] AC5: Kullanıcı hepsini okundu işaretleyince mesaj bildirimi de okundu olur, okunmamış mesaj sayısı değişmez. Liste yüklendikten sonra gelen bildirim okunmamış kalır.

## MOD-MODERATION — Moderasyon

### FR-072 — Engelleme

- **Açıklama:** Kullanıcı başka bir kullanıcıyı engeller.
- **İş kuralları:**
  - Engellenen kullanıcı engelleyenin ilanlarını göremez, ilanlarına başvuramaz ve ona mesaj gönderemez. İlan görünürlüğü iki yönlü kapanır (FR-033).
  - Açık rezervasyonlar etkilenmez; sohbet salt okunur olur.
  - Engelleme için onay sorulur; engeli kaldırırken sorulmaz.
  - Engeli yalnız koyan kişi kaldırır. Engel kalkınca ilanlar yeniden görünür ve sohbet yazmaya açılır.
- **Veri:** DM-BLOCKS
- **Yetki:** SEC-023
- **Ekran:** SCR-018, SCR-021
- **Kabul kriterleri:**
  - [ ] AC1: Engelleme sırasında `accepted` olan rezervasyon teslim edilip tamamlanabilir.
  - [ ] AC2: Kullanıcı kendisini engelleyemez.
  - [ ] AC3: Engelleyen kişi engeli kaldırınca iki taraf da yeniden mesaj yazabilir; engellenen kişinin engeli kaldırma denemesi reddedilir.

### FR-073 — Şikâyet

- **Açıklama:** Kullanıcı, ilan, mesaj ve değerlendirme şikâyet edilebilir.
- **İş kuralları:**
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

- **Veri:** DM-REPORTS, DM-MESSAGES, DM-REMOVED-MESSAGE-TEXTS
- **Yetki:** SEC-005, SEC-011, SEC-012, SEC-029, SEC-031
- **Ekran:** SCR-007, SCR-014, SCR-018, SCR-023, SCR-024
- **Kabul kriterleri:**
  - [ ] AC1: Şikâyet `open` durumunda oluşur; çözülünce `resolved`, reddedilince `dismissed` olur ve çözen kişi kaydedilir.
  - [ ] AC2: Öğrencinin şikâyet çözme denemesi reddedilir.
  - [ ] AC3: Şikâyet edilen mesajı açan moderatör, itirazı olmayan bu sohbetin başka bir mesajını okuyamaz.
  - [ ] AC4: Moderatörün kendisi hakkındaki şikâyeti çözme denemesi reddedilir; şikâyet listesinde de görünmez.
  - [ ] AC5: Aynı kişinin aynı ilana ikinci şikâyeti, ilki açıkken reddedilir; ilki kapandıktan sonra oluşur.
  - [ ] AC6: İki kişinin şikâyet ettiği ilan kaldırılınca iki şikâyet de `resolved` olur.
  - [ ] AC7: Ayrıntısı boş `other` şikâyeti oluşmaz.
  - [ ] AC8: Şikâyet eden öğrencinin kendi şikâyetinin sonucunu okuma denemesi sonuç döndürmez.
  - [ ] AC9: Zaten askıda olan kullanıcı hakkındaki açık şikâyet kapatılınca `resolved` olur.

### FR-074 — İlan kaldırma, askıya alma ve askıyı kaldırma

- **Açıklama:** Moderatör ilanı kaldırır (`removed`), kullanıcıyı askıya alır (`suspended`).
- **İş kuralları:**
  - Kaldırılan ilanın rezervasyonlarına FR-034 uygulanır.
  - Moderatör yalnız öğrencileri askıya alır ve askıdan çıkarır. Moderatör hesapları için bunu yalnız admin yapar.
  - Admin hesabı uygulamadan askıya alınamaz. Hiç kimse kendi hesabını askıya alamaz ve askıdan çıkaramaz.
  - Askı, Kullanıcılar ekranından kaldırılır. Moderatör bu ekranda yalnız öğrencileri ve askı işlemini görür; rol ve kredi işlemlerini yalnız admin görür.
  - Askıdaki kullanıcının ilanları gizlenir ve başvuru almaz; askı kalkınca önceki durumlarıyla yeniden görünür. İptal edilen rezervasyonlar geri gelmez.
  - Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir. Sohbet yeniden bağlanırken, uygulama öne gelince ve Storage yetki hatasından sonra da hesap denetlenir.
  - Askıya alınan kullanıcının taraf olduğu `requested` ve `accepted` rezervasyonlar `cancelled` olur ve emanetteki kredi alıcıya iade edilir.
  - `delivered` rezervasyonlar normal akışla, `disputed` rezervasyonlar moderatör kararıyla biter.
- **Veri:** DM-LISTINGS, DM-PROFILES, DM-BOOKINGS, DM-ESCROWS
- **Yetki:** SEC-002, SEC-010, SEC-028, SEC-101
- **Ekran:** SCR-024, SCR-027
- **Kabul kriterleri:**
  - [ ] AC1: Kaldırılan ilan listelerde ve aramada görünmez.
  - [ ] AC2: Askıya alınan kullanıcının giriş denemesi reddedilir.
  - [ ] AC3: Oturumu açık kullanıcının askıya alındıktan sonraki ilk isteği reddedilir ve oturumu kapanır.
  - [ ] AC4: Biri `accepted`, biri `delivered` iki rezervasyonu olan kullanıcı askıya alınınca ilki `cancelled` olur ve kredi iade edilir; ikincisi 48 saat sonunda tamamlanır.
  - [ ] AC5: Moderatörün başka bir moderatörü ya da admini askıya alma denemesi reddedilir.
  - [ ] AC6: Askıya alınan kullanıcının `active` ilanı aramada görünmez; askı kalkınca yeniden görünür.
  - [ ] AC7: Moderatörün kullanıcı aramasında moderatör ve admin hesapları gelmez.
  - [ ] AC8: Adminin bir admin hesabını askıya alma denemesi reddedilir.
  - [ ] AC9: Askıya alınan kullanıcı yeni canlı mesaj veya profil fotoğrafı alamaz. Sohbet yeniden bağlanırken ya da dosya işlemi yetki nedeniyle reddedildiğinde denetim giriş ekranını askı metniyle açar.

## MOD-ADMIN — Yönetim

Ekonomi ayarları FR-023, kredi düzeltme FR-025, askıya alma FR-074'tedir. Üniversite, bölüm, kategori ve oyun listeleri Supabase panelinden yönetilir; uygulamada ekranı yoktur.

### FR-080 — Moderatör rolü verme ve geri alma

- **Açıklama:** Admin bir öğrenciyi moderatör yapar ya da moderatörlüğünü geri alır.
- **İş kuralları:**
  - Admin kullanıcıyı ad soyad ya da e-posta ile arar. Moderatör yalnız öğrencileri ve yalnız ad soyadla arar; e-postaları görmez.
  - Arama en az 2 harfle başlar; büyük ve küçük harf ayırmaz. Sonuçlar ada göre sıralı, 20'şer gelir; admin yalnız moderatörleri, iki rol de yalnız askıdaki kullanıcıları listeleyebilir.
  - E-postasını doğrulamamış hesaplar da listede ve arama sonuçlarında görünür.
  - Hiç kimse kendi rolünü değiştiremez. Admin hesabının rolü uygulamadan değişmez.
  - Uygulamadan yalnız `moderator` rolü verilir ve geri alınır. `admin` rolü yalnız Supabase panelinden ya da kurulum betiğiyle verilir.
  - Moderatörlüğü geri alınan kullanıcı öğrenci olarak devam eder.
- **Veri:** DM-USER-ROLES, DM-ROLES, DM-PROFILES
- **Yetki:** SEC-009, SEC-028, SEC-031
- **Ekran:** SCR-027
- **Kabul kriterleri:**
  - [ ] AC1: Moderatör yapılan öğrenci şikâyet çözebilir; rolü geri alınınca çözme denemesi reddedilir.
  - [ ] AC2: Uygulamadan `admin` rolü verme denemesi, admin yapsa bile reddedilir.
  - [ ] AC3: Moderatörün rol verme denemesi reddedilir.
  - [ ] AC4: Moderatörün arama sonucunda e-posta alanı dönmez; e-posta ile araması sonuç getirmez.
  - [ ] AC5: Adminin başka bir adminin rolünü değiştirme denemesi reddedilir.

### FR-081 — İstatistikler

- **Açıklama:** Admin sistemin genel durumunu tek ekranda görür.
- **İş kuralları:**
  - Sayılar: kullanıcı, `active` ilan, `completed` rezervasyon, `open` şikâyet.
  - Her şikâyet ayrı sayılır; aynı içerik hakkındakiler birleştirilmez. Kullanıcı sayısına doğrulanmamış ve askıdaki hesaplar, ilan sayısına askıdaki kişinin `active` ilanı da girer.
  - Krediler: dolaşan (Σ bakiyeler), emanetteki (Σ `held` emanetler) ve yakılan (FR-024'teki tanımla).
  - Değerler ekran açılınca ve yenilenince hesaplanır.
  - Denetim eşitliğinin (FR-024) sağlanıp sağlanmadığı; sağlanmıyorsa fark.
- **Veri:** DM-PROFILES, DM-LISTINGS, DM-BOOKINGS, DM-REPORTS, DM-WALLETS, DM-ESCROWS, DM-POINT-LEDGER
- **Yetki:** SEC-026
- **Ekran:** SCR-026
- **Kabul kriterleri:**
  - [ ] AC1: 30 kredilik bir rezervasyon %10 kesintiyle tamamlanınca yakılan kredi 3 artar ve eşitlik sağlanmış görünür.
  - [ ] AC2: Moderatörün ve öğrencinin istatistikleri okuma denemesi reddedilir.

## Açık sorular

Açık soru kalmadı.
