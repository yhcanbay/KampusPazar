---
id: P-20
baslik: Uçtan uca senaryolar ve yetki testleri
durum: taslak
rev: 3
kod_rev: 0
son_karar: D-032
kaynaklar:
  - docs/05-ui-ux-guidelines.md@23
  - docs/01-project-overview.md@3
  - docs/02-functional-requirements.md@17
  - docs/04-database-design.md@13
  - docs/06-authentication-authorization.md@4
kapsar: [FR-024, SEC-100, SEC-101, SEC-026, SEC-102, NFR-002]
onkosul: [P-13, P-16, P-17, P-18, P-19]
cikti_dosyalari: []
---

# P-20 — Uçtan uca senaryolar ve yetki testleri

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Tam teslim kapsamındaki uygulamayı doğrula. 39 yetki senaryosunu tek bir pgTAP dosyasında topla, karma kredi akışını sına, iki telefonla canlı senaryoları uygula, APK ve kök kurulum kılavuzunu teslim et. Özellik eklenmez; bulunan hatalar raporlanır ve ilgili promptun koduna işlenir.

## 2. Bağlam

Proje şu ölçütlerle başarılı sayılır: ilandan kredi aktarımına kadar olan akış iki telefonda hatasız tamamlanır; bütün denemelerden sonra kredi denetimindeki fark 0'dır; 39 yetki senaryosunun hepsi beklenen sonucu verir; en az 15 ekran ve en az 15 tablo çalışır.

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

**Elle denenecek adımlar** (iki telefon, bulut projesi, test hesapları Selin ve Kerem; sonuç raporda adım adım yazılır):

1. Gerçek bir okul e-postasıyla kayıt, kodla doğrulama, 50 kredi ve hoş geldin mesajı.
2. Selin teklif ilanı açar; Kerem arar, filtreler, başvurur; bakiyesi düşer.
3. Selin bildirimi görür, kabul eder; iki telefonda canlı mesajlaşırlar; okunmamış sayısı sohbet açılınca kalkar.
4. Selin "Tamamlandı" der, Kerem "Yardımı aldım" der ve değerlendirir; krediler ve puan güncellenir.
5. Kerem talep ilanı açar; Selin başvurur; kabul, itiraz, moderatör incelemesi ve karar.
6. Bir ilan şikâyet edilir; moderatör kaldırır; ilan listeden düşer.
7. Moderatör Kerem'i askıya alır; Kerem'in açık oturumu ilk işlemde kapanır; askı kaldırılınca yeniden girer.
8. Günün Sudoku'su çözülür; uçak kipinde bitirilen Mini Sudoku bağlantı gelince gönderilir.
9. P-00'daki 360 × 800, `tr_TR` ve sabit tarih düzeninde aynı örnek veriyle yerleşimler, metinler ve durumlar karşılaştırılır. %130 yazı ölçeğinde bütün ekranlar gezilir. Karşılaştırılan çalıştırmalarda aynı SDK ve kilit dosyası kullanılır.

## 5. Ekranlar

Yeni ekran yok. P-00'daki SCR kataloğunun 28 ekranı ve önkoşul promptlarındaki gerekli görünümleri en az bir kez aç. Yerleşim, metin, erişim ve durumları o ekranın önkoşul promptundaki tanımla karşılaştır.

## 6. Yetkilendirme

39 senaryo `supabase/tests/900_access_matrix.sql` dosyasında bu sırayla bulunur; testin adı senaryonun numarasıyla başlar ("T16: alıcı accepted işi iptal edemez"). "Sonuç dönmez" 0 satır, "reddedilir" hata ya da 0 satır etkileyen güncelleme demektir; ikinci durumda satırın değişmediği ayrıca denetlenir.

## 7. Backend iletişimi

Yeni çağrı yok.

## 8. Kısıtlar

- **Kullanılacak paketler:** yeni paket yok; `integration_test` eklenmez. Uçtan uca akış elle, yetki ve kredi kuralları pgTAP ile sınanır.
- Testi geçirmek için test gevşetilmez; hata ilgili yerde düzeltilir. Veritabanı düzeltmesi yeni bir migration dosyasıdır. Farklı uygulama çıktıları karşılaştırılıyorsa önce aynı test verisini, onaylı prompt revizyonlarını, Flutter SDK sürümünü ve çözülmüş kilit dosyasını doğrula.
- Bulut projesindeki veriyi silen komut çalıştırılmaz.

## 9. Kapsam dışı

- Yeni özellik, görünüş değişikliği, yük testi, mağazaya yükleme.
- Bu revizyon tam teslim içindir. Bütün önkoşul çıktıları hazır olmalıdır. Kapsamın daraltılması proje sahibinin ayrıca seçtiği teslim kapsamına göre yeni prompt revizyonunda tanımlanır.

## 10. Çıktı

- `supabase/tests/900_access_matrix.sql`, `supabase/tests/910_credit_audit.sql`
- `frontend/build/app/outputs/flutter-apk/app-release.apk` (depoya eklenmez)
- Kök `README.md`: projenin adı ve kısa tanıtımı, Flutter 3.47.5 ve Dart 3.13.4, Android 7 alt sınırı, yerel Supabase ve Flutter kurulum/test komutları, bulut yapılandırmasının gizli olmayan adımları, APK konumu ve P-05'teki dört test hesabının e-posta adresi ile rolü. Şifre, gizli anahtar, doğrulama veya cron gizli değeri yazılmaz (SEC-102).
- Bitince: bütün test sonuçları, elle denenen adımların sonucu, bulunan ve düzeltilen hatalar, açık kalanlar.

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
| 28 | [T28] ROLE-ADMIN: Uygulamadan `admin` rolü verir → reddedilir (fonksiyon) | pgTAP |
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
| 42 | `flutter analyze` uyarısız, `flutter test` ve `npx supabase test db` hatasızdır | komut çıktısı |
| 43 | Kurulum dosyası iki telefona kurulur ve iki telefon dokuz adımı tamamlar | elle |
| 44 | En az 15 ekran ve en az 15 uygulama tablosu çalışır. Açılıp beklenen içeriği gösteren ekranları SCR kimliğine göre birer kez say. Veritabanı testinde P-03'te tanımlı uygulama tablolarının varlığını şema ve tablo adıyla doğrula, Supabase'in hazır tablolarını sayıya katma. Geçen ekran ve tablo kimliklerini ve toplamlarını raporla. | elle, pgTAP |
| 45 | Tam teslimde P-16–P-19 kodları üretilmiş ve doğrulanmıştır. `900_access_matrix.sql` T1–T39 senaryolarının tamamını, T27 dahil, başarılı olarak raporlar. | çalıştırma günlüğü, pgTAP |
| 46 | [NFR-002] Sabit örnek veriyle %100 ve %130 yazı ölçeğinde ekran karşılaştırması kaydedilir. Kök kurulum kılavuzu ve APK `Çıktı` maddelerine uyar. | elle |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-25 | — | 15 ekran ve 15 tablo başarı ölçütünün açık kabul maddesi |
| 3 | 2026-12-25 | D-27, D-31, D-32 | Tam teslim zinciri, görsel kabul ve kök kurulum kılavuzu |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
