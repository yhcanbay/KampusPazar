# KampüsMentör: yapılacaklar ve iki haftalık plan

> Sıra: **kararlar → promptlar → kod → teslim.** Bir aşama bitmeden sonrakine geçilmez.

| Aşama | Günler | Tarih | Bitti sayılması için |
|---|---|---|---|
| 1. Kararlar | 1–5 | 20–24 Aralık 2026 | Bütün açık sorular yanıtlandı ve dokümanlara işlendi |
| 2. Onay ve promptlar | 6–7 | 25–26 Aralık | Dokümanlar onaylı, bütün promptlar `aktif` |
| 3. Kodlama | 8–12 | 27–31 Aralık | Bütün promptlar çalıştırıldı, testler geçiyor |
| 4. Test ve teslim | 13–14 | 1–2 Ocak 2027 | Proje hocaya teslim edildi |

**Teslim tarihi: 4 Ocak 2027** (karar 1.1). Aşağıdaki plan iki gün önce, 2 Ocak'ta biter. 13. gün resmî tatildir (1 Ocak).

## Şimdi neredeyiz?

**3. aşama başladı: kodlama.** 15 doküman onaylı, 120 karar kaydı var (D-001…D-120). P-00…P-20, görsel ölçüler, ortak paket kilidi, veri sınırları, hata eşleme ve ortak kabul verisiyle derlendi. P-00…P-15 `aktif`. P-01…P-10 ve P-12…P-15 kodlandı ve kabul edildi. P-11 kodlandı; iki telefonla denenmesi kaldı. P-16…P-20 kullanıcı incelemesi için `taslak` durumdadır. Bir promptun kodu, o prompt onaylandıktan sonra yazılır.

**Sıradaki iş, bu sırayla:**

1. **P-14 ile P-15'in buluta alınması:** On migration buluttadır; P-14'ünki (`20261231000100_moderation.sql`) ile P-15'inki (`20261231000200_users.sql`) değildir. Gönderilene kadar Moderasyon ve Kullanıcılar ekranları bulutta çalışmaz. Telefondaki sürüm P-14'ün ekranlarını içerir, P-15'inkileri içermez. Geliştirici `npx --yes supabase@2.122.1 db push` ile gönderir.
2. **Telefonda deneme:** İlk on migration, bulmaca fonksiyonu ve gizli değerler buluttadır; oyunlar (P-12) ile Defter ve Bildirimler (P-13) telefonda tek hesapla denendi. Geliştirici profil ve fotoğraf yüklemeyi (P-07) dener. İki hesap isteyenler de kaldı: ilan ve başvuru (P-09), rezervasyon ekranları (P-10), iki telefonla sohbet (P-11), dolu Bildirimler listesi (P-13). Moderasyon (P-14) telefonda, Kullanıcılar (P-15) öykünücüde yerel sunucuyla denendi.
3. **P-16'nın okunması:** Kullanıcı promptu ve sorulan eksikleri okur, uygun bulursa `aktif` yaptırır. Sonraki promptlar da kodlanmadan önce böyle okunur. Kod `/pdd-run P-16` ile yazılır.

**Çalışma biçimi:** Onaylı doküman yalnız karar kaydıyla değişir: değişiklik istenince `/pdd-decide` çalışır, dokümanın `rev` değeri artar ve etkilenen promptlar yeniden derlenir. Her prompt, kullanıcı okuyup uygun bulunca `aktif` olur. Kodlarken çıkan eksikler ve değişen kararlar, sonraki prompta geçilmeden dokümana ve prompta geri yazılır (`PDD.md` → 2, kural 10).

**Nasıl kullanılır**

- Kararları numarasıyla yanıtlayın (ör. "2.3: evet, yeniden açılsın"). Yanıt önce ilgili dokümana işlenir, sonra burada `[x]` yapılır.
- Kararların asıl yeri dokümanlardır. Bu dosya yalnız neyin kaldığını gösterir.
- Parantez içi, sorunun kaynağıdır: `02 S6` = `02` numaralı dokümanın 6. açık sorusu (19 Aralık 2026'daki numarasıyla). **yeni** = hiçbir dokümanın açık sorular listesinde yok.

---

## A. Alınan kararlar nerede?

| Konu | Yer |
|---|---|
| Projenin amacı, kapsam içi ve kapsam dışı | [01](01-project-overview.md) → giriş, 4 |
| Temel iş akışları, modül listesi, sözlük | [01](01-project-overview.md) → 5, 6, 8 |
| Kayıt, doğrulama, giriş, başlangıç bonusu, profil | [02](02-functional-requirements.md) → FR-001…007 · [modules/auth](modules/auth.md) |
| Kredi kuralları ve ekonomi ayarlarının değerleri | [02](02-functional-requirements.md) → FR-020…025 · [modules/economy](modules/economy.md) |
| İlanlar, kapasite, favoriler, arama | [02](02-functional-requirements.md) → FR-030…035, FR-071, FR-075 · [modules/listings](modules/listings.md) |
| Rezervasyon, emanet, itiraz, değerlendirme | [02](02-functional-requirements.md) → FR-040…046 · [modules/bookings](modules/bookings.md) |
| Sohbet | [02](02-functional-requirements.md) → FR-050…055 · [modules/chat](modules/chat.md) |
| Günlük oyunlar, ödül, seri | [02](02-functional-requirements.md) → FR-060…064 · [modules/games](modules/games.md) |
| Bildirimler | [02](02-functional-requirements.md) → FR-070 · [modules/notifications](modules/notifications.md) |
| Engelleme, şikâyet, askıya alma | [02](02-functional-requirements.md) → FR-072…074 · [modules/moderation](modules/moderation.md) |
| Moderatör rolü, istatistikler | [02](02-functional-requirements.md) → FR-080, FR-081 · [modules/admin](modules/admin.md) |
| Teknoloji (Flutter, yalnız Android, Supabase) ve mimari kurallar | [03](03-technical-architecture.md) → 1, 2, 3 |
| 24 tablo, alanları ve veritabanı fonksiyonları | [04](04-database-design.md) → 2, 4 |
| Roller, yetki matrisi, güvenlik kuralları | [06](06-authentication-authorization.md) → 2, 3, 4 |
| Görsel tasarım, bileşenler, 28 ekran, menü | [05](05-ui-ux-guidelines.md) → 1–6 · kaynak: `design/kampuspazar_kareli_defter_v3.html` |
| Çalışma kuralları, en az 15 tablo ve 15 ekran şartı | [PDD.md](PDD.md) → 2, 7 |
| Onaydan sonra değişen kararlar | `docs/decisions/` → D-001…D-042; liste: [00-index](00-index.md) → Kararlar |
| Yapay zekâya verilen nihai şartnameler | `docs/prompts/` → P-00…P-20; liste: [00-index](00-index.md) → Promptlar |

Bütün dokümanlar 20 Aralık 2026'da onaylandı. Güncel `rev` değerleri [00-index](00-index.md)'dedir.

---

## B. Alınacak kararlar

Toplam 78 karar: 51'i dokümanlardaki açık sorular, 27'si yeni.

### Bölüm 1: Hoca şartları ve öncelik

- [x] **1.1** Teslim tarihi nedir? (01 S3)
- [x] **1.2** Hoca Firebase yerine Supabase kullanılmasını kabul ediyor mu? (yeni)
- [x] **1.3** Süre yetmezse hangi işlevler bırakılabilir? (02 S20)
- [x] **1.4** Durum yönetimi: Provider, `setState`, Riverpod ya da Bloc? Derste hangisi öğretildi? (03 S1)
- [x] **1.5** Derste öğretilen paketler neler? Sayfa geçişi, tarih biçimi, fotoğraf seçimi ve yarım kalan bulmacayı saklamak için paket kullanılacak mı? (03 S2)
- [x] **1.6** Uygulama hangi sorunu çözüyor; öğrenciler bugün yardımı nasıl buluyor? (01 S1)
- [x] **1.7** Projenin başarılı sayılması için ölçülebilir hedefler neler? (01 S2)
- [x] **1.8** Ne teslim edilecek (APK, kaynak kod, rapor, sunum)? Tablo ve ekran sayısı dışında şart var mı? (01 S3)

### Bölüm 2: Kredi, ilan ve rezervasyon

- [x] **2.1** Alıcı yardımı alıp satıcı "tamamlandı" demeden iptal ederse kredisinin tamamını geri alıyor. Bu nasıl önlenecek? (yeni, FR-041)
- [x] **2.2** Talep ilanında bir başvuru kabul edilince bekleyen diğerleri otomatik reddedilir mi? (02 S1)
- [x] **2.3** Kabul edilmiş talep rezervasyonu iptal olursa kapanan ilan yeniden açılır mı? (02 S2)
- [x] **2.4** İlan duraklatılınca, kapatılınca ya da kaldırılınca bekleyen ve yürüyen rezervasyonlara ne olur? (02 S3)
- [x] **2.5** Kullanıcı askıya alınınca açık rezervasyonlarına ve emanetteki kredisine ne olur? Oturumu hemen kapanır mı? (02 S4)
- [x] **2.6** İtirazlı rezervasyon ilan kapasitesinden yer tutar mı? (02 S5)
- [x] **2.7** İlan hangi durumda başlar; durumlar arasında kim, ne zaman geçiş yapar? (02 S13, 04 S5)
- [x] **2.8** Kesinti oranı değişirse yürüyen rezervasyona eski oran mı, yeni oran mı uygulanır? Ekonomi ayarlarının alt ve üst sınırları neler? (yeni, FR-023)
- [x] **2.9** Yakılan kesinti hangi tabloda saklanacak? (04 S1)
- [x] **2.10** İtiraz nedeni hangi tabloda saklanacak? (04 S2)
- [x] **2.11** Bakiye başka kullanıcılardan nasıl gizlenecek? (04 S3)
- [x] **2.12** Arama sonuçları hangi sırayla, kaçar kayıtla gelir? (02 S14)

### Bölüm 3: Oyun, hesap, moderasyon ve yetki

**Oyun**

- [x] **3.1** Coronet'teki çözümler herkese açık. Bu risk kabul mü edilecek, yoksa bulmaca değiştirilerek mi sunulacak? (02 S6)
- [x] **3.2** Yanlış çözüm gönderen kullanıcı aynı bulmacayı yeniden deneyebilir mi? (02 S7)
- [x] **3.3** 20 saniyeden kısa süren geçerli çözüm seriyi ilerletir mi? (02 S8)
- [x] **3.4** Geçmiş günlerin bulmacaları oynanabilir mi? Oynanamazsa günde 3 ödül sınırına gerek var mı? (yeni, FR-063)
- [x] **3.5** Gece yarısından önce başlayıp sonra biten oyun hangi güne sayılır? (yeni, FR-064)

**Hesap ve profil**

- [x] **3.6** Şifre kuralı nedir? (06 S1)
- [x] **3.7** Oturumun süre sınırı olacak mı? (06 S2)
- [x] **3.8** Kullanıcı hangi profil bilgilerini değiştirebilir? Hesap silme olacak mı? (02 S9)
- [x] **3.9** Kullanıcı, ilan ya da mesaj silinince bağlı kayıtlara ne olur? (04 S4)
- [x] **3.10** İlk admin hesabı nasıl oluşturulacak? Gösterim için test hesapları gerekecek mi? (06 S8)
- [x] **3.11** Personel moderatör olabilir deniyor, ama kayıt öğrenci e-postası, bölüm ve sınıf istiyor. Personel nasıl kaydolacak? (yeni)

**Moderasyon**

- [x] **3.12** Moderatör, şikâyet edilen mesajı okuyabilecek mi? (06 S3)
- [x] **3.13** Moderatör kendi taraf olduğu itirazı ya da kendisi hakkındaki şikâyeti çözebilir mi? (06 S4)
- [x] **3.14** İtirazda moderatör bütün sohbeti mi, yalnız ilgili mesajları mı görecek? (06 S5)
- [x] **3.15** Moderatör başka bir moderatörü ya da admini askıya alabilir mi? (06 S6)
- [x] **3.16** Şikâyet edilen yorum ve mesaj nasıl kaldırılır? Kaldırılan yorum puan ortalamasından düşer mi? (yeni, FR-073)
- [x] **3.17** Engel ve askı nasıl kaldırılır? Askıdaki kullanıcının ilanları listelenir mi? (yeni, FR-072, FR-074)

**Yönetim ve diğer**

- [x] **3.18** Admin kullanıcıyı nasıl bulur, hangi rolleri verir ve geri alır? (02 S10)
- [x] **3.19** Üniversite, bölüm, kategori ve oyun listelerini kim, nereden yönetir? (02 S11)
- [x] **3.20** Admin istatistik ekranı denetim eşitliği dışında ne gösterir? (02 S12)
- [x] **3.21** Yetki matrisinde olmayan işlemlerin yetkisi nedir (profil, bildirim, favori, engelleme, oyun…)? (06 S7)
- [x] **3.22** Profil ve yönetim işlevleri (rol, istatistik, listeler) hangi modülde yer alacak? Şu an hiçbir modülde yoklar. (yeni)
- [x] **3.23** Bildirimler yalnız uygulama içinde mi, telefona anlık bildirim de gider mi? (02 S15)
- [x] **3.24** Sohbette geçmiş mesajlar kaçar kayıtla yüklenir? (yeni, modules/chat)
- [x] **3.25** Yarım kalan bulmaca saklanacak mı; kullanıcı kaldığı yerden devam edecek mi? (yeni, FR-062)
- [x] **3.26** Kullanıcının sildiği mesajın metnini moderatör itirazda ya da şikâyette görebilir mi? (yeni, FR-055)
- [x] **3.27** Profil fotoğrafı hangi dosya türünde ve en çok kaç MB olabilir? (yeni, FR-007)

### Bölüm 4: Ekranlar ve görsel stil

- [x] **4.1** Aday ekran listesi doğru mu; eklenecek, birleştirilecek ya da çıkarılacak ekran var mı? (05 S5)
- [x] **4.2** Listede olmayan şu ekranlar eklenecek mi: ilanlarım, rezervasyon listesi, profil düzenleme, engellenenler, rol yönetimi, kredi düzeltme? (yeni)
- [x] **4.3** Alt menüde hangi sekmeler olacak? Moderatör ve admin ekranlarına nereden girilecek? (05 S4)
- [x] **4.4** Renkler, yazı tipi ve boşluklar neler? Koyu tema ve logo olacak mı? (05 S1)
- [x] **4.5** Buton, giriş alanı ve kart nasıl görünecek? Hazır Material 3 görünümü yeterli mi? (05 S2)
- [x] **4.6** Yükleniyor, boş ve hata durumları ile form hataları nasıl gösterilecek? (05 S3)
- [x] **4.7** Her ekranın yerleşimi, metinleri ve durumları nedir? (05 S6; 4. ve 5. günde ekran ekran)
- [x] **4.8** Tasarımdaki "Defter" ana ekranı eklenecek mi? Menü sekmeleri ve kısa adları buna göre ne olacak? (yeni, 05)
- [x] **4.9** Kenar notunda ilan için hangi zaman gösterilecek; ilana tarih alanı eklenecek mi? (yeni, 05)
- [x] **4.10** Kırmızı kenar çizgisi ve not sütunu hangi ekranlarda olacak? (yeni, 05)
- [x] **4.11** Moderatör askıyı hangi ekrandan kaldıracak? (yeni, FR-074)
- [x] **4.12** Açık gri metinler kontrast için koyulaştırılsın mı? (yeni, 05)
- [x] **4.13** Moderasyondan kalan ayrıntılar: İtirazlar sekmesinin satırı, moderatörün salt okunur açtığı sohbetin başlığı ve mesajların kime ait olduğu, kaldırılan mesajın etiketi, kullanıcı şikâyetinin kartı (yeni, 05 S1)

### Bölüm 5: Teknik konular

- [x] **5.1** Flutter kodu ve Supabase dosyaları hangi klasörlerde duracak; Flutter klasörü nasıl bölünecek? (03 S3, ayrıca `PDD.md` 7. bölüm)
- [x] **5.2** Yerel Supabase (Docker) mi, bulut projesi mi? Veritabanı kuralları nasıl test edilecek? (03 S4)
- [x] **5.3** Doğrulama ve sıfırlama e-postaları hangi SMTP servisiyle gönderilecek? (03 S7)
- [x] **5.4** Dosya ve sınıf adlandırma, hata yönetimi ve loglama kuralları neler? (03 S5)
- [x] **5.5** Performans, erişilebilirlik ve çevrimdışı davranış için şart var mı? (03 S6)
- [x] **5.6** E-posta uzantısı backend'de auth hook ile mi, trigger ile mi kontrol edilecek? (yeni, FR-002)
- [x] **5.7** E-postadaki doğrulama bağlantısı nereyi açar? Bağlantılar Android uygulamasını nasıl açacak? (yeni, FR-003, FR-005)
- [x] **5.8** İlan durumunu değiştirme, ilan kaldırma, askıya alma, şikâyet çözme, kullanıcı arama, rol verme ve istatistik için hangi veritabanı fonksiyonları yazılacak? (yeni, modules/moderation, modules/admin)
- [x] **5.9** Silinen mesajın metni, taraflardan gizli ve moderatöre açık olacak biçimde nerede saklanacak? (yeni, FR-055)

### Bölüm 6: Metinler, listeler ve ilk veriler

- [x] **6.1** İlk kategori listesi nedir? (02 S16)
- [x] **6.2** Şikâyet nedenleri nelerdir? (02 S17)
- [x] **6.3** Sistem mesajlarının ve bildirimlerin kesin metinleri nelerdir? (02 S18)
- [x] **6.4** Bildirim türleri nelerdir; her tür hangi bilgiyi taşır? (04 S6)
- [x] **6.5** Hata durumlarında kullanıcıya hangi metinler gösterilecek? Ekranlara özel metinler ve şunlar: beklenmeyen sunucu hatası; işlem sırasında kaydın değişmiş olması; ilan, mesaj ve değerlendirme kaldırma onayı; admin hesabı için pasif askı seçeneği (05 S2)
- [x] **6.6** Moderatörün itirazda sohbeti okuyabildiği kullanıcıya nasıl bildirilecek? (02 S19)
- [x] **6.7** Başlangıçta hangi üniversiteler, e-posta alan adları ve bölümler yüklenecek? (yeni)
- [x] **6.8** `city`, `faculty`, `icon` ve `sort_order` alanları zorunlu mu? (04 S5)
- [x] **6.9** Şikâyet kararına yazılan not hangi ekranda okunacak, yoksa kaldırılacak mı? İçeriği bu arada kalkmış şikâyet hangi durumla kapanacak? (yeni, 02 S2)

---

## C. Gün gün plan

### Aşama 1: Kararlar

**Gün 1 · 20 Aralık Pazar · Hoca şartları, kredi ve rezervasyon**

- [x] Hocaya 1.1 ve 1.2 soruldu
- [x] Bölüm 1 yanıtlandı (1.1–1.8)
- [x] Bölüm 2 yanıtlandı (2.1–2.12)
- [x] Yanıtlar `01`, `02`, `03`, `04` ve ilgili modüllere işlendi

**Gün 2 · 21 Aralık Pazartesi · Oyun, hesap, moderasyon ve yetki**

- [x] Bölüm 3 yanıtlandı (3.1–3.27)
- [x] Yanıtlar `02`, `04`, `06` ve ilgili modüllere işlendi
- [x] Yetki matrisinin eksik satırları eklendi

**Gün 3 · 22 Aralık Salı · Ekran listesi, stil ve teknik konular**

- [x] Ekran listesi ve menü kesinleşti; ekranlara `SCR-###` kimliği verildi (4.1–4.3)
- [x] Görsel stil ve ortak bileşenler kesinleşti (4.4–4.6)
- [x] Bölüm 5 yanıtlandı (5.1–5.9)
- [x] `PDD.md` 7. bölümdeki kod klasörleri ve test aracı dolduruldu

**Gün 4 · 23 Aralık Çarşamba · Ekran yerleşimleri, ilk yarı (4.7)**

- [x] Kayıt, doğrulama, giriş ve şifre ekranları
- [x] Defter, ilan ekranları ve favoriler
- [x] Rezervasyon ve değerlendirme ekranları
- [x] Kredi hareketleri ve profil ekranları

**Gün 5 · 24 Aralık Perşembe · Ekran yerleşimleri, ikinci yarı; metinler**

- [x] Sohbet ve bildirim ekranları
- [x] Oyun ekranları
- [x] Şikâyet, moderasyon ve admin ekranları
- [x] Ekranlardan kalan ayrıntılar (4.13)
- [x] Bölüm 6 yanıtlandı (6.1–6.9)
- [x] **Aşama kontrolü:** B bölümünde işaretsiz karar ve dokümanlarda açık soru kalmadı

### Aşama 2: Onay ve promptlar

Bir prompt derlenip denetimden geçince kutusu işaretlenir. Okunması ayrı bir kutudur.

**Gün 6 · 25 Aralık Cuma · Doküman onayı ve temel promptlar**

- [x] `/pdd-lint` çalıştırıldı; önemli bulgu kalmadı
- [x] Dokümanlar onaylandı (`/pdd-init onayla hepsi`)
- [x] Prompt planı çıkarıldı ve onaylandı (`/pdd-compile ilk`)
- [x] P-00 Temel bağlam ve kodlama kuralları
- [x] P-01 Proje iskeleti ve Supabase bağlantısı
- [x] P-02 Tema ve ortak bileşenler
- [x] P-03 Tablolar ve ilk veriler
- [x] P-04 Yetki kuralları
- [x] P-05 Kimlik doğrulama
- [x] P-06 Kredi ekonomisi
- [x] P-07 Profil

**Gün 7 · 26 Aralık Cumartesi · Modül promptları**

- [x] P-08 Rezervasyon fonksiyonları
- [x] P-09 İlanlar
- [x] P-10 Rezervasyon ekranları
- [x] P-11 Sohbet
- [x] P-12 Günlük oyunlar
- [x] P-13 Defter ve bildirimler
- [x] P-14 Şikâyet, itiraz ve askıya alma
- [x] P-15 Kullanıcı yönetimi
- [x] P-16 Engelleme
- [x] P-17 İstatistikler
- [x] P-18 Favoriler
- [x] P-19 Queensguard ekranı
- [x] P-20 Uçtan uca senaryolar ve yetki testleri
- [x] Promptlarda olup dokümanlarda yazmayan on yedi ayrıntı onaylandı ve dokümanlara işlendi (D-009, D-010)
- [x] Tutarlılık analizinden çıkan on bir karar dokümanlara ve promptlara işlendi (D-011…D-021)
- [x] 22 Aralık lint raporundan çıkan dört karar dokümanlara ve promptlara işlendi (D-022…D-025)
- [x] Tekrarlanabilir çıktı için yedi karar dokümanlara ve promptlara işlendi (D-026…D-032)
- [ ] **Aşama kontrolü:** bütün promptlar okundu, `aktif` ve denetimde "ENGEL" yok

### Aşama 3: Kodlama

Her prompt `/pdd-run P-##` ile çalıştırılır; skill kullanılamıyorsa [RUNBOOK.md](RUNBOOK.md) izlenir. Bir kutu şu beşi tamamsa işaretlenir: `flutter analyze` temiz, testler geçiyor, promptun "Geliştiricinin yapacakları" adımları yapıldı, sonuç telefonda denendi, çalıştırma günlüğü yazıldı.

**Gün 8 · 27 Aralık Pazar · Temel**

- [x] Supabase projesi, uygulama şifresi alınmış Gmail hesabı, Docker ve test telefonu hazır
- [x] P-01 Proje iskeleti ve Supabase bağlantısı
- [x] P-02 Tema ve ortak bileşenler
- [x] P-03 Tablolar ve ilk veriler
- [x] P-04 Yetki kuralları

**Gün 9 · 28 Aralık Pazartesi · Hesap ve kredi**

- [x] P-05 Kimlik doğrulama
- [x] P-06 Kredi ekonomisi
- [ ] P-07 Profil

**Gün 10 · 29 Aralık Salı · İlan ve rezervasyon**

- [x] P-08 Rezervasyon fonksiyonları
- [x] P-09 İlanlar
- [ ] P-10 Rezervasyon ekranları
- [ ] **Ara kontrol:** gecikme varsa 1.3 kapsamındaki daraltma proje sahibinin ayrı kararıyla uygulanır. Değerlendirme sırası Queensguard (P-19), favoriler (P-18), istatistikler (P-17), engelleme (P-16). Çıkarılan promptlar ve uygulanamayan testler karar kaydında belirtilir, P-20 yeniden derlenir.

**Gün 11 · 30 Aralık Çarşamba · Sohbet, bildirim ve oyun**

- [ ] P-11 Sohbet
- [x] P-12 Günlük oyunlar
- [x] P-13 Defter ve bildirimler

**Gün 12 · 31 Aralık Perşembe · Moderasyon ve yönetim**

- [x] P-14 Şikâyet, itiraz ve askıya alma
- [x] P-15 Kullanıcı yönetimi
- [ ] P-16 Engelleme
- [ ] P-17 İstatistikler
- [ ] P-18 Favoriler
- [ ] P-19 Queensguard ekranı
- [ ] **Aşama kontrolü:** en az 15 ekran ve 15 tablo çalışıyor; yeni özellik eklenmeyecek

### Aşama 4: Test ve teslim

**Gün 13 · 1 Ocak Cuma (resmî tatil) · Test ve düzeltme**

- [ ] P-20 Uçtan uca senaryolar ve yetki testleri
- [ ] Tam teslimde P-16–P-19 dahil modüller hazır ve 39 yetki testi geçiyor. 15 ekran ve 15 tablo kanıtı P-20 raporuna işlenir.
- [ ] İki telefonla tam akış denendi: ilan → başvuru → sohbet → teslim → onay → kredi
- [ ] İtiraz, iptal ve iade akışları denendi
- [ ] Toplam kredi eşitliği doğrulandı (FR-024)
- [ ] Bulunan hatalar düzeltildi

**Gün 14 · 2 Ocak Cumartesi · Teslim**

Hocaya teslim edilecekler: `docs/` klasörü, GitHub'daki kaynak kod ve çalışan APK (karar 1.8).

- [ ] Gösterim için test hesapları ve örnek veriler hazır
- [ ] Android kurulum dosyası (APK) oluşturuldu ve telefona kurulup denendi
- [ ] README yazıldı: proje tanıtımı, kurulum, test hesaplarının adresleri (şifreler yazılmaz)
- [ ] Test hesaplarının şifreleri hocaya ayrıca verildi
- [ ] Son `/pdd-lint` temiz; `00-index.md` güncel
- [ ] Sunum ve gösterim provası yapıldı
- [ ] Proje hocaya teslim edildi
- [ ] Teslimden sonra, not açıklanana kadar: Supabase projesi haftada en az bir kez kontrol ediliyor (az kullanılırsa duraklatılır)
