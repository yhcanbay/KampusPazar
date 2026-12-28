---
id: P-07
baslik: Profil
durum: taslak
rev: 9
kod_rev: 0
son_karar: D-066
kaynaklar:
  - docs/02-functional-requirements.md@22
  - docs/03-technical-architecture.md@18
  - docs/04-database-design.md@24
  - docs/05-ui-ux-guidelines.md@37
  - docs/06-authentication-authorization.md@7
  - docs/modules/auth.md@6
kapsar: [MOD-AUTH, FR-004, FR-007, FR-046, SCR-018, SCR-019, SEC-016, SEC-018, SEC-019, ARCH-013]
onkosul: [P-06]
cikti_dosyalari: []
---

# P-07 — Profil

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Kullanıcının kendi profilini, başkasının profilini ve profil düzenlemeyi yaz: fotoğraf kovası ve politikası, bölüm trigger'ı, Java ile fotoğraf seçici, üç ekran. P-06'daki Kredi hareketleri ve Ekonomi ayarları ekranlarına giriş buradan açılır.

## 2. Bağlam

**[MOD-AUTH]** Profil, alt menünün beşinci sekmesidir ve kişisel listelerin, moderasyon ve yönetim ekranlarının giriş kapısıdır. Başkasının profiline ilan, rezervasyon ve sohbet ekranlarından gelinir. Değerlendirmeler burada okunur; değerlendirme yazma P-10'un, puanın hesaplanması P-08'in işidir.

## 3. Veri modeli

Tablolar P-03'tedir: `profiles`, `departments`, `universities`, `reviews`.

**Fotoğraf dosyası:** Supabase Storage'da özel (herkese açık olmayan) `avatars` kovası. Dosya yolu `{kullanıcı kimliği}/{uuid}.jpg` ya da `.png`'dir; `profiles.avatar_url` bu yolu saklar. Kovanın sınırları: en çok 2 097 152 bayt (2 MB), yalnız `image/jpeg` ve `image/png`.

## 4. İş kuralları

### [FR-007] Profil düzenleme

Kullanıcı kendi profilini düzenler.

- Değiştirilebilen bilgiler: ad soyad, bölüm, sınıf, hakkında yazısı ve profil fotoğrafı.
- E-posta ve üniversite değiştirilemez. Yeni bölüm, kullanıcının üniversitesinin bölümlerinden biridir.
- Profil fotoğrafı JPG ya da PNG'dir ve en çok 2 MB olabilir; sınır backend'de de zorlanır.
- Hesap silme yoktur.

**[FR-046] Değerlendirmelerin okunması.** Profilde ortalama puan, değerlendirme sayısı ve değerlendirmeler görünür; en yeni üstte, 20'şer yüklenir. Moderatörün kaldırdığı (`removed_at` dolu) değerlendirme listede görünmez, ortalamaya ve sayıya girmez. Gönderilen değerlendirme değiştirilemez ve silinemez.

**[FR-004] Çıkış.** [Çıkış yap] onay sormadan oturumu kapatır ve SCR-001'i açar; uygulama yeniden açıldığında oturum kapalıdır.

**Bölüm trigger'ı:** `profiles` tablosunda `department_id` değişirken yeni bölüm kullanıcının `university_id`'sine ait değilse `invalid_input`.

**Fotoğraf değiştirme sırası:** (1) yeni dosya yeni bir adla yüklenir, (2) profil güncellenir, (3) eski dosya silinir. (2) başarısız olursa yeni dosya silinir. (3) başarısız olursa hata gösterilmez. "Fotoğrafı kaldır" alanı boşaltır, sonra dosyayı siler. Bütün değişiklikler [Kaydet]'e basılınca yapılır.

**Fotoğraf seçici (Java):** `MainActivity.java`, `MethodChannel` adı `com.kampusmentor.app/photo`, yöntem `pickImage`.

| Durum | Dönen |
|---|---|
| Kullanıcı dosya seçti | `{"bytes": byte[], "mimeType": "image/jpeg" ya da "image/png"}` |
| Vazgeçti | `null` |
| Dosya 2 MB'tan büyük ya da türü başka | `invalid_file` kodlu hata |
| Dosya okunamadı | `read_failed` kodlu hata |

Seçici Android'in kendi belge seçicisidir: `Intent.ACTION_OPEN_DOCUMENT`, `image/*`, `EXTRA_MIME_TYPES` jpeg ve png. Uygulama depolama izni istemez. Dosya arka planda okunur; 2 MB + 1 bayttan sonrası okunmaz. Tür, dosyanın ilk baytlarından denetlenir (JPEG `FF D8 FF`, PNG `89 50 4E 47`).

**Fotoğrafın gösterilmesi:** `PhotoService.load(path)` dosyayı oturumla indirir ve uygulama açıkken bellekte saklar; aynı yol ikinci kez indirilmez. Bütün ekranlar `AppAvatar`'a fotoğrafı bu servisle verir.

## 5. Ekranlar

### Profil, kendi (SCR-018)

- **Ölçü ve hizalama:** Kimlik sırası: 72 dp avatar solda, kimlik bloğu 12 dp sağında ve üstten hizalı. Hakkında yazısı kimlik alanının 16 dp altında. Kendi profilinde menü satırında sol simge ve etiket, varsa değer sağda; bölümler arası 16 dp ve satır ayırıcısı 1 dp. Başkasının profilinde değerlendirme satırında yıldız, yorum ve imza solda, varsa menü sağ üstte.

- **Yerleşim:** Üst çubuk "Profil" ve zil · CMP-AVATAR (72 × 72), yanında ad (`text.title`), "Bilgisayar Mühendisliği, 3. sınıf", üniversite ve "★ 4,7 (9)" · hakkında yazısı (varsa) · ikincil [Profili düzenle] (SCR-019) · menü satırları · alt menü.
- **Menü satırı:** en az 50 birim yükseklik, üstte `color.divider` çizgi; solda `color.primary` simge, ad, sağda `color.text-secondary` bilgi ve sağ ok.

| Bölüm | Satır | Sağdaki bilgi | Açtığı ekran | Kim görür |
|---|---|---|---|---|
| başlıksız | Kredi hareketleri | "240 kredi" | SCR-020 | herkes |
| | İlanlarım | yok | SCR-009 | herkes |
| | Favoriler | yok | SCR-010 | herkes |
| | Değerlendirmelerim | değerlendirme sayısı | kendi profilinin başkalarına görünen hâli | herkes |
| | Engellenenler | yok | SCR-021 | herkes |
| Moderasyon | Şikâyetler ve itirazlar | "4 açık" (SCR-023'teki iki sekmenin toplamı; 0 ise yazılmaz) | SCR-023 | ROLE-MODERATOR, ROLE-ADMIN |
| | Kullanıcılar | yok | SCR-027 | ROLE-MODERATOR, ROLE-ADMIN |
| Yönetim | Ekonomi ayarları | yok | SCR-025 | ROLE-ADMIN |
| | İstatistikler | yok | SCR-026 | ROLE-ADMIN |
| en altta, ayrı | Çıkış yap (sağ ok yok) | yok | SCR-001 | herkes |

- **Davranış:** [Çıkış yap] onay sormaz. Hiç değerlendirme yoksa yıldızın yerinde "Henüz değerlendirme yok" yazar.

- **Sınıf:** `ProfileScreen` (5. sekme) · **Erişim:** oturum açmış herkes.
- Bu promptta yazılan satırlar: Kredi hareketleri, Değerlendirmelerim, Ekonomi ayarları ("Yönetim" başlığı altında, yalnız admin) ve Çıkış yap. Diğer satırları, açtıkları ekranı yazan promptlar tablodaki sıralarına ekler: İlanlarım (P-09), Favoriler (P-18), Engellenenler (P-16), Şikâyetler ve itirazlar (P-14), Kullanıcılar (P-15), İstatistikler (P-17). Satırı olmayan bölümün başlığı görünmez. Zil P-13'te eklenir.
- Bilgiler `AppState`'ten gelir; ekran açılınca ve geri dönülünce profil ve bakiye yenilenir. Hata olursa eski bilgiler kalır ve mesaj gösterilir.

### Profil, başkasının (SCR-018)

- **Ölçü ve hizalama:** SCR-018 ortak ölçüleri ve bu görünümün aşağıdaki öğe dizilişi uygulanır.

- **Yerleşim:** Üst çubuk "Profil", sağda üç nokta · kimlik bölümü ve hakkında yazısı, kendi profildeki gibi · "Değerlendirmeler (12)" başlığı ve liste. E-posta ve bakiye görünmez.
- **Değerlendirme:** beş yıldız (dolular `color.primary`), yorum (varsa), "Elif Aydın · Bugün" (tarihte saat yazmaz; `dayText`); sağda üç nokta: Şikâyet et (kullanıcının kendi yazdığı değerlendirmede görünmez). En yeni üstte, 20'şer yüklenir.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır. Kullanıcı kendi profilini "Değerlendirmelerim"den ya da değerlendirme bildiriminden açtıysa bu menü görünmez; değerlendirmelerdeki Şikâyet et kalır.
- **Engelleme onayı:** "Bu kişi engellensin mi? Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren işleriniz devam eder." · [Engelle]. Engeli kaldırmak onay sormaz.
- **Boş:** "Henüz değerlendirme yok."
- **Mesajlar:** "Kişi engellendi." · "Engel kaldırıldı."

- **Sınıf:** `UserProfileScreen(userId)` · **Erişim:** oturum açmış herkes · **Giriş noktaları:** Değerlendirmelerim, İlan detayında ilan sahibi, Rezervasyon detayında karşı taraf, Sohbette üst çubuktaki ad, değerlendirme bildirimi, İncelemede kullanıcı kartı ve Engellenenler satırı.
- Üst çubuktaki üç nokta menüsünü P-14 (Şikâyet et) ve P-16 (Engelle) ekler; değerlendirme satırındaki üç nokta P-14'tedir. Bu promptta ikisi de yoktur.
- **Durumlar:** kimlik bölümü yüklenemezse UX-001 hata görünümü. Değerlendirme yoksa kimlik bölümünün altında yıldız simgesi ve boş metni görünür.
- Puan satırı: hiç değerlendirme yoksa "Henüz değerlendirme yok". Değerlendiren adına dokununca bir şey açılmaz.

### Profili düzenle (SCR-019)

- **Ölçü ve hizalama:** Fotoğraf kutusu 72 dp ve işlem bağlantıları 12 dp sağında. Ardından 14 dp aralıklı bir sütunda düzenlenebilir alanlar, salt okunur hesap bilgileri ve geniş Kaydet düğmesi. Hakkında kutusu en az 96 dp ve sayaç sağ altındadır.

- **Yerleşim:** Üst çubuk "Profili düzenle" · CMP-AVATAR (72 × 72), yanında kamera simgeli "Fotoğraf seç" bağlantısı, altında "JPG ya da PNG, en çok 2 MB" · Ad soyad · Bölüm (seçim) · Sınıf (seçim) · Hakkında, 0/300 · ikincil metinle e-posta, üniversite ve "E-posta ve üniversite değiştirilemez." · [Kaydet].
- **Davranış:** Fotoğraf varsa ayrıca "Fotoğrafı kaldır" bağlantısı görünür. Bölümler SCR-002'deki gibi sıralanır.
- **Hatalar:** "Ad soyad 2–60 karakter olmalı." · "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli."
- **Mesaj:** "Profilin güncellendi."

- **Sınıf:** `EditProfileScreen` · **Erişim:** yalnız kendi profili.

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| "Fotoğraf seç" | — | `pickImage` | yeni fotoğraf önizlenir | `invalid_file`: fotoğrafın altında "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli." · `read_failed`: UX-007, beklenmeyen hata |
| "Fotoğrafı kaldır" | fotoğraf var | — | baş harfler görünür | — |
| [Kaydet] | ad 2–60 karakter | fotoğraf adımları, ardından profil güncelleme | SCR-018'e döner, mesaj "Profilin güncellendi." | UX-007; form korunur |

Alan adları: "Ad soyad", "Bölüm", "Sınıf", "Hakkında". Sınıf seçenekleri kayıttakiyle aynıdır. Bölümler ada göre sıralanır, "Diğer" en sondadır. Değişiklik yokken de [Kaydet] etkindir.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-018 | Elif 240 kredi, öğrenci görünümü; ayrı aynı profil moderatör ve admin. Selin profili 4,8 ve 12 değerlendirme; ilk yorum “İntegrali açık anlattı.” |
| SCR-019 | Elif, avatar baş harfleri, “Java ve veri yapılarında yardımcı olabilirim.”; ayrı yanlış fotoğraf türü hatası |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-016] Profil düzenleme (FR-007'deki alanlar) | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-018] Profil görme | ✓ | ✓ | ✓ |
| [SEC-019] Değerlendirme okuma | ✓ | ✓ | ✓ |

- **Profil (backend):** P-04'teki politika ve sütun izinleri; bölüm kuralı trigger'da.
- **Dosyalar (backend, `storage.objects` politikaları, yalnız `avatars` kovası):** okuma: `authenticated` ve `private.is_active()`; ekleme ve silme: ayrıca yolun ilk klasörü kullanıcının kendi kimliği. Güncelleme izni yoktur. Boyut ve tür sınırı kovadadır.
- **Yetkisiz deneme:** istek reddedilir; ekranlarda böyle bir düğme yoktur.

## 7. Backend iletişimi

`ProfileService` (`lib/services/profile_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetchProfile(userId)` | `profiles` + `universities(name)` + `departments(name)` | — |
| `updateProfile(...)` | `profiles` güncelleme, kendi satırı; ad ve hakkında yazısı kırpılır, boş hakkında yazısı `null` | — |
| `fetchReviews(userId, offset)` | `reviews`, `reviewee_id = userId`, `removed_at` boş; yazanın adı | `created_at` azalan, 20'şer |

`PhotoService` (`lib/services/photo_service.dart`): `pick()`, `upload(bytes, mimeType)` → yol, `load(path)`, `remove(path)`. Storage hataları `guard()` ile çevrilir. `onStorageAccessDenied` olarak P-05’teki `AuthService.checkSession()` çağrısı beklenir; 401 veya 403 gelmeden bu geri çağrı çalıştırılmaz. Askı saptanırsa `guard()` oturumu kapatır. Hesap etkinse fotoğraf yükleme hatası UX-007'ye, görüntüleme hatası baş harflere döner. Askı reddinden sonra önbellekteki fotoğraflar oturum yeniden açılana kadar gösterilmez.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter` (Storage dahil). Fotoğraf seçici paketi eklenmez; Java kodu yazılır.
- Kotlin kullanılmaz. `AndroidManifest.xml`'e depolama izni eklenmez.
- Migration dosyası: `20261228000300_profiles.sql` (kova, politikalar, trigger).

## 9. Kapsam dışı

- E-posta ya da üniversite değiştirme, hesap silme, fotoğraf kırpma ve döndürme, kamerayla çekme.
- Değerlendirme yazma (P-10), puanın hesaplanması (P-08), şikâyet (P-14), engelleme (P-16).

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/profile/profile_screen_test.dart`, `frontend/test/screens/profile/user_profile_screen_test.dart`, `frontend/test/screens/profile/edit_profile_screen_test.dart`.

- `supabase/migrations/20261228000300_profiles.sql`, `supabase/tests/050_profiles.sql`
- `android/app/src/main/java/com/kampusmentor/app/MainActivity.java`
- `lib/models/review.dart`; `lib/services/profile_service.dart`, `photo_service.dart`; `lib/screens/profile/` (3 dosya); güncellenmiş `home_shell.dart`, `app_services.dart`
- Testler: `test/screens/profile/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-007 AC1] Kullanıcı bölümünü ve sınıfını değiştirince profilinde yeni bilgiler görünür. | widget testi, elle |
| 2 | [FR-007 AC2] Kullanıcının üniversitesini, puan ortalamasını, serisini ya da hesap durumunu doğrudan güncelleme denemesi reddedilir. | pgTAP |
| 3 | [FR-007 AC3] Başkasının profilini güncelleme denemesi reddedilir. | pgTAP |
| 4 | [FR-007 AC4] 2,1 MB'lık ya da GIF türünde bir fotoğraf yüklenemez. | elle; kova sınırı pgTAP |
| 5 | [T23] ROLE-STUDENT: Kendi puan ortalamasını günceller → reddedilir | pgTAP |
| 6 | Başka üniversitenin bölümüne geçme denemesi `invalid_input` ile reddedilir | pgTAP |
| 7 | Kullanıcı başkasının klasörüne dosya yükleyemez; askıdaki kullanıcı dosya okuyamaz | pgTAP |
| 8 | [FR-004 AC2] Çıkış yapan kullanıcı uygulamayı yeniden açtığında oturumu kapalıdır. | elle |
| 9 | Öğrenci profilinde "Yönetim" başlığı görünmez; admin görür | widget testi |
| 10 | Değerlendirmesi olmayan kullanıcıda "Henüz değerlendirme yok" yazar | widget testi |
| 11 | [SEC-101] Fotoğraf isteği yetki nedeniyle reddedildikten sonra hesap denetimi `account_suspended` döndürürse SCR-001 askı metniyle açılır. Hesap etkinse fotoğraf yükleme hatası oturumu kapatmaz. | widget testi, elle |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-014, D-015 | Bildirimden açılan kendi profili, değerlendirme tarihinin saatsiz yazılması |
| 3 | 2026-12-23 | D-024 | Kendi yazdığı değerlendirmede ve açık kayıt yokken görünmeyen bilgiler |
| 4 | 2026-12-25 | — | Modül kimliği |
| 5 | 2026-12-25 | D-27 | Storage yetki reddinden sonra askı denetimi |
| 6 | 2026-12-25 | — | Profil giriş noktaları geçerli ekran sözleşmesiyle tanımlandı |
| 7 | 2026-12-26 | D-033, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
