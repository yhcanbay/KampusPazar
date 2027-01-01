---
id: P-15
baslik: Kullanıcı yönetimi
durum: taslak
rev: 8
kod_rev: 0
son_karar: D-116
kaynaklar:
  - docs/02-functional-requirements.md@31
  - docs/03-technical-architecture.md@23
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@74
  - docs/06-authentication-authorization.md@8
  - docs/modules/admin.md@2
kapsar: [MOD-ADMIN, FR-025, FR-074, FR-080, SCR-027, SEC-009, SEC-010, SEC-014, SEC-028, SEC-031, ARCH-013]
onkosul: [P-14]
cikti_dosyalari: []
---

# P-15 — Kullanıcı yönetimi

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Kullanıcılar ekranını ve pencerelerini yaz: arama, moderatör rolü verme ve geri alma, kredi düzeltme, askıya alma ve askıyı kaldırma. `admin_adjust_balance` P-06'da, `set_user_suspension` P-14'te hazırdır; bu promptta `search_users` ve `set_moderator_role` yazılır.

## 2. Bağlam

**[MOD-ADMIN]** Ekrana Profil'deki "Moderasyon" bölümünden girilir. Admin bütün kullanıcıları ve bütün işlemleri, moderatör yalnız öğrencileri ve askı işlemini görür. Askı yalnız buradan kaldırılır.

## 3. Veri modeli

Tablolar P-03'tedir: `profiles`, `user_roles`, `roles`, `wallets`; e-posta yalnız `auth.users`'tadır.

**Dart sınıfı:** `ManagedUser(id, fullName, email, departmentName, classYear, universityName, avatarUrl, suspended, roles, balance)`; `email` ve `balance` yalnız admine dolu gelir.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `ManagedUser` | `frontend/lib/models/managed_user.dart` | `String id, fullName, departmentName, universityName`; `String? email, avatarUrl`; `int classYear`; `int? balance`; `bool suspended`; `List<String> roles` |

## 4. İş kuralları

### [FR-080] Moderatör rolü verme ve geri alma

Admin bir öğrenciyi moderatör yapar ya da moderatörlüğünü geri alır.

- Admin kullanıcıyı ad soyad ya da e-posta ile arar. Moderatör yalnız öğrencileri ve yalnız ad soyadla arar; e-postaları görmez.
- Arama en az 2 harfle başlar; büyük ve küçük harf ayırmaz. Sonuçlar ada göre sıralı, 20'şer gelir; admin yalnız moderatörleri, iki rol de yalnız askıdaki kullanıcıları listeleyebilir.
- Hiç kimse kendi rolünü değiştiremez.
- Uygulamadan yalnız `moderator` rolü verilir ve geri alınır. `admin` rolü yalnız Supabase panelinden ya da kurulum betiğiyle verilir.
- Moderatörlüğü geri alınan kullanıcı öğrenci olarak devam eder.

### [FR-025] Admin kredi düzeltmesi

Admin, gerekçe yazarak bir kullanıcıya kredi ekler ya da ondan kredi çıkarır.

- Hareket deftere `admin_adjust` türüyle yazılır; gerekçe `note` alanında saklanır, zorunludur ve 1–200 karakterdir. Kullanıcı gerekçeyi kredi hareketlerinde görür.
- Düzeltme bakiyeyi sıfırın altına düşüremez (FR-020).
- Aynı işlem anahtarıyla yeniden gönderilen düzeltme ikinci kez uygulanmaz. Kullanıcı, tutar ya da gerekçe ilk gönderilenden farklıysa düzeltme reddedilir (ARCH-010).

**[FR-074] Askı:** Moderatör yalnız öğrencileri askıya alır ve askıdan çıkarır; moderatör hesapları için bunu yalnız admin yapar. Admin hesabı askıya alınamaz; hiç kimse kendi hesabının durumunu değiştiremez. Askı kalkınca ilanlar önceki durumlarıyla yeniden görünür; iptal edilen rezervasyonlar geri gelmez.

**Fonksiyonlar**

| Fonksiyon | Davranış |
|---|---|
| `public.search_users(p_query text, p_filter text, p_page int)` | `is_staff()` değilse `forbidden`. `p_filter`: `all`, `moderators`, `suspended`; başka değer ya da moderatörün `moderators` isteği `invalid_input`. Boş arama bütün listeyi getirir; 1 harfli arama `invalid_input`. Arama, `private.tr_lower` ile adın içinde; adminde ayrıca e-postanın içinde. Moderatöre yalnız `moderator` ve `admin` rolü olmayan kullanıcılar döner, `email` ve `balance` boş gelir. Ada göre Türkçe sıralı (`collate "tr-TR-x-icu"`), eşitlikte kimliğe göre; `p_page` 0'dan başlar, 20 satır |
| `public.set_moderator_role(p_user_id uuid, p_is_moderator bool)` | Çağıran `admin` değilse ya da hedef kendisiyse `forbidden`. Rolü ekler (`granted_by` çağıran) ya da siler; rol zaten istenen durumdaysa `state_changed`. Başka hiçbir rol verilemez ve geri alınamaz |

Doğrulanmamış hesaplar da listede görünür.

**Kredi düzeltme:** yeni pencere açılmadan önce oturumdaki admin kimliğine ve hedefe bağlı bekleyen kayıt denetlenir. Kayıt yoksa `newUuid()` ile yeni anahtar üretilir. Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz. `admin_adjust_balance`, aynı anahtar aynı kullanıcı, tutar ve gerekçeyle gelirse güncel bakiyeyi döner ve düzeltme başarılı sayılır; biri farklıysa `state_changed` döner ve hiçbir şey yazmaz. `state_changed` gelince pencere açık kalır, güncel bakiye gösterilir ve pencere için yeni bir anahtar üretilir. "Çıkar" seçiliyse tutar eksi gönderilir.

## 5. Ekranlar

### Kullanıcılar (SCR-027)

- **Ölçü ve hizalama:** Arama tam içerik genişliğinde 48 dp; seçim sırası 10 dp aşağıda. Kullanıcı satırı solda 44 dp avatar, metin 12 dp sağında, durum sağ kenarda. Dikey satır iç boşluğu 11 dp. Kullanıcı ayrıntısı ve kredi düzeltme CMP-SHEET kullanır. Düzeltmede tür düğmeleri eşit genişlikte, alt onay düğmeleri eşit genişlikte ve 12 dp aralıklıdır.

- **Yerleşim:** Üst çubuk "Kullanıcılar" · arama alanı "Ad soyad ya da e-posta" · CMP-SEGMENT: Hepsi / Moderatörler / Askıdakiler · liste, ada göre sıralı, 20'şer.
- **Satır:** CMP-AVATAR, ad, "Fizik, 2. sınıf"; sağda hesap askıdaysa "Askıda", değilse ve kullanıcı moderatör ya da adminse rolünün adı.
- **Davranış:** Arama, klavyedeki ara tuşuna basınca ve en az 2 harfle çalışır; alan boşken basılırsa bütün liste gelir. Moderatörde arama alanı "Ad soyad" yazar ve Moderatörler seçeneği yoktur; yalnız öğrenciler listelenir.
- **Boş:** "Bu aramaya uyan kullanıcı yok."
- **Kullanıcı penceresi (admin):** ad · e-posta, bölüm, sınıf, üniversite · Bakiye, Rol, Hesap ("Açık" ya da "Askıda") satırları · ikincil [Kredi düzelt] · ikincil [Moderatör yap] ya da [Moderatörlüğü geri al] · ikincil [Askıya al] ya da [Askıyı kaldır].
- **Kullanıcı penceresi (moderatör):** ad, bölüm, sınıf, Hesap satırı ve askı düğmesi.
- **Görünmeyen düğmeler:** kendi hesabında rol ve askı düğmeleri; admin hesabında askı düğmesi.
- **Onaylar (UX-006):** "Can Demir moderatör yapılsın mı?" · "Moderatörlük geri alınsın mı?" (düğmesi [Geri al]) · "Askı kaldırılsın mı?" · askıya almada SCR-024'teki askı onayı.
- **Mesajlar:** "Moderatör yapıldı." · "Moderatörlük geri alındı." · "Hesap askıya alındı." · "Askı kaldırıldı."
- **Kredi düzeltme penceresi (admin):** "Kredi düzelt: Can Demir" · CMP-SEGMENT: Ekle / Çıkar · Kredi, altında "Bakiyesi 85 krediden 110 krediye çıkar." (çıkarmada "Bakiyesi 85 krediden 60 krediye iner.") · Gerekçe, 0/200, altında "Kullanıcı kredi hareketlerinde görür." · ikincil [Geri dön], [Kaydet]. Hatalar: "Gerekçe yaz." · "1 ya da daha büyük bir tam sayı yaz." · "Bakiyesi 85 kredi; daha fazlası çıkarılamaz." Mesaj: "Kredi düzeltildi."
- **Sonucu belirsiz düzeltme:** Sonuç sorgulanırken "Düzeltme denetleniyor." gösterilir. İşlem defterde bulunursa güncel bakiye yüklenir, düzeltme penceresi kapanır ve "Kredi düzeltildi." gösterilir. Bulunmazsa veya bağlantı kurulamazsa "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] gösterilir. [Tekrar dene] ilk hedef, tutar, gerekçe ve işlem anahtarını gönderir. [Geri dön] pencereyi kapatır, bekleyen işlemi korur. Sunucudan kesin ret alındığında ilgili hata gösterilir ve yeni düzeltmeye izin verilir.

- **Sınıf:** `UsersScreen` · **Giriş noktası:** Profil menüsünde "Moderasyon" başlığı altında, "Şikâyetler ve itirazlar"ın altındaki "Kullanıcılar" satırı; bu prompt ekler.
- Satırın sağındaki rol adı: adminse "Admin", değilse moderatörse "Moderatör". Arama metni ve CMP-SEGMENT seçimi birlikte uygulanır. 1 harfle ara tuşuna basılırsa istek gönderilmez ve liste değişmez.
- Boş durum simgesi `person_search_outlined`.
- Bakiye satırı "85 kredi", Rol satırı kullanıcının en yetkili rolünün adıdır ("Admin", "Moderatör", "Öğrenci").

| Tetikleyici | Onay · düğmesi | Sistem | Başarı | Hata |
|---|---|---|---|---|
| satır | — | — | kullanıcı penceresi | — |
| [Moderatör yap] | "Can Demir moderatör yapılsın mı?" · [Moderatör yap] | `set_moderator_role(true)` | "Moderatör yapıldı." | UX-007 |
| [Moderatörlüğü geri al] | "Moderatörlük geri alınsın mı?" · [Geri al] | `set_moderator_role(false)` | "Moderatörlük geri alındı." | UX-007 |
| [Askıya al] | "Kullanıcı askıya alınsın mı?" ve altında "Can Demir'in erişimi kesilir. Bekleyen ve süren işleri iptal edilir, emanetteki krediler alıcılara döner." (adın eki `possessive()` ile) · [Askıya al] | `set_user_suspension(true)` | "Hesap askıya alındı." | UX-007 |
| [Askıyı kaldır] | "Askı kaldırılsın mı?" · [Askıyı kaldır] | `set_user_suspension(false)` | "Askı kaldırıldı." | UX-007 |
| [Kredi düzelt] → [Kaydet] | kredi düzeltme penceresi | `admin_adjust_balance` | "Kredi düzeltildi." | alan hataları · `insufficient_balance`: bakiye yenilenir ve "Bakiyesi 85 kredi; daha fazlası çıkarılamaz." · `state_changed`: bakiye yenilenir, yeni işlem anahtarı üretilir, UX-007'deki değişen kayıt mesajı · diğer: UX-007 |

- Başarılı işlemden sonra kullanıcı penceresi güncel bilgiyle açık kalır, liste arkada yenilenir. Admin kendi kredisini düzelttiyse `AppState` bakiyesi de yenilenir.
- Kredi düzeltme penceresinde alan adları "Kredi" ve "Gerekçe"dir; "Bakiyesi … krediye çıkar" satırı tutar geçerli bir sayı olunca görünür. Bekleyen kayıt varken alanlar pasiftir. Şebeke isteği sürerken [Tekrar dene] pasiftir. `state_changed` gibi kesin ret UX-007 ile gösterilir, güncel bakiye yenilenir ve yeni düzenleme için yeni anahtar kullanılır.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-027 | Elif, Selin, Can, Onur; Can öğrenci ve 85 kredi, Onur askıda. Admin ve moderatör görünümü; Can’a +20 ve “Test düzeltmesi” önizlemesi; ayrı belirsiz sonuç |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-009] Moderatör rolü verme ve geri alma | ✓ kendisi dışında | ✗ | ✗ |
| [SEC-010] Kullanıcıyı askıya alma ve askıdan çıkarma | ✓ öğrenci ve moderatör; kendisi ve admin hesapları değil | ✓ yalnız öğrenci | ✗ |
| [SEC-014] Kredi düzeltme (`admin_adjust`) | ✓ | ✗ | ✗ |
| [SEC-028] Kullanıcı arama (Kullanıcılar ekranı) | ✓ tümü; ad soyad ya da e-posta | ✓ yalnız öğrenciler, yalnız ad soyad; e-posta görünmez | ✗ |
| [SEC-031] Kullanıcı rollerini okuma | tümü | tümü | yalnız kendi |

- **İstemci:** kendi hesabında rol ve askı düğmeleri, admin hesabında askı düğmesi görünmez; moderatör kredi ve rol düğmelerini hiç görmez.
- **Backend (zorunlu):** bütün denetimler fonksiyonların içindedir. `admin` rolü yalnız Supabase panelinden ya da kurulum betiğiyle verilir.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `searchUsers(String query, String filter, int page) → Future<List<ManagedUser>>`. SQL sonuç anahtarları `id, full_name, department_name, class_year, university_name, avatar_url, suspended, roles, email, balance`. Son ikisi moderatör için null, `roles` metin dizisidir.

Kredi hareketleri P-00’daki aralığı ve `bigint` ara hesabı kullanır. `credit_limit_exceeded` sonucunda transaction’ın bütün değişiklikleri geri alınır ve istemci ortak kredi sınırı metnini gösterir.

`AdminService` (`lib/services/admin_service.dart`): `searchUsers(query, filter, page)`, `setModerator(userId, value)`, `setSuspension(userId, value)`, `adjustBalance(userId, amount, note, requestId)` ve `getAdjustmentStatus(requestId, userId)`; aynı işi yapan RPC'leri çağırır. Pencere ilk gönderimden önce isteğin değişmez kopyasını bekleyen istek deposuna ve `AppState`'e koyar. Başarı ve kesin ret kaydı siler. Bağlantı hatası kaydı tutar. Aynı hedef için pencere yeniden açılırsa önce `get_admin_adjustment_status` çağrılır. `applied: false` sonucu anahtarı çözmez ve [Tekrar dene] eski isteği aynen gönderir.

**Bekleyen istek deposu.** Bekleyen kayıtlar Android'in uygulamaya özel dosya alanında, Java `android.util.AtomicFile` ile tutulur. Yalnız aktif admin kimliğine ait kayıtlar yüklenir. Saklama anahtarı admin ve hedef kimliği çiftidir. Yazma işlemi tamamlanmadan RPC gönderilmez, yazma reddedilirse genel hata gösterilir. Kayıt ve gerekçesi loglanmaz. `PendingAdjustmentStore`, `com.kampusmentor.app/pending_adjustment` MethodChannel üzerinden `load(adminId)`, `save(adminId, userId, requestId, amount, note)`, `remove(adminId, userId)` çağrılarını kullanır. Java tarafı kayıtların tamamını tek bir atomik güncellemeyle düzenler ve çağrıları sıraya alır. Admin oturumu açıldığında ilgili kayıtlar `AppState`'e alınır. Oturum kapanırken bellek temizlenir, tamamlanmamış kayıtlar cihazda kalır. Başarılı sonuç veya kesin ret işlem tamamlandıktan sonra kaydı kaldırır. Dosya silme başarısız olursa aynı anahtar korunur ve sonraki açılışta durum yeniden doğrulanır. Sayfalama 20'şer, ada göre.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket yok.
- Migration dosyası: `20261231000200_users.sql`. E-posta, fonksiyonun dışında hiçbir yoldan istemciye verilmez.

## 9. Kapsam dışı

- Uygulamadan admin rolü verme, hesap silme, kullanıcı adına işlem yapma.
- Üniversite, bölüm, kategori ve oyun listelerini düzenleme: Supabase panelinden yapılır.
- İstatistikler (P-17).

## 10. Çıktı

Ekran test dosyaları `frontend/test/screens/admin/users_screen_test.dart`, `frontend/test/screens/admin/adjust_balance_sheet_test.dart`.

- `supabase/migrations/20261231000200_users.sql`, `supabase/tests/110_users.sql`
- `lib/models/managed_user.dart`; `lib/services/admin_service.dart`; `lib/screens/admin/` (`users_screen.dart`, `user_sheet.dart`, `adjust_balance_sheet.dart`); güncellenmiş `app_services.dart`, `app_state.dart`, `profile_screen.dart`
- Testler: `test/screens/admin/`
- `lib/services/pending_adjustment_store.dart`, `android/app/src/main/java/com/kampusmentor/app/PendingAdjustmentStore.java` ve güncellenmiş `MainActivity.java`.
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-080 AC1] Moderatör yapılan öğrenci şikâyet çözebilir; rolü geri alınınca çözme denemesi reddedilir. | pgTAP |
| 2 | [FR-080 AC2] Uygulamadan `admin` rolü verme denemesi, admin yapsa bile reddedilir. | pgTAP |
| 3 | [FR-080 AC3] Moderatörün rol verme denemesi reddedilir. | pgTAP |
| 4 | [FR-080 AC4] Moderatörün arama sonucunda e-posta alanı dönmez; e-posta ile araması sonuç getirmez. | pgTAP |
| 5 | [FR-025 AC1] Gerekçesiz düzeltme reddedilir. | widget testi, pgTAP (P-06) |
| 6 | [FR-025 AC2] Bakiyesi 10 olan kullanıcıdan 15 kredi çıkarma denemesi reddedilir. | widget testi, pgTAP (P-06) |
| 7 | [FR-025 AC4] Aynı işlem anahtarıyla iki kez gönderilen 25 kredilik düzeltme bakiyeyi yalnız 25 artırır. | widget testi, pgTAP (P-06) |
| 8 | [FR-074 AC5] Moderatörün başka bir moderatörü ya da admini askıya alma denemesi reddedilir. | pgTAP |
| 9 | [FR-074 AC6] Askıya alınan kullanıcının `active` ilanı aramada görünmez; askı kalkınca yeniden görünür. | pgTAP |
| 10 | [FR-074 AC7] Moderatörün kullanıcı aramasında moderatör ve admin hesapları gelmez. | pgTAP |
| 11 | [FR-074 AC8] Adminin bir admin hesabını askıya alma denemesi reddedilir. | pgTAP |
| 12 | [T9] ROLE-ADMIN: Gerekçe yazarak kredi düzeltir → izin verilir | pgTAP |
| 13 | [T21] ROLE-MODERATOR: Başka bir moderatörü askıya alır → reddedilir (fonksiyon) | pgTAP |
| 14 | [T22] ROLE-MODERATOR: Bir öğrenciyi askıdan çıkarır → izin verilir | pgTAP |
| 15 | [T28] ROLE-ADMIN: Doğrudan `admin` INSERT → 42501; rol RPC’si yalnız moderatör verir | pgTAP |
| 16 | [T29] ROLE-MODERATOR: Kullanıcı arar → yalnız öğrenciler döner (fonksiyon) | pgTAP |
| 17 | [T30] ROLE-STUDENT: Kullanıcı arar → reddedilir (fonksiyon) | pgTAP |
| 18 | [T31] ROLE-MODERATOR: E-posta adresiyle kullanıcı arar → sonuç dönmez (fonksiyon) | pgTAP |
| 19 | [T34] ROLE-ADMIN: Kendisini ya da başka bir admini askıya alır → reddedilir (fonksiyon) | pgTAP |
| 20 | Moderatörde arama alanı "Ad soyad" yazar, Moderatörler seçeneği ve kredi ile rol düğmeleri yoktur | widget testi |
| 21 | Admin kendi satırını açınca yalnız [Kredi düzelt] görünür | widget testi |
| 22 | Bakiyesi 85 olan kullanıcıdan 25 çıkarırken "Bakiyesi 85 krediden 60 krediye iner." yazar; 90 yazılıp [Kaydet]'e basılınca hata görünür ve istek gönderilmez | widget testi |
| 23 | [Kaydet] zaman aşımına uğrayıp yeniden denenince bakiye bir kez değişir | widget testi (aynı anahtar), pgTAP |
| 24 | `state_changed` kesin ret olarak dönerse "Bu arada durum değişti. Ekran yenilendi." görünür, "Kredi düzeltildi." görünmez ve bekleyen kayıt temizlenir. Yeni düzeltme güncel bakiye ve yeni anahtarla başlar. | widget testi |
| 25 | [FR-025 AC6] Zaman aşımı sonrası pencere yeniden açılınca önceki anahtar sorgulanır. Düzeltme uygulanmışsa güncel bakiye gösterilir. Sonuç doğrulanmamışsa yalnız aynı içerik ve anahtar tekrar gönderilebilir. | widget testi, pgTAP (P-06) |
| 26 | [FR-025 AC8] Uygulama yeniden başlamış olsa da adminin önceki düzeltme isteği aynı anahtarla açılır. Başka adminin oturumunda bekleyen kayıt görünmez. İstek cihazda saklanamazsa fonksiyon çağrılmaz. | widget testi, elle |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-010 | Moderatörlüğü geri alma onayının düğmesi |
| 3 | 2026-12-23 | D-022 | Kredi düzeltmenin farklı içerikle yeniden gönderilmesi |
| 4 | 2026-12-25 | — | Modül kimliği |
| 5 | 2026-12-25 | D-27, D-28 | Kredi düzeltmesinin pencere kapanınca doğrulanması ve askı metni |
| 6 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
