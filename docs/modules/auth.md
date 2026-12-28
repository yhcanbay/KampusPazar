---
tur: modul
id: MOD-AUTH
durum: onayli
rev: 6
son_karar: D-065
guncelleme: 2026-12-28
---

# MOD-AUTH — Kimlik doğrulama

> Yalnız üniversite öğrencilerinin, doğrulanmış okul e-postasıyla girmesini sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** kayıt, e-posta doğrulama, giriş, çıkış, oturum, şifre sıfırlama, profil düzenleme
- **Kapsam dışı:** Google ya da başka bir sağlayıcıyla giriş; e-posta ya da üniversite değiştirme; hesap silme

## 2. Gereksinimler

FR-001, FR-002, FR-003, FR-004, FR-005, FR-006, FR-007

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-UNIVERSITIES | kayıtta seçim ve e-posta uzantısı kontrolü | R |
| DM-DEPARTMENTS | kayıtta seçim | R |
| DM-PROFILES | kayıtta oluşturulur; oturum açanın bilgisi; düzenleme | C R U |
| DM-WALLETS | kayıtta 0 bakiyeyle oluşturulur | C |
| DM-USER-ROLES | kayıtta `student` atanır; oturum açanın rolleri | C R |

## 4. Ekranlar ve akış

**Kayıt**

1. Kullanıcı bilgilerini girer; üniversite seçince bölüm listesi o üniversiteye göre dolar.
2. İstemci e-posta uzantısını kontrol eder, ardından kayıt isteğini gönderir.
3. Backend uzantıyı, üniversiteyi ve bölümü yeniden kontrol eder; profili ve cüzdanı oluşturur, `student` rolünü atar ve 6 haneli kodu e-postayla gönderir.
4. "E-postanı doğrula" ekranı açılır; "Tekrar gönder" seçeneği vardır.
5. Kullanıcı kodu yazar; hesap doğrulanır, son kayıt formundaki şifre, ad soyad, bölüm ve sınıf hesaba yazılır ve oturum açılır. Ardından `claim_signup_bonus()` çağrılır.

**Şifre sıfırlama**

1. Kullanıcı e-postasını girer; e-postayla 6 haneli kod gelir.
2. Yeni şifre ekranında kodu ve yeni şifresini yazar; şifre kaydedilir ve giriş ekranı açılır.

**Ekranlar:** SCR-001 Giriş · SCR-002 Kayıt · SCR-003 E-postanı doğrula · SCR-004 Şifremi unuttum · SCR-005 Yeni şifre · SCR-018 Profil (kendi ve başkasının) · SCR-019 Profili düzenle

## 5. İş kuralları

- E-posta, `@` ve seçilen üniversitenin `email_domain` değeriyle biter.
- Doğrulanmamış ve askıdaki hesap giriş yapamaz. Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir.
- Şifre en az 8 karakterdir; en az bir harf ve bir rakam içerir.
- Doğrulama ve şifre kodları 6 hanelidir ve 1 saat geçerlidir. Yeni kod en erken 60 saniye sonra istenir.
- Oturumun süre sınırı yoktur. Oturum sunucuda geçersiz olursa giriş ekranı açılır ve "Oturumun kapandı. Yeniden giriş yap." yazar.
- Doğrulanmamış e-postayla yeniden kayıtta son form geçerlidir.
- Kodun doğrulanmasıyla açılan şifre sıfırlama oturumu Yeni şifre ekranına özeldir. Bu oturum cihazda kalıcı saklanmaz. Şifre kaydedilmeden uygulama yeniden açılırsa giriş ekranı açılır. Uygulamanın normal giriş oturumu korunur.
- Kullanıcı ad soyad, bölüm, sınıf, hakkında yazısı ve fotoğrafını değiştirebilir. Fotoğraf JPG ya da PNG, en çok 2 MB'tır.
- Başlangıç bonusu hesap başına bir kez verilir.

## 6. Backend iletişimi

- Supabase Auth: kayıt, giriş, çıkış, kod gönderme ve doğrulama, şifre değiştirme.
- Kayıt kurallarının kontrolü ile profil, rol ve cüzdanın oluşturulması: `auth.users` trigger'ı.
- Profil fotoğrafı: Android'in dosya seçicisi `MethodChannel` üzerinden Java koduyla açılır; seçilen dosya Supabase Storage'a yüklenir.
- Fonksiyon: `claim_signup_bonus()`.
- Askı denetimi: `check_request()` ve `check_session()` kullanılır. Denetim oturum açarken, uygulama öne gelince, sohbet kanalı yeniden bağlanırken ve Storage yetki hatasından sonra yapılır. İstemci bunun için oturumlu `public.check_session()` çağırır. Backend askıdaki hesabı `account_suspended` ile reddeder. Canlı mesaj ve dosya politikaları askıdaki hesaba erişim vermeyi de derhal durdurur. Yalnız bağlantı hatası oturumu kapatmaz.
- Bölüm değişikliğinde yeni bölümün kullanıcının üniversitesinden olduğunu `profiles` trigger'ı denetler.

## 7. Yetki

Kayıt, giriş, doğrulama ve şifre sıfırlama oturum istemez; diğer ekranlar SEC-101 ile korunur. Üniversite ve bölüm listesi kayıt formu için oturumsuz okunur (SEC-017). Moderatör rolünü yalnız admin verir (SEC-009). Kullanıcı yalnız kendi profilini düzenler (SEC-016).

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| E-posta uzantısı üniversiteyle eşleşmiyor | Kayıt oluşmaz |
| Üniversite pasif | Kayıt oluşmaz |
| E-postanın doğrulanmış bir hesabı var | Kayıt oluşmaz; kullanıcıya giriş yapması söylenir |
| E-posta doğrulanmamış | Oturum açılmaz; "E-postanı doğrula" ekranı açılır |
| Hesap askıda | Oturum açılmaz |
| Kod yanlış ya da süresi dolmuş | Hesap doğrulanmaz, şifre değişmez |
| Kayıt ya da doğrulama kodu 60 saniye geçmeden yeniden istendi | E-posta gönderilmez; kullanıcıya biraz beklemesi söylenir |
| Şifre kodu 60 saniye geçmeden yeniden istendi | E-posta gönderilmez; ekran gönderilmiş gibi davranır |
| Oturum sunucuda geçersiz | Yerel oturum kapanır; giriş ekranı açılır |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-ECONOMY → başlangıç bonusunu yükler.
- MOD-MODERATION → askıya alınan hesabın girişi burada engellenir.
- Bütün modüller → oturum açan kullanıcının kimliğini ve rollerini buradan alır.

## 10. Test senaryoları

- [ ] Mutlu yol: kayıt → kodla doğrulama → Defter açılır → bakiye 50
- [ ] Şifre koduyla yeni şifre belirlenir; eski şifreyle giriş yapılamaz
- [ ] Uzantısı uymayan kayıt isteği, istemci atlansa da backend tarafından reddedilir
- [ ] Doğrulanmamış hesap giriş yapamaz
- [ ] Doğrulanmadan iki kez kayıt olununca yalnız ikinci formun şifresi çalışır
- [ ] Bonus ikinci kez yüklenmez
- [ ] Kullanıcı bölümünü değiştirebilir; üniversitesini değiştiremez, backend reddeder
