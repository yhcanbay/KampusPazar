---
tur: modul
id: MOD-AUTH
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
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
3. Backend uzantıyı yeniden kontrol eder, hesabı ve profili oluşturur, `student` rolünü atar ve doğrulama e-postası gönderir.
4. "E-postanı doğrula" ekranı açılır; "Tekrar gönder" seçeneği vardır.
5. Kullanıcı e-postasını doğrular ve giriş yapar; ilk girişte `claim_signup_bonus()` çağrılır.

**Şifre sıfırlama**

1. Kullanıcı e-postasını girer ve sıfırlama bağlantısı alır.
2. Bağlantı uygulamada yeni şifre ekranını açar; yeni şifre kaydedilir.

**Ekranlar:** SCR-001 Giriş · SCR-002 Kayıt · SCR-003 E-postanı doğrula · SCR-004 Şifremi unuttum · SCR-005 Yeni şifre · SCR-018 Profil (kendi ve başkasının) · SCR-019 Profili düzenle

## 5. İş kuralları

- E-posta, `@` ve seçilen üniversitenin `email_domain` değeriyle biter.
- Doğrulanmamış ve askıdaki hesap giriş yapamaz; askıya alınan hesabın açık oturumu hemen kapanır.
- Şifre en az 8 karakterdir; en az bir harf ve bir rakam içerir.
- Oturumun süre sınırı yoktur.
- Kullanıcı ad soyad, bölüm, sınıf, hakkında yazısı ve fotoğrafını değiştirebilir. Fotoğraf JPG ya da PNG, en çok 2 MB'tır.
- Başlangıç bonusu hesap başına bir kez verilir.

## 6. Backend iletişimi

- Supabase Auth: kayıt, giriş, çıkış, doğrulama e-postasını yeniden gönderme, şifre sıfırlama.
- Uzantı kontrolü: auth hook ya da `auth.users` trigger'ı.
- Fonksiyon: `claim_signup_bonus()`.

## 7. Yetki

Kayıt, giriş, doğrulama ve şifre sıfırlama oturum istemez; diğer ekranlar SEC-101 ile korunur. Üniversite ve bölüm listesi kayıt formu için oturumsuz okunur (SEC-017). Moderatör rolünü yalnız admin verir (SEC-009). Kullanıcı yalnız kendi profilini düzenler (SEC-016).

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| E-posta uzantısı üniversiteyle eşleşmiyor | Kayıt oluşmaz |
| Üniversite pasif | Kayıt oluşmaz |
| E-posta doğrulanmamış | Oturum açılmaz; "E-postanı doğrula" ekranı açılır |
| Hesap askıda | Oturum açılmaz |

Kullanıcıya gösterilecek metinler karara bağlanmadı.

## 9. Diğer modüllerle ilişkiler

- MOD-ECONOMY → başlangıç bonusunu yükler.
- MOD-MODERATION → askıya alınan hesabın girişi burada engellenir.
- Bütün modüller → oturum açan kullanıcının kimliğini ve rollerini buradan alır.

## 10. Test senaryoları

- [ ] Mutlu yol: kayıt → doğrulama → giriş → bakiye 50
- [ ] Uzantısı uymayan kayıt isteği, istemci atlansa da backend tarafından reddedilir
- [ ] Doğrulanmamış hesap giriş yapamaz
- [ ] Bonus ikinci kez yüklenmez
- [ ] Kullanıcı bölümünü değiştirebilir; üniversitesini değiştiremez, backend reddeder
