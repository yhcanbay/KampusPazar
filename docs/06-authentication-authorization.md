---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# Kimlik Doğrulama ve Yetkilendirme

> Kim girebilir, kim neyi görebilir, kim neyi yapabilir; ve bunun backend'de nasıl zorlandığı.

## 1. Kimlik doğrulama

- **Yöntem:** Supabase Auth ile okul e-postası ve şifre. Google ya da başka bir sağlayıcı yoktur.
- **Kayıt akışı:** Ad soyad, e-posta, şifre, üniversite, bölüm ve sınıf girilir → e-posta uzantısı istemcide ve backend'de kontrol edilir → doğrulama e-postası gönderilir → kullanıcı e-postasını doğrular → ilk girişte başlangıç bonusu yüklenir (FR-001, FR-002, FR-003, FR-006).
- **Oturum:** Cihazda korunur; kullanıcı çıkış yapabilir (FR-004). Süre sınırı yoktur; kullanıcı çıkış yapana ya da askıya alınana kadar açık kalır.
- **Şifre kuralı:** En az 8 karakter, en az bir harf ve bir rakam. İstemcide ve Supabase Auth ayarlarında zorlanır (FR-001).
- **Şifre sıfırlama:** E-postadaki bağlantı uygulamada yeni şifre ekranını açar (FR-005).

## 2. Roller

| Kimlik | Rol | Açıklama |
|---|---|---|
| ROLE-ADMIN | Admin | Sistem yöneticisi. Her şey; ekonomi ayarları, rol atama, kredi düzeltme |
| ROLE-MODERATOR | Moderatör | Admin tarafından seçilen güvenilir öğrenci. Şikâyetleri ve itirazları çözer, ilan kaldırır, kullanıcı askıya alır |
| ROLE-STUDENT | Öğrenci | E-postası doğrulanmış kullanıcı. İlan, rezervasyon, sohbet, oyun, değerlendirme, şikâyet |

- Roller `user_roles` tablosunda tutulur. Bir kullanıcının birden fazla rolü olabilir.
- `student` rolü kayıtta otomatik atanır. Moderatör rolünü admin, kayıtlı öğrenciler arasından seçtiği kişiye uygulamadan verir ve geri alır. Admin rolü yalnız Supabase panelinden verilir (FR-080).
- İlk admin ve test hesapları Supabase panelinden elle, e-postası doğrulanmış olarak eklenir: 1 admin, 1 moderatör, 2 öğrenci. Adresleri listedeki bir üniversitenin alan adıyla biter (FR-001); gerçek posta kutusu gerekmez.
- E-postasını doğrulamamış kullanıcı ayrı bir rol değildir; giriş yapamaz.

## 3. Yetki matrisi

| Kimlik | Kaynak / işlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|---|
| SEC-001 | İlan oluşturma ve düzenleme | ✓ | ✓ kendi | ✓ kendi |
| SEC-002 | İlan kaldırma (`removed`) | ✓ | ✓ | ✗ |
| SEC-003 | Rezervasyon işlemleri | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu |
| SEC-004 | İtiraz çözme | ✓ taraf olmadığı | ✓ taraf olmadığı | ✗ |
| SEC-005 | Mesaj okuma | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | yalnız katılımcı olduğu |
| SEC-006 | Bakiye ve defter okuma | tümü | yalnız kendi | yalnız kendi |
| SEC-007 | Bakiye, defter ve emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon |
| SEC-008 | Ekonomi ayarlarını değiştirme | ✓ | ✗ | ✗ |
| SEC-009 | Moderatör rolü verme ve geri alma | ✓ | ✗ | ✗ |
| SEC-010 | Kullanıcıyı askıya alma ve askıdan çıkarma | ✓ | ✓ yalnız öğrenci | ✗ |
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
| SEC-027 | İlan görme | tümü | tümü | `active` ilanlar; kendi ilanları ve tarafı olduğu rezervasyonun ilanı her durumda |

✓ işareti "giriş yapmış herkes" demektir. Tek istisna SEC-017'dir: kayıt formu için üniversite ve bölüm listesi oturum açmadan da okunur.

Moderatör ve admin hesapları kendi işlemlerinde öğrenciyle aynı haklara sahiptir: kendi bakiyelerini görür, katılımcısı oldukları sohbeti okur ve yazarlar.

## 4. Zorlama kuralları

### SEC-100 — Yetki backend'de zorlanır

Matrisin her satırı RLS politikasıyla, her durum geçişi ilgili Postgres fonksiyonunun içindeki kontrolle zorlanır. İstemcide buton ya da ekran gizlemek yalnız kullanıcı deneyimi içindir.

### SEC-101 — Korumalı ekranlar

Kayıt, giriş, e-posta doğrulama ve şifre sıfırlama dışındaki ekranlar oturum ister. Doğrulanmamış hesap "E-postanı doğrula" ekranına yönlendirilir; askıdaki hesap giriş yapamaz.

Kullanıcı askıya alındığında açık oturumu hemen kapanır. Backend her istekte hesabın `active` olduğunu kontrol eder; süresi dolmamış bir oturumla gelen istek de reddedilir.

### SEC-102 — Gizli bilgiler

Supabase'in gizli anahtarı istemci kodunda ve depoda bulunmaz; yalnız sunucu tarafında kullanılır. İstemci yalnız herkese açık anahtarı kullanır.

## 5. Test senaryoları

| Senaryo | Rol | İşlem | Beklenen |
|---|---|---|---|
| T1 | ROLE-STUDENT | Kendi ilanını düzenler | izin verilir |
| T2 | ROLE-STUDENT | Başkasının ilanını düzenler | reddedilir (RLS) |
| T3 | ROLE-STUDENT | Kendi bakiyesini doğrudan günceller | reddedilir (RLS) |
| T4 | ROLE-STUDENT | Katılımcısı olmadığı sohbeti okur | sonuç dönmez (RLS) |
| T5 | ROLE-STUDENT | `resolve_dispute` çağırır | reddedilir (fonksiyon) |
| T6 | ROLE-MODERATOR | İtirazlı rezervasyonun sohbetini okur | izin verilir |
| T7 | ROLE-MODERATOR | İtirazsız, katılımcısı olmadığı sohbeti okur | sonuç dönmez (RLS) |
| T8 | ROLE-MODERATOR | Ekonomi ayarı değiştirir | reddedilir (fonksiyon) |
| T9 | ROLE-ADMIN | Gerekçe yazarak kredi düzeltir | izin verilir |
| T10 | ROLE-ADMIN | Defter satırını siler | reddedilir |
| T11 | ROLE-ADMIN | Bulmaca çözümünü istemciden okur | reddedilir |
| T12 | ROLE-STUDENT | Başka bir öğrencinin bakiyesini okur | sonuç dönmez (RLS) |
| T13 | ROLE-MODERATOR | Şikâyet edilen mesajı okur | izin verilir |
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
| T28 | ROLE-ADMIN | Uygulamadan `admin` rolü verir | reddedilir (fonksiyon) |

## Açık sorular

Açık soru kalmadı.
