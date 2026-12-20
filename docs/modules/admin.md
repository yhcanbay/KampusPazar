---
tur: modul
id: MOD-ADMIN
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# MOD-ADMIN — Yönetim

> Adminin moderatörleri belirlemesini ve sistemin genel durumunu görmesini sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** kullanıcı arama, moderatör rolü verme ve geri alma, istatistikler
- **Kapsam dışı:** uygulamadan admin rolü verme; üniversite, bölüm, kategori ve oyun listelerini düzenleme (Supabase panelinden yapılır)

## 2. Gereksinimler

FR-080, FR-081

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-USER-ROLES | `moderator` rolü | R; ekleme ve silme yalnız fonksiyonla |
| DM-PROFILES | kullanıcı arama, kullanıcı sayısı | R |
| DM-LISTINGS, DM-BOOKINGS, DM-REPORTS | sayılar | R |
| DM-WALLETS, DM-ESCROWS, DM-POINT-LEDGER | kredi toplamları ve denetim eşitliği | R |

## 4. Ekranlar ve akış

**Moderatör belirleme**

1. Admin kullanıcıyı ad soyad ya da e-posta ile arar.
2. Kullanıcıyı açar, moderatör rolünü verir ya da geri alır.

**İstatistikler**

1. Admin istatistik ekranını açar; sayıları, kredi toplamlarını ve denetim eşitliğini görür.

**Ekranlar:** SCR-026 İstatistikler · SCR-027 Kullanıcılar (rol, kredi, askı)

## 5. İş kuralları

- Uygulamadan yalnız `moderator` rolü verilir ve geri alınır.
- Moderatörlüğü geri alınan kullanıcı öğrenci olarak devam eder.

## 6. Backend iletişimi

- Kullanıcı arama, rol değiştirme ve istatistikler fonksiyonla yapılır; e-posta yalnız Supabase Auth'ta bulunur. Fonksiyonların adları karara bağlanmadı.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Moderatör rolü verme ve geri alma | ✓ | ✗ | ✗ | SEC-009 |
| İstatistikleri görme | ✓ | ✗ | ✗ | SEC-026 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Aramaya uyan kullanıcı yok | Boş sonuç döner |
| Uygulamadan admin rolü verme denemesi | Reddedilir |
| Admin olmayan kullanıcının denemesi | Reddedilir |

Kullanıcıya gösterilecek metinler karara bağlanmadı.

## 9. Diğer modüllerle ilişkiler

- MOD-MODERATION → moderatör rolü olan kullanıcılar şikâyet ve itiraz çözer; admin, bulduğu kullanıcıyı askıya alabilir.
- MOD-ECONOMY → ekonomi ayarları, kredi düzeltme ve denetim eşitliği.

## 10. Test senaryoları

- [ ] Mutlu yol: öğrenci moderatör yapılır, şikâyet çözer; rolü geri alınınca çözemez
- [ ] Uygulamadan admin rolü verilemez; backend reddeder
- [ ] Moderatör istatistikleri okuyamaz; backend reddeder
