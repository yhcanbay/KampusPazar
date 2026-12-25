---
tur: modul
id: MOD-MODERATION
durum: onayli
rev: 2
son_karar: D-027
guncelleme: 2026-12-25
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
| DM-REMOVED-MESSAGE-TEXTS | silinen ya da kaldırılan mesajın metni | C R; yalnız fonksiyonla |
| DM-REVIEWS | şikâyet edilen değerlendirme; `removed_at` | R U |
| DM-LISTINGS | `removed` durumu | U |
| DM-PROFILES | `suspended` durumu | U |

## 4. Ekranlar ve akış

1. Kullanıcı bir kişiyi, ilanı, mesajı ya da değerlendirmeyi neden seçerek şikâyet eder.
2. Moderatör açık şikâyetleri en eskisi üstte görür ve birini inceler; aynı içeriğin şikâyetleri tek satırdır.
3. İçeriği kaldırır, içeriği kaldırıp kullanıcıyı askıya alır ya da şikâyeti reddeder; sonuç ve çözen kişi, içeriğin bütün açık şikâyetlerine kaydedilir.
4. Askıyı Kullanıcılar ekranından (SCR-027, MOD-ADMIN) kaldırır.

**Ekranlar:** SCR-021 Engellenenler · SCR-023 Şikâyetler ve itirazlar · SCR-024 İnceleme

## 5. İş kuralları

- Engelleme açık rezervasyonları etkilemez; sohbeti salt okunur yapar.
- Kullanıcı kendisini engelleyemez; engeli yalnız koyan kişi kaldırır.
- Aynı kişi, önceki şikâyeti açıkken aynı içeriği yeniden şikâyet edemez. Şikâyet edene sonuç bildirilmez.
- Hiç kimse kendisi ya da kendi içeriği hakkındaki şikâyeti göremez ve çözemez; admin de dahil.
- Moderatör yalnız öğrencileri askıya alır ve askıdan çıkarır; moderatör hesapları için bunu admin yapar. Admin hesabı uygulamadan askıya alınamaz; hiç kimse kendi hesabının durumunu değiştiremez.
- Askıdaki kullanıcının ilanları gizlenir; askı kalkınca geri gelir.
- Kaldırılan değerlendirme ortalamaya girmez; kaldırılan mesajın yerinde "Bu mesaj kaldırıldı" görünür.
- Mesaj şikâyetinde moderatör yalnız şikâyet edilen mesajı görür.
- Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir. Bekleyen ve kabul edilmiş işler iade edilerek iptal olur.
- Kaldırılan ilan geri açılamaz; bekleyen başvuruları reddedilir ve iade edilir.
- Şikâyet kararına not yazılmaz; kararı veren kişi ve zamanı kaydedilir.
- İçeriği bu arada kaldırılmış ya da hakkındaki kullanıcı zaten askıya alınmış şikâyet `resolved` olarak kapatılır.
- İtirazların çözümü MOD-BOOKINGS'tedir.

## 6. Backend iletişimi

- Engelleme ve şikâyet oluşturma: RLS ile yalnız kendi adına.
- Şikâyet listesi: `get_open_reports()`; aynı içeriğin şikâyetleri birleştirilmiş gelir. İncelenen içeriğin şikâyetleri RLS ile korunan sorguyla okunur.
- Fonksiyonlar: `resolve_report(report_id, decision)`, `set_user_suspension(user_id, suspended)`, `get_reported_message(report_id)`.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Şikâyet oluşturma | ✓ | ✓ | ✓ | SEC-011 |
| Şikâyet okuma | kendisi hakkında olmayan | kendisi hakkında olmayan | ✗ | SEC-029 |
| Şikâyet çözme | kendisi hakkında olmayan | kendisi hakkında olmayan | ✗ | SEC-012 |
| Şikâyet edilen mesajı okuma | ✓ | ✓ | ✗ | SEC-005 |
| İlan kaldırma | ✓ | ✓ | ✗ | SEC-002 |
| Askıya alma ve askıdan çıkarma | öğrenci ve moderatör | yalnız öğrenci | ✗ | SEC-010 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Öğrencinin şikâyet çözme denemesi | Reddedilir |
| Kendini engelleme denemesi | Reddedilir |
| Açık şikâyeti varken aynı içeriği yeniden şikâyet etme | Reddedilir |
| `other` nedeniyle ayrıntısız şikâyet | Reddedilir |
| Admin hesabını ya da kendi hesabını askıya alma denemesi | Reddedilir |
| Başka bir moderatörün az önce kapattığı şikâyete karar verme | Yapılmaz; ekran yenilenir |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-LISTINGS → kaldırılan ve engellenen ilanlar listelenmez.
- MOD-CHAT → engellemede sohbet salt okunur olur.
- MOD-AUTH → askıdaki hesap giriş yapamaz.
- MOD-ADMIN → moderatör, askısını kaldıracağı öğrenciyi Kullanıcılar ekranında bulur.

## 10. Test senaryoları

- [ ] Mutlu yol: şikâyet açılır, moderatör ilanı kaldırır, ilan listeden düşer
- [ ] İki kişinin şikâyet ettiği içerik tek kararla iki şikâyeti de kapatır
- [ ] Moderatör başka bir moderatörü askıya alamaz; backend reddeder
- [ ] Öğrencinin ilan kaldırma denemesi backend tarafından reddedilir
- [ ] Moderatör şikâyet edilen mesajı okur, sohbetin diğer mesajlarını okuyamaz
- [ ] Askıya alınan kullanıcı giriş yapamaz; açık oturumu kapanır
