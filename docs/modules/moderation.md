---
tur: modul
id: MOD-MODERATION
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# MOD-MODERATION — Moderasyon

> Kullanıcıların birbirinden korunmasını ve kurallara uymayan içeriğin kaldırılmasını sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** engelleme, şikâyet, ilan kaldırma, kullanıcıyı askıya alma ve askıdan çıkarma
- **Kapsam dışı:** itirazların çözümü (MOD-BOOKINGS)

## 2. Gereksinimler

FR-072, FR-073, FR-074

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-BLOCKS | kullanıcının engelledikleri | C R D |
| DM-REPORTS | şikâyet ve sonucu | C R U |
| DM-MESSAGES | şikâyet edilen mesaj (silinmişse metniyle birlikte); `removed_at` | R U |
| DM-REVIEWS | şikâyet edilen değerlendirme; `removed_at` | R U |
| DM-LISTINGS | `removed` durumu | U |
| DM-PROFILES | `suspended` durumu | U |

## 4. Ekranlar ve akış

1. Kullanıcı bir kişiyi, ilanı, mesajı ya da değerlendirmeyi neden seçerek şikâyet eder.
2. Moderatör açık şikâyetleri görür ve birini inceler.
3. İçeriği kaldırır, kullanıcıyı askıya alır ya da şikâyeti reddeder; sonuç ve çözen kişi kaydedilir.

**Ekranlar:** SCR-021 Engellenenler · SCR-023 Şikâyetler ve itirazlar · SCR-024 İnceleme

## 5. İş kuralları

- Engelleme açık rezervasyonları etkilemez; sohbeti salt okunur yapar.
- Kullanıcı kendisini engelleyemez; engeli yalnız koyan kişi kaldırır.
- Hiç kimse kendisi ya da kendi içeriği hakkındaki şikâyeti çözemez; admin de dahil.
- Moderatör yalnız öğrencileri askıya alır ve askıdan çıkarır; moderatör ve admin hesapları için bunu admin yapar.
- Askıdaki kullanıcının ilanları gizlenir; askı kalkınca geri gelir.
- Kaldırılan değerlendirme ortalamaya girmez; kaldırılan mesajın yerinde "Bu mesaj kaldırıldı" görünür.
- Mesaj şikâyetinde moderatör yalnız şikâyet edilen mesajı görür.
- Askıya alınan kullanıcının oturumu hemen kapanır; bekleyen ve kabul edilmiş işleri iade edilerek iptal olur.
- Kaldırılan ilan geri açılamaz; bekleyen başvuruları reddedilir ve iade edilir.
- İtirazların çözümü MOD-BOOKINGS'tedir.

## 6. Backend iletişimi

- Engelleme ve şikâyet oluşturma: RLS ile yalnız kendi adına.
- İlan kaldırma, askıya alma ve şikâyet çözme için hangi fonksiyonların yazılacağı karara bağlanmadı.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Şikâyet oluşturma | ✓ | ✓ | ✓ | SEC-011 |
| Şikâyet çözme | kendisi hakkında olmayan | kendisi hakkında olmayan | ✗ | SEC-012 |
| Şikâyet edilen mesajı okuma | ✓ | ✓ | ✗ | SEC-005 |
| İlan kaldırma | ✓ | ✓ | ✗ | SEC-002 |
| Askıya alma ve askıdan çıkarma | ✓ | yalnız öğrenci | ✗ | SEC-010 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Öğrencinin şikâyet çözme denemesi | Reddedilir |
| Kendini engelleme denemesi | Reddedilir |

Kullanıcıya gösterilecek metinler karara bağlanmadı.

## 9. Diğer modüllerle ilişkiler

- MOD-LISTINGS → kaldırılan ve engellenen ilanlar listelenmez.
- MOD-CHAT → engellemede sohbet salt okunur olur.
- MOD-AUTH → askıdaki hesap giriş yapamaz.

## 10. Test senaryoları

- [ ] Mutlu yol: şikâyet açılır, moderatör ilanı kaldırır, ilan listeden düşer
- [ ] Moderatör başka bir moderatörü askıya alamaz; backend reddeder
- [ ] Öğrencinin ilan kaldırma denemesi backend tarafından reddedilir
- [ ] Moderatör şikâyet edilen mesajı okur, sohbetin diğer mesajlarını okuyamaz
- [ ] Askıya alınan kullanıcı giriş yapamaz; açık oturumu kapanır
