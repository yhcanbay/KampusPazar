---
id: P-05
baslik: Kayıt, giriş, şifre ve test hesapları
durum: aktif
rev: 7
kod_rev: 7
son_karar: D-124
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@81
  - docs/06-authentication-authorization.md@9
  - docs/modules/auth.md@6
kapsar: [MOD-AUTH, FR-001, FR-002, FR-003, FR-004, FR-005, SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SEC-017, SEC-101, SEC-102, ARCH-013]
onkosul: [P-02, P-04]
cikti_dosyalari:
  - frontend/lib/app.dart
  - frontend/lib/main.dart
  - frontend/lib/models/department.dart
  - frontend/lib/models/profile.dart
  - frontend/lib/models/university.dart
  - frontend/lib/screens/auth/forgot_password_screen.dart
  - frontend/lib/screens/auth/login_screen.dart
  - frontend/lib/screens/auth/new_password_screen.dart
  - frontend/lib/screens/auth/register_screen.dart
  - frontend/lib/screens/auth/verify_email_screen.dart
  - frontend/lib/services/app_exception.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/auth_service.dart
  - frontend/lib/services/auth_session_storage.dart
  - frontend/lib/services/supabase_call.dart
  - frontend/lib/state/app_state.dart
  - frontend/lib/widgets/app_input.dart
  - frontend/lib/widgets/app_message.dart
  - frontend/lib/widgets/app_select.dart
  - frontend/lib/widgets/format.dart
  - frontend/lib/widgets/resend_button.dart
  - frontend/lib/widgets/text_link.dart
  - frontend/lib/widgets/text_validation.dart
  - frontend/test/screens/auth/forgot_password_screen_test.dart
  - frontend/test/screens/auth/login_screen_test.dart
  - frontend/test/screens/auth/new_password_screen_test.dart
  - frontend/test/screens/auth/register_screen_test.dart
  - frontend/test/screens/auth/verify_email_screen_test.dart
  - frontend/test/screens/home/home_shell_test.dart
  - frontend/test/services/auth_service_test.dart
  - frontend/test/services/auth_session_storage_test.dart
  - frontend/test/services/supabase_call_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_auth_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/widgets/format_test.dart
  - frontend/test/widgets/text_validation_test.dart
  - supabase/config.toml
  - supabase/migrations/20261228000100_auth.sql
  - supabase/templates/confirmation.html
  - supabase/templates/recovery.html
  - supabase/tests/030_auth.sql
  - tool/.env.example
  - tool/create_accounts.dart
---

# P-05 — Kayıt, giriş, şifre ve test hesapları

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Okul e-postasıyla kayıt, 6 haneli kodla doğrulama, giriş, oturumun korunması ve şifre sıfırlamayı uçtan uca yaz: `auth.users` trigger'ı, `AuthService`, `AppState`'in oturum bölümü, beş ekran, e-posta şablonları ve test hesaplarını ekleyen kurulum betiği. P-02'deki bileşenler ile P-04'teki yetki kuralları hazır kabul edilir.

## 2. Bağlam

**[MOD-AUTH]** Uygulamaya yalnız doğrulanmış okul e-postası olan öğrenciler girer. Oturum yoksa uygulama giriş ekranıyla, oturum varsa beş sekmeli kabukla başlar.

- **Kayıt akışı:** Kayıt (SCR-002) → kod e-postayla gelir → E-postanı doğrula (SCR-003) → son formdaki bilgiler hesaba yazılır → oturum açılır → kabuk, Defter sekmesi.
- **Giriş akışı:** Giriş (SCR-001) → hesap doğrulanmamışsa SCR-003, askıdaysa SCR-001'de askı metni, değilse kabuk.
- **Şifre akışı:** SCR-001 → Şifremi unuttum (SCR-004) → Yeni şifre (SCR-005) → SCR-001.

## 3. Veri modeli

Alanlar P-03'tedir. Bu prompt şunları kullanır: `universities`, `departments` (okuma, oturumsuz), `profiles`, `user_roles`, `wallets` (trigger ekler; uygulama okur).

Kayıt isteğinin `data` alanında gönderilen bilgiler (`auth.users.raw_user_meta_data`):

| Anahtar | Tür | Kural |
|---|---|---|
| `full_name` | metin | 2–60 karakter |
| `university_id` | uuid | etkin bir üniversite |
| `department_id` | uuid | o üniversitenin bölümü |
| `class_year` | tam sayı | 1–6 |

**Dart sınıfları** (`lib/models/`): `University(id, name, emailDomain)`, `Department(id, name)`, `Profile(id, fullName, university, department, classYear, bio, avatarUrl, ratingAvg, ratingCount, currentStreak, lastPlayDate, signupBonusGiven)`.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `University` | `frontend/lib/models/university.dart` | `String id, name, emailDomain` |
| `Department` | `frontend/lib/models/department.dart` | `String id, name` |
| `Profile` | `frontend/lib/models/profile.dart` | `String id, fullName`; `University university`; `Department department`; `int classYear, ratingCount, currentStreak`; `String? bio, avatarUrl, lastPlayDate`; `double ratingAvg`; `bool signupBonusGiven` |

## 4. İş kuralları

### [FR-001] Okul e-postasıyla kayıt

Öğrenci ad soyad, e-posta, şifre, üniversite, bölüm ve sınıf bilgileriyle kaydolur.

- E-posta, seçilen üniversitenin alan adıyla biter: `@` + `email_domain` (ör. `@ogr.ornekuni.edu.tr`).
- Şifre en az 8 karakterdir; en az bir harf ve bir rakam içerir. Kural Supabase Auth tarafında da zorlanır.
- Pasif üniversite (`is_active = false`) ile kayıt yapılamaz.
- Bölüm, seçilen üniversitenin bölümlerinden biridir.
- Kayıtta `student` rolü otomatik atanır ve bakiyesi 0 olan bir cüzdan oluşturulur.
- Doğrulanmış hesabı olan bir e-postayla yeniden kayıt olunamaz; kullanıcıya bu söylenir ve e-posta gönderilmez.
- Doğrulanmamış bir e-postayla yeniden kayıt olunabilir. Kod kabul edilince hesabın şifresi, ad soyadı, bölümü ve sınıfı, kodun yazıldığı telefonda son gönderilen kayıt formundaki gibi olur; önceki formun şifresiyle giriş yapılamaz. Supabase bu durumda ilk formu saklar ve ikincisini hata vermeden yok sayar; bilgileri uygulama yazar.

### [FR-002] E-posta uzantısı backend'de de kontrol edilir

Uzantı kontrolü istemcide yapılır ve ayrıca Supabase Auth tarafında zorlanır.

- Backend kontrolünü `auth.users` tablosundaki trigger yapar. Trigger e-posta uzantısını, üniversitenin aktif olduğunu ve bölümün o üniversiteye ait olduğunu denetler; profili, `student` rolünü ve cüzdanı da aynı işlemde oluşturur.
- Kurallardan biri tutmazsa hesap hiç oluşmaz.

### [FR-003] E-posta doğrulaması zorunlu

E-postasını doğrulamamış hesap giriş yapamaz. Hesap, e-postayla gelen 6 haneli kod uygulamaya yazılarak doğrulanır.

- Kod 1 saat geçerlidir. Doğru kod girilince hesap doğrulanır ve oturum açılır; ayrıca giriş yapılmaz.
- Doğrulanmamış hesapla giriş denendiğinde "E-postanı doğrula" ekranı açılır; ekranda "Tekrar gönder" seçeneği vardır.
- "Tekrar gönder" yeni bir kod gönderir ve her kullanımdan sonra 60 saniye pasif kalır.
- Son koddan sonra 60 saniye geçmeden yeniden kayıt olunur ya da kod istenirse e-posta gönderilmez; kullanıcıya biraz beklemesi söylenir. Son gönderilen kod geçerli kalır.
- E-postanın konusu: "KampüsMentör doğrulama kodun". Metni: "KampüsMentör hesabını doğrulamak için kodun: 123456. Kod 1 saat geçerlidir. Bu isteği sen yapmadıysan bu e-postayı dikkate alma."

### [FR-004] Giriş, çıkış ve oturum

Kullanıcı e-posta ve şifreyle giriş yapar; oturumu cihazda korunur; çıkış yapabilir.

- Oturumun süre sınırı yoktur; kullanıcı çıkış yapana, askıya alınana (FR-074) ya da oturum sunucuda geçersiz olana kadar açık kalır.
- Oturum sunucuda geçersiz olursa (ör. şifre başka bir telefonda değiştirilince) giriş ekranı açılır ve nedeni yazar. Bağlantı hatası oturumu kapatmaz.

### [FR-005] Şifremi unuttum

Kullanıcı e-postasına gelen 6 haneli kodla yeni şifre belirler.

- Kod 1 saat geçerlidir. Kullanıcı kodu ve yeni şifresini aynı ekranda yazar.
- Yeni şifre FR-001'deki şifre kuralına uyar ve eskisinden farklıdır.
- E-postanın hesabı olup olmadığı kullanıcıya söylenmez. Kod sık istendiği için gönderilemezse de ekran, kod gönderilmiş gibi davranır.
- Kodun doğrulanmasıyla açılan şifre sıfırlama oturumu Yeni şifre ekranına özeldir. Bu oturum cihazda kalıcı saklanmaz. Şifre kaydedilmeden uygulama yeniden açılırsa giriş ekranı açılır. Uygulamanın normal giriş oturumu korunur.
- E-postanın konusu: "KampüsMentör şifre kodun". Metni: "Yeni şifre belirlemek için kodun: 123456. Kod 1 saat geçerlidir. Bu isteği sen yapmadıysan bu e-postayı dikkate alma."

**Kayıt trigger'ı:** `private.handle_new_user()`, `auth.users` tablosunda `after insert`. E-postanın `@`'ten sonrası (küçük harfle) üniversitenin `email_domain` değerine eşit değilse, üniversite etkin değilse, bölüm o üniversiteden değilse ya da alan kurallarından biri tutmuyorsa `raise exception 'invalid_input'`; böylece hesap hiç oluşmaz. Kurallar tutarsa `profiles`, `student` rolü ve bakiyesi 0 olan `wallets` satırını aynı işlemde ekler.

**Oturumun açılması** (`AppState.openSession()`; girişten, doğrulamadan ve uygulama açılışında kayıtlı oturum varsa çağrılır):

Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir. `AuthService.checkSession()`, P-04'teki `check_session` RPC'sini `guard()` üzerinden çağırır. `AppState` uygulama öne gelince oturum açıksa aynı denetimi yapar. Veriye erişen servisler, SEC-101 gerektirdiğinde bu ortak çağrıyı kullanır.

1. Profil (üniversite ve bölüm adıyla) ve rol kodları okunur. Bu ilk istek askıdaki hesapta `account_suspended` ile reddedilir: oturum kapatılır ve SCR-001 askı metniyle açılır; başka hiçbir ekran görünmez.
2. Okuma bağlantı yüzünden olmazsa oturum kapatılmaz; hata görünümü ve "Tekrar dene" gösterilir.
3. Başarılıysa durum `signedIn` olur ve kabuk Defter sekmesiyle açılır.

**Oturumun sunucuda geçersiz olması.** `AppState`, Supabase'in `onAuthStateChange` akışını dinler. Oturumu yenileyemeyen SDK yerel oturumu siler ve `signOutReason` değeri `userInitiated` olmayan bir `signedOut` olayı yayar. Bu olayda bütün alanlar başlangıç değerine döner, `loginNotice` "Oturumun kapandı. Yeniden giriş yap." olur ve SCR-001 açılır; başka hiçbir ekran görünmez. Uygulama açılırken kayıtlı oturum yenilenemezse de aynısı olur. Uygulamanın kendi çağırdığı `signOut()` bu metni göstermez. Geçici oturum süresince (SCR-005'in altında tanımlıdır) bu olay işlenmez.

`AppState`'e eklenenler: `SessionStatus status` (`loading`, `signedOut`, `signedIn`, `failed`), `Profile? profile`, `Set<String> roles`, `bool get isAdmin`, `bool get isStaff`, `String? loginNotice`, `openSession()`, `signOut()`, `refreshProfile()`. `signOut()` Supabase oturumunu kapatır ve bütün alanları başlangıç değerine döndürür.

**E-posta gönderimi.** Kodlar proje için açılan Gmail hesabından gider. Uygulama şifresi yalnız Supabase paneline girilir. `supabase/config.toml` yerel ortam için, panel bulut projesi için aynı değerlerle ayarlanır:

| Ayar | `config.toml` | Değer |
|---|---|---|
| E-posta doğrulaması zorunlu | `[auth.email] enable_confirmations` | `true` |
| Kod uzunluğu ve süresi | `[auth.email] otp_length`, `otp_expiry` | 6, 3600 saniye |
| İki kod arasındaki süre | `[auth.email] max_frequency` | `"1m"` |
| Şifre kuralı | `[auth] minimum_password_length`, `password_requirements` | 8, `"letters_digits"` |
| Doğrulama e-postası | `[auth.email.template.confirmation] subject`, `content_path` | FR-003'teki konu ve metin |
| Şifre e-postası | `[auth.email.template.recovery] subject`, `content_path` | FR-005'teki konu ve metin |

Şablonlar `supabase/templates/confirmation.html` ve `supabase/templates/recovery.html` dosyalarıdır; düz metin tek paragraftır, kodun yerinde `{{ .Token }}` bulunur, bağlantı içermez. Yerelde e-postalar Supabase'in yerel posta kutusuna düşer, Gmail kullanılmaz.

**Kurulum betiği:** `tool/create_accounts.dart`; yalnız Dart'ın kendi kütüphaneleriyle (`dart:io`, `dart:convert`) yazılır, depo kökünden `dart tool/create_accounts.dart` ile çalışır.

| E-posta | Ad soyad | Bölüm, sınıf | Roller |
|---|---|---|---|
| `admin@ogr.ornekuni.edu.tr` | Deniz Arslan | Bilgisayar Mühendisliği, 4. sınıf | `student`, `admin` |
| `moderator@ogr.ornekuni.edu.tr` | Can Demir | Fizik, 2. sınıf | `student`, `moderator` |
| `selin@ogr.ornekuni.edu.tr` | Selin Koç | Matematik, 4. sınıf | `student` |
| `kerem@ogr.ornekuni.edu.tr` | Kerem Tunç | Matematik, 2. sınıf | `student` |

- Hepsi Örnek Üniversitesi'ndedir; gerçek posta kutusu gerekmez.
- `tool/.env` dosyasını okur: `SUPABASE_URL`, `SUPABASE_SECRET_KEY`, `ADMIN_PASSWORD`, `MODERATOR_PASSWORD`, `SELIN_PASSWORD`, `KEREM_PASSWORD`. Eksik olan varsa hangisi olduğunu yazar ve durur. Dosya depoya girmez; örneği `tool/.env.example` boş değerlerle depoya girer.
- Hesabı `POST /auth/v1/admin/users` ile, `email_confirm: true` ve yukarıdaki kayıt bilgileriyle açar; profil, `student` rolü ve cüzdan trigger'la oluşur. `admin` ve `moderator` rollerini `user_roles` tablosuna REST ile ekler.
- Gizli anahtar yalnız `apikey` başlığıyla gönderilir. Anahtar ve şifreler ekrana yazılmaz.
- Yeniden çalıştırılınca var olan hesabı ikinci kez eklemez, eksik rolü tamamlar; sonunda her hesap için "eklendi" ya da "zaten var" yazar.

## 5. Ekranlar

Bu ekranlar oturum istemez. Hepsi `PageScaffold` ile kurulur; içerik klavye açılınca kayar. Formlarda gönderme sürerken ana düğme yükleniyor durumundadır ve alanlar değiştirilemez.

### Giriş (SCR-001)

- **Ölçü ve hizalama:** Üst ve alt çubuk yok. Güvenli alanın üstünden 120 dp sonra sol hizalı başlık başlar. Başlık ve altındaki açıklama arasında 6 dp, açıklama ile ilk alan arasında 34 dp bırak. Alanlar arasında 16 dp, şifrenin altında sağdaki bağlantıya 12 dp bırak. Ana düğme içerik genişliğini doldurur, kayıt bağlantılı son satır ortalanır ve düğmenin 24 dp altındadır. Klavye açılınca içerik kayar.

- **Yerleşim:** "KampüsMentör" yazısı (`text.display`) · "Yardım et, kredi kazan. Kredinle yardım al." · Okul e-postası · Şifre (göz simgesiyle gösterilir) · sağda "Şifremi unuttum" bağlantısı · [Giriş yap] · "Hesabın yok mu? Kayıt ol". Üst çubuk yoktur.
- **Hatalar:** "E-posta ya da şifre yanlış." · "Hesabın askıya alındı. Giriş yapamazsın." · "Oturumun kapandı. Yeniden giriş yap."
- **Davranış:** Doğrulanmamış hesapla girişte SCR-003 açılır. Hesap ilk kez oturum açınca Defter ekranında mesaj: "Hoş geldin! 50 kredi hesabına yüklendi." Tutar `signup_bonus` ayarından gelir; 0 ise mesaj gösterilmez.

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Giriş yap] | iki alan da dolu; boşsa altında "Bu alanı doldur." | `signInWithPassword` → `openSession()` | kabuk açılır | yanlış bilgi: şifre alanının altında "E-posta ya da şifre yanlış." · doğrulanmamış: SCR-003 · askıda: düğmenin üstünde, hata simgesiyle "Hesabın askıya alındı. Giriş yapamazsın." · diğer: UX-007 |
| "Şifremi unuttum" | — | — | SCR-004; e-posta alanındaki değer taşınır | — |
| "Kayıt ol" | — | — | SCR-002 | — |

Açık oturum askı yüzünden kapandıysa ekran aynı askı metniyle, sunucuda geçersiz olduğu için kapandıysa "Oturumun kapandı. Yeniden giriş yap." metniyle açılır. İkisi de düğmenin üstünde, hata simgesiyle gösterilir ve yeni giriş denemesinde kalkar.

### Kayıt (SCR-002)

- **Ölçü ve hizalama:** Üst çubuğun altında form tek sütundur. Alan grupları arasında 14 dp, alan altı açıklama ile sonraki grup arasında 14 dp bulunur. Kayıt düğmesi tam içerik genişliğinde, giriş bağlantılı satır düğmenin 16 dp altında ve ortalıdır. Uzayan açıklama veya alan hatası formu aşağı doğru genişletir.

- **Yerleşim:** Üst çubuk "Kayıt ol" · Ad soyad · Üniversite (seçim) · Okul e-postası · Bölüm (seçim) · Sınıf (seçim) · Şifre (göz simgesi; altında "En az 8 karakter; en az bir harf ve bir rakam.") · [Kayıt ol] · "Zaten hesabın var mı? Giriş yap".
- **Davranış:** Üniversite seçilmeden Bölüm pasiftir. Bölümler ada göre sıralanır, "Diğer" en sondadır. Sınıf seçenekleri: "1. sınıf", "2. sınıf", "3. sınıf", "4. sınıf", "5. sınıf", "Yüksek lisans / diğer". Şifre bir kez yazılır.
- **Hatalar:** "Bu alanı doldur." · "Ad soyad 2–60 karakter olmalı." · "E-postan @ogr.ornekuni.edu.tr ile bitmeli." (seçilen üniversitenin alan adıyla) · "Bu e-postayla bir hesap var. Giriş yap." ("Giriş yap" SCR-001'i açar) · "Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam içermeli." · mesaj: "Çok sık denedin. Biraz bekleyip tekrar dene."

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| ekran açılışı | — | `is_active` üniversiteler ada göre | Üniversite listesi dolar | UX-001 hata görünümü |
| Üniversite seçimi | — | o üniversitenin bölümleri | Bölüm etkinleşir; önceki bölüm seçimi silinir | mesaj: UX-007 |
| [Kayıt ol] | bütün alan kuralları | `signUp(email, password, data)` | SCR-003; e-posta ve form bilgileri (şifre, ad soyad, bölüm, sınıf) taşınır | var olan hesap: e-posta alanının altında "Bu e-postayla bir hesap var. Giriş yap." · sık istek: mesaj "Çok sık denedin. Biraz bekleyip tekrar dene." · diğer: UX-007; form korunur |

Alan adları sırasıyla: "Ad soyad", "Üniversite", "Okul e-postası", "Bölüm", "Sınıf", "Şifre". Supabase, doğrulanmış hesabı olan e-postada hata yerine `identities` listesi boş bir kullanıcı döndürür; bu durum "hesap var" sayılır.

### E-postanı doğrula (SCR-003)

- **Ölçü ve hizalama:** Üst çubuk altında zarf, başlık ve açıklama ortalanır. Bu grup güvenli gövdenin üstünden 110 dp sonra başlar. 14 dp dikey aralıkla devam eder. Kod alanı ve iki düğme tam içerik genişliğindedir. Yardım metni ortalıdır. İçerik klavye açıkken kayar.

- **Yerleşim:** Üst çubuk "KampüsMentör" · ortada zarf simgesi · "E-postanı doğrula" (`text.title`) · "**{e-posta}** adresine 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · [Doğrula] · ikincil [Tekrar gönder] · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Doğru kodla oturum açılır ve Defter (SCR-028) gelir. Kayıttan gelindiyse Defter'den önce son formdaki bilgiler hesaba yazılır. Bilgiler yazılamazsa kod yeniden istenmez; [Doğrula] yalnız yazmayı yineler. Yazma bitmeden ekrandan çıkılır ya da uygulama kapanırsa giriş ekranı açılır.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş." · mesaj: "Çok sık denedin. Biraz bekleyip tekrar dene."
- **Yeniden gönderme:** [Tekrar gönder] sonrası mesaj: "Yeni kod gönderildi." Düğme 60 saniye pasif kalır ve geri sayar: "Tekrar gönder (45)".

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Doğrula] | kod 6 rakam | kayıttan gelindiyse `verifyOTP(type: signup)` → `applySignupForm()` → `openSession()`; girişten gelindiyse `verifyOTP(type: signup)` → `openSession()` | kabuk açılır; geri tuşu bu ekrana dönmez | kod: "Kod yanlış ya da süresi dolmuş." · bilgiler yazılamadı: UX-007 |
| [Tekrar gönder] | geri sayım bitmiş | `resend(type: signup)` | mesaj; 60 saniye geri sayım | sık istek: mesaj "Çok sık denedin. Biraz bekleyip tekrar dene." · diğer: UX-007; ikisinde de geri sayım başlamaz |

Kayıttan gelindiyse geri sayım ekran açılınca başlar (kod az önce gönderilmiştir); girişten gelindiyse düğme hemen kullanılabilir.

- Form bilgileri yalnız bellekte taşınır; cihaza yazılmaz. Girişten gelindiyse taşınan form yoktur ve `applySignupForm()` çağrılmaz.
- Kod kabul edilip bilgiler yazılamazsa ekran bunu hatırlar: kod alanı ve [Tekrar gönder] kapanır, sonraki [Doğrula] yalnız `applySignupForm()` çağırır.
- Kayıttan gelindiyse kod, SCR-005'in altında tanımlanan geçici oturumla doğrulanır. Bilgiler yazılınca oturum kalıcı olur. Yazılmadan ekrandan çıkılırsa oturum kapatılır.

### Şifremi unuttum (SCR-004)

- **Ölçü ve hizalama:** Üst çubuğun altında açıklama, giriş alanı ve tam genişlikte ana düğme sol hizalı tek sütundur. Gruplar arası 16 dp bırakılır.

- **Yerleşim:** Üst çubuk "Şifremi unuttum" · "Okul e-postanı yaz. Yeni şifre belirlemen için sana 6 haneli bir kod gönderelim." · Okul e-postası · [Kod gönder].
- **Davranış:** Gönderince SCR-005 açılır. Hesabın var olup olmadığı söylenmez; kod sık istendiği için gönderilemezse de SCR-005 açılır.

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Kod gönder] | alan dolu; boşsa "Bu alanı doldur." | `resetPasswordForEmail` | SCR-005, e-posta taşınır; hesap yoksa ya da kod sık istendiği için gönderilemezse de aynıdır | yalnız UX-007 |

### Yeni şifre (SCR-005)

- **Ölçü ve hizalama:** Üst çubuğun altında açıklama, kod, şifre, kural ve eylemler tek sütunda. Gruplar arasında 16 dp bulunur. Şifre kuralı alanın 4 dp altındadır. Kaydet ve Tekrar gönder içerik genişliğini doldurur.

- **Yerleşim:** Üst çubuk "Yeni şifre" · "**{e-posta}** adresiyle bir hesap varsa 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · Yeni şifren (göz simgesi; altında şifre kuralı) · [Kaydet] · ikincil [Tekrar gönder] (SCR-003'teki gibi) · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Kaydedince SCR-001 açılır, mesaj: "Şifren değişti." Kod kabul edilip şifre kaydedilemezse kod yeniden istenmez. [Tekrar gönder], kod sık istendiği için gönderilemezse de gönderilmiş gibi davranır.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş." · SCR-002'deki şifre hatası · "Yeni şifren eskisinden farklı olmalı."

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| [Kaydet] | kod 6 rakam, şifre kurala uygun | `verifyOTP(type: recovery)` → `updateUser(password)` → `signOut()` | SCR-001 ve mesaj | kod: "Kod yanlış ya da süresi dolmuş." · eskisiyle aynı: "Yeni şifren eskisinden farklı olmalı." · diğer: UX-007 |
| [Tekrar gönder] | geri sayım bitmiş | `resetPasswordForEmail` | SCR-003'teki gibi; geri sayım ekran açılınca başlar | UX-007 |

- Kod kabul edilip şifre kaydedilemezse ekran bunu hatırlar: kod alanı kapanır, sonraki [Kaydet] yalnız `updateUser` çağırır.
- Kod kabul edilince Supabase bir oturum açar; bu oturum uygulamanın kabuğunu açmaz. Şifre kaydedilmeden ekrandan çıkılırsa oturum kapatılır.
- **Geçici oturum.** `verifyReset` çağrısından ve kayıttan gelinen `verifySignup` çağrısından önce uygulama geçici oturumu başlatır. Geçici oturum süresince Supabase oturum saklayıcısının `persistSession` yazması engellenir ve oturum yalnız bellekte kullanılır. `lib/services/auth_session_storage.dart` içinde SDK'nın `LocalStorage` arayüzünü saran bir sınıf kullan ve `Supabase.initialize` çağrısının `FlutterAuthClientOptions.localStorage` seçeneği üzerinden bağla. Olağan durumda SDK'nın `SharedPreferencesLocalStorage` uygulamasına delege et. Geri dönüşte depolanmış geçici oturum olmadığını doğrulayan birim testi yaz. Bu modda auth olayı `openSession()` veya bonus çağrısı başlatmaz. Şifre akışında kaydetmeden sonra ve iki akışta da iptalde önce yerel oturum temizlenir, sonra geçici oturum bitirilir. Kayıt akışında `applySignupForm()` başarılı olunca bellekteki son oturum cihaza yazılır, geçici oturum bitirilir ve `openSession()` çağrılır. Girişle ve girişten gelinen doğrulamayla açılan oturumların saklanması değişmez.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-001 | alanlar boş; ikinci görüntü geçersiz giriş, üçüncü görüntü bekleyen çağrı |
| SCR-002 | Elif Aydın, Örnek Üniversitesi, Bilgisayar Mühendisliği, 3. sınıf; okul e-postası elif.aydin@ogr.ornekuni.edu.tr; gönderme öncesi |
| SCR-003 | Elif’in aynı adresi; kod boş, yeniden gönderim sayacı 45 sn; ikinci görüntü 123456 ile sahte geçersiz kod |
| SCR-004 | Elif’in aynı adresi; Kod gönder hazır, sonra aynı değerle bekleyen çağrı |
| SCR-005 | Elif’in aynı adresi; boş kod ve şifre; ikinci görüntü geçersiz kod, üçüncü görüntü bekleyen çağrı |

## 6. Yetkilendirme

| İşlem | Oturumsuz | Oturum açmış |
|---|---|---|
| Üniversite ve bölüm listesini okuma (SEC-017) | ✓ | ✓ |
| Kayıt, giriş, doğrulama, şifre sıfırlama | ✓ | gerekmez |
| Diğer bütün ekranlar (SEC-101) | ✗ | ✓, hesap `active` ise |

- **İstemci:** `app.dart`, `AppState.status` değerine göre giriş ekranını ya da kabuğu gösterir.
- **Backend (zorunlu):** e-posta uzantısı, üniversite ve bölüm kuralı trigger'da; doğrulama ve şifre kuralı Supabase Auth ayarlarında; askı `check_request()` ile her istekte.
- **[SEC-102]** Gizli anahtar, Gmail uygulama şifresi ve hesap şifreleri istemci kodunda, depoda ve README'de bulunmaz.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `fetchProfile() → Future<Profile>`; `fetchRoles() → Future<List<String>>`; `fetchUniversities() → Future<List<University>>`; `fetchDepartments(String universityId) → Future<List<Department>>`; `checkSession() → Future<void>`. Profil sorgusunda `university:universities` ve `department:departments` tekil nesnedir.

`AuthService` (`lib/services/auth_service.dart`); bütün çağrılar `guard()` ile yapılır. Aşağıdaki SDK kodlarını `onAuthError` parametresine verilen, `AuthException.code` kullanan eşleyici tanır. `identities` alanı SDK başarı sonucunda ayrıca denetlenir.

| İşlem | Çağrı | Hata eşlemesi |
|---|---|---|
| `signUp(...)` | `auth.signUp(email, password, data)` | `identities` boş ya da `user_already_exists` → `emailTaken`; `over_email_send_rate_limit` → `tooManyRequests` |
| `signIn(email, password)` | `auth.signInWithPassword` | `invalid_credentials` → `invalidCredentials`; `email_not_confirmed` → `emailNotConfirmed` |
| `verifySignup(email, code)` | `auth.verifyOTP(type: OtpType.signup)` | `otp_expired` → `invalidCode` |
| `resendSignup(email)` | `auth.resend(type: OtpType.signup)` | `over_email_send_rate_limit` → `tooManyRequests` |
| `applySignupForm({password, fullName, departmentId, classYear})` | `auth.updateUser(password)`, ardından `profiles` güncelleme, kendi satırı (`full_name`, `department_id`, `class_year`) | `same_password` hata sayılmaz, profil güncellemesine geçilir |
| `requestReset(email)` | `auth.resetPasswordForEmail` | `over_email_send_rate_limit` hata sayılmaz, çağrı başarılı döner |
| `verifyReset(email, code)`, `saveNewPassword(password)` | `auth.verifyOTP(type: OtpType.recovery)`, `auth.updateUser` | `otp_expired` → `invalidCode`; `same_password` → `samePassword` |
| `signOut()` | `auth.signOut()` | hata yok sayılır; oturum telefondan silinir |
| `fetchUniversities()` · `fetchDepartments(universityId)` | tablo okuma, ada göre; "Diğer" en sonda (Türkçe sıralama istemcide yapılır) | — |
| `fetchProfile()` · `fetchRoles()` | `profiles` (üniversite ve bölümle), `user_roles` → `roles.code` | — |
| `checkSession()` | `rpc check_session`, etkin oturumu doğrular | `account_suspended` → ortak oturum kapatma |

`AppErrorCode`'a eklenenler: `emailTaken`, `invalidCredentials`, `emailNotConfirmed`, `invalidCode`, `samePassword`, `tooManyRequests`. E-posta küçük harfe çevrilip kırpılarak gönderilir.

Türkçe sıralama için `widgets/format.dart`'a `compareTurkish(String a, String b)` eklenir (ç, ğ, ı, i, ö, ş, ü doğru yerlerinde).

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter` (oturum ve sorgu). Yeni paket yok; kurulum betiği paket kullanmaz.
- Migration dosyası: `20261228000100_auth.sql`.
- Şifre, kod ve e-posta loglanmaz (ARCH-011).

## 9. Kapsam dışı

- Başlangıç bonusu ve "Hoş geldin!" mesajı (P-06); profil ekranları ve [Çıkış yap] satırı (P-07); askıya alma işlemi (P-14).
- Google ya da başka bir sağlayıcıyla giriş; e-posta ya da üniversite değiştirme; hesap silme; "beni hatırla" seçeneği.

**Adı geçen ama burada ya da önkoşullarda açıklanmayan kimlikler:**

- FR-074: İlan kaldırma, askıya alma ve askıyı kaldırma (P-14, P-15)

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/auth/login_screen_test.dart`, `frontend/test/screens/auth/register_screen_test.dart`, `frontend/test/screens/auth/verify_email_screen_test.dart`, `frontend/test/screens/auth/forgot_password_screen_test.dart`, `frontend/test/screens/auth/new_password_screen_test.dart`.

- `supabase/migrations/20261228000100_auth.sql`, `supabase/templates/`, güncellenmiş `supabase/config.toml`
- `lib/models/university.dart`, `department.dart`, `profile.dart`; `lib/services/auth_service.dart`; `lib/services/auth_session_storage.dart`; güncellenmiş `app_state.dart`, `app_exception.dart`, `app_services.dart`, `app.dart`, `main.dart`, `lib/widgets/format.dart`; `lib/screens/auth/` (5 dosya)
- `tool/create_accounts.dart`, `tool/.env.example`
- Testler: `supabase/tests/030_auth.sql`, `test/screens/auth/` (her ekran), `test/state/app_state_test.dart` ve `test/services/auth_session_storage_test.dart`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce**

1. Kodları gönderecek Gmail hesabını aç ve bu hesap için uygulama şifresi al.

**Bitince**

1. Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.
2. Supabase panelinde SMTP bilgilerini gir: sunucu `smtp.gmail.com`, bağlantı noktası 465, Gmail adresi ve uygulama şifresi, gönderen adı "KampüsMentör".
3. Panelde "E-posta gönderimi" tablosundaki ayarları ve iki e-posta şablonunu gir.
4. `tool/.env.example` dosyasını `tool/.env` adıyla kopyala ve değerlerini doldur. Depo kökünde `dart tool/create_accounts.dart` çalıştır; dört hesap için de "eklendi" ya da "zaten var" yazmalıdır.

## 11. Kabul kontrolü

Backend kabul maddelerini pgTAP ile doğrula. Ardından Flutter analizini, ilgili widget testlerini ve elle senaryoları tamamla. Her aşamanın sonuçlarını çalıştırma günlüğünde ayrı ver.

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-001 AC1] Alan adı seçilen üniversiteyle eşleşen e-postayla kayıt oluşur ve doğrulama e-postası gönderilir. | elle |
| 2 | [FR-001 AC2] Alan adı eşleşmeyen e-postayla kayıt oluşmaz. | widget testi, pgTAP |
| 3 | [FR-001 AC3] Pasif üniversiteyle kayıt oluşmaz. | widget testi, pgTAP |
| 4 | [FR-001 AC4] `abc12345` şifresiyle kayıt oluşur; `abc1234`, `abcdefgh` ve `12345678` ile oluşmaz. | widget testi |
| 5 | [FR-001 AC5] Doğrulanmış bir e-postayla yeniden kayıt denemesi yeni hesap oluşturmaz ve "Bu e-postayla bir hesap var. Giriş yap." gösterilir. | widget testi, elle |
| 6 | [FR-002 AC1] İstemci atlanıp doğrudan Supabase Auth'a gönderilen, uzantısı uymayan kayıt isteği reddedilir ve kullanıcı oluşmaz. | pgTAP |
| 7 | [FR-002 AC2] Başka bir üniversitenin bölümüyle gönderilen kayıt isteği reddedilir; kullanıcı, profil ve cüzdan oluşmaz. | pgTAP |
| 8 | [FR-003 AC1] Doğrulanmamış hesap doğru şifreyle giriş denediğinde oturum açılmaz ve "E-postanı doğrula" ekranı görünür. | widget testi, elle |
| 9 | [FR-003 AC3] Doğru kod girilince oturum açılır ve Defter ekranı görünür. | widget testi, elle |
| 10 | [FR-003 AC4] Yanlış ya da süresi dolmuş kodla hesap doğrulanmaz ve oturum açılmaz. | widget testi, elle |
| 11 | [FR-003 AC2] "Tekrar gönder" yeni bir doğrulama e-postası gönderir. | elle |
| 12 | [FR-004 AC1] Giriş yapan kullanıcı uygulamayı kapatıp açtığında oturumu açık kalır. | elle |
| 13 | [FR-004 AC2] Çıkış yapan kullanıcı uygulamayı yeniden açtığında oturumu kapalıdır. | birim testi: `AppState.signOut()` sonrası durum `signedOut`, cihazda kayıtlı oturum yok; elle denemesi P-07'de |
| 14 | [FR-005 AC1] Doğru kod ve kurala uyan yeni şifreyle kaydedince şifre değişir; yanlış ya da süresi dolmuş kodla değişmez. | widget testi, elle |
| 15 | [FR-005 AC2] Yeni şifre kaydedildikten sonra eski şifreyle giriş yapılamaz. | widget testi, elle |
| 16 | [T17] ROLE-STUDENT: Askıya alındıktan sonra açık oturumuyla istek gönderir → reddedilir | pgTAP (`check_request()`) |
| 17 | [T24] Oturumsuz: Üniversite ve bölüm listesini okur → izin verilir | pgTAP |
| 18 | Kayıtla birlikte profil, `student` rolü ve bakiyesi 0 olan cüzdan oluşur | pgTAP |
| 19 | [Tekrar gönder] düğmesi basıldıktan sonra "Tekrar gönder (59)"dan geriye sayar ve 60 saniye pasif kalır | widget testi |
| 20 | Kurulum betiği iki kez çalıştırılınca dört hesap vardır; rolleri tablodaki gibidir | elle |
| 21 | [FR-005 AC3] Kod doğrulandıktan sonra yeni şifre kaydedilmeden uygulama kapatılıp açılırsa giriş ekranı açılır, korumalı ekran görünmez. | widget testi, elle |
| 22 | Askıdaki kayıtlı oturum açılışta ya da öne gelme denetiminde temizlenir ve SCR-001 askı metnini gösterir. Bağlantı hatası mevcut oturumu tek başına kapatmaz. | widget testi |
| 23 | [FR-001 AC6] Doğrulanmamış bir e-postayla başka şifre ve bilgilerle yeniden kayıt olunup kod girilince ikinci formdaki şifreyle giriş yapılır, ilk formdakiyle yapılamaz; ad soyad, bölüm ve sınıf ikinci formdaki gibidir. | widget testi, elle |
| 24 | [FR-003 AC5] Son koddan sonra 60 saniye geçmeden yeniden kayıt olununca ya da kod istenince "Çok sık denedin. Biraz bekleyip tekrar dene." gösterilir; form korunur. | widget testi, elle |
| 25 | [FR-004 AC3] Oturumu sunucuda geçersiz olan kullanıcıya giriş ekranı ve "Oturumun kapandı. Yeniden giriş yap." gösterilir. | widget testi |
| 26 | [FR-005 AC4] Şifre kodu 60 saniye geçmeden yeniden istendiğinde ekran, hesabı olan ve olmayan e-postada aynı davranır; hata görünmez. | widget testi, elle |
| 27 | Kayıttan gelinen doğrulamada kod kabul edilip bilgiler yazılamazsa kod yeniden istenmez; yazılmadan uygulama kapatılıp açılırsa giriş ekranı açılır. | widget testi, birim testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-23 | — | Çıktı listesinde `format.dart`; T24 maddesinin doğrulama yöntemi |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-27 | Kurtarma oturumu kalıcılığı ve askı yaşam döngüsü |
| 5 | 2026-12-26 | D-033, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-28 | D-062, D-063, D-064, D-065 | Yeniden kayıtta son form, sık istek, geçersiz oturum; örnek veri tablosu ve çıkış maddesinin doğrulaması |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-28 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `screens/auth/`, `services/`, `state/`, `widgets/`, `app.dart`, `main.dart`), `frontend/test/`, `supabase/migrations/20261228000100_auth.sql`, `supabase/templates/`, `supabase/config.toml`, `supabase/tests/030_auth.sql`, `tool/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` dört migration'ı hatasız uyguladı · pgTAP: 438/438 geçti (P-05 31) · `flutter analyze` ve `dart analyze tool` temiz, `flutter test` 196/196. Kod 35 ayrı yerde geçici olarak bozuldu (12 SQL, 23 Dart); testler hepsinde düştü. Kurulum betiği yerelde art arda çalıştırıldı: dört hesap bir kez açıldı, eksik rolü tamamladı. Kayıt, doğrulama, giriş, oturum ve şifre akışları Android 13 telefonda (Redmi, 360 birim genişlik) denendi; deneme sürümü geçici bir giriş noktasıyla yerel Supabase'e ve yerel posta kutusuna bağlıydı, geçici dosya silindi. Bulut projesi ve Gmail'den gönderim denenmedi.
- **Kabul kontrolü:** 27/27. 13. maddenin elle denemesi P-07'dedir; 25 ve 27. maddeler yalnız otomatik testle doğrulandı. Süresi dolmuş kod (10 ve 14. maddeler) telefonda değil, yerel sunucuya doğrudan istekle denendi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Supabase Auth'un `500` yanıtı bağlantı hatası olarak gösteriliyordu (ne) → D-066. Adres başına istek sınırında (`over_request_rate_limit`) genel hata metni, zarf simgesinde 24 birim proje sahibinin kararıyla korundu. `verifySignup` ayrıca `temporary` alır; `AppState`'te `sessionError` ve `clearLoginNotice()` da vardır; bağlantılı metin ve geri sayan düğme `text_link.dart` ile `resend_button.dart` bileşenleridir (nasıl). `Profile.ratingAvg`, değerlendirme yokken 0'dır (nasıl). İşlem sürerken SCR-003 ve SCR-005'ten geri çıkılamaz; SCR-003, kayıt ekranının yerine açılır (nasıl). Supabase 72 bayttan uzun şifreyi reddeder ve genel hata metni görünür. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları geliştiricidedir.

### 2026-12-28 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları
- **Değişen dosyalar:** yok
- **Doğrulama:** Dört migration da bulutta, kayıt trigger'ı etkin ve API rollerinin onu çalıştırma izni yok. Dört test hesabının bölümü, sınıfı ve rolleri tablodaki gibi. Proje sahibi telefondan gerçek okul e-postasıyla kayıt oldu; hesap kodla doğrulandı, profil, `student` rolü ve bakiyesi 0 olan cüzdan oluştu. Bulut 7 karakterli, yalnız harfli ve yalnız rakamlı şifreyi reddediyor; alan adı uymayan kayıtta kullanıcı oluşmuyor. Gmail'den gelen kodla şifre yenilemeyi proje sahibi denedi. Paneldeki kod süresi dışarıdan okunamadığı için denetlenmedi.
- **Kabul kontrolü:** 27/27
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Panelde kod uzunluğu ile en kısa şifre uzunluğu karıştırılmış, kod 8 haneli gelmişti; kod uzunluğu 6, şifre uzunluğu 8 yapıldı.
