---
id: P-04
baslik: Yetki kuralları ve askı kontrolü
durum: aktif
rev: 7
kod_rev: 7
son_karar: D-060
kaynaklar:
  - docs/02-functional-requirements.md@18
  - docs/03-technical-architecture.md@17
  - docs/04-database-design.md@24
  - docs/06-authentication-authorization.md@5
kapsar: [FR-021, FR-022, FR-033, FR-061, SEC-001, SEC-005, SEC-006, SEC-007, SEC-011, SEC-013, SEC-015, SEC-016, SEC-017, SEC-018, SEC-019, SEC-020, SEC-021, SEC-022, SEC-023, SEC-025, SEC-027, SEC-029, SEC-030, SEC-031, SEC-100, SEC-101, ARCH-013]
onkosul: [P-03]
cikti_dosyalari:
  - supabase/migrations/20261227000300_access.sql
  - supabase/tests/000_setup.sql
  - supabase/tests/020_access.sql
---

# P-04 — Yetki kuralları ve askı kontrolü

<!-- PROMPT:BASLANGIC -->

## 1. Görev

P-03'teki tabloların RLS politikalarını, sütun izinlerini, bu politikaların kullandığı `private` yardımcı fonksiyonları ve her istekten önce çalışan askı kontrolünü yaz. Politikaları pgTAP ile test et.

## 2. Bağlam

Uygulamanın ayrı bir sunucusu yoktur; istemci veritabanıyla doğrudan konuşur. Bu yüzden kimin neyi okuyup yazabileceğini yalnız bu kurallar belirler. İstemcide düğme gizlemek güvenlik sayılmaz.

## 3. Veri modeli

Tablolar P-03'tekilerdir; yeni tablo yok.

**Yardımcı fonksiyonlar** (`private` şeması, `security definer`, `stable`, `set search_path = ''`; `execute` izni yalnız `authenticated` ve `anon`'a):

| Fonksiyon | Döndürdüğü |
|---|---|
| `private.is_active(p_user uuid default auth.uid())` | kullanıcının durumu `active` mi |
| `private.has_role(p_code text, p_user uuid default auth.uid())` | kullanıcıda bu rol var mı |
| `private.is_staff()` | çağıranda `moderator` ya da `admin` rolü var mı |
| `private.is_blocked_between(p_a uuid, p_b uuid)` | iki kullanıcıdan biri diğerini engellemiş mi |
| `private.is_party_to_listing(p_listing_id uuid)` | çağıran, ilanın herhangi bir rezervasyonunda alıcı ya da satıcı mı |
| `private.can_see_booking(p_booking_id uuid)` | çağıran SEC-030'a göre rezervasyonu görebilir mi; `bookings` okuma politikasıyla aynı kural |
| `private.is_participant(p_conversation_id uuid)` | çağıran sohbetin iki katılımcısından biri mi |
| `private.is_conversation_closed(p_conversation_id uuid)` | sohbetin iki katılımcısı arasında engelleme var mı |
| `private.report_subject(p_type public.report_target, p_id uuid)` | şikâyet edilen içeriğin sahibi: kullanıcının kendisi, ilanın sahibi, mesajı yazan, değerlendirmeyi yazan; kayıt yoksa ya da sistem mesajıysa `null` |
| `private.can_see_listing(p_listing_id uuid)` | çağıran SEC-027'ye göre ilanı görebilir mi |
| `private.turkey_today()` → date | Türkiye'deki gün: `(private.clock_now() at time zone 'Europe/Istanbul')::date`. İstemci rolleri `private.clock_now()` fonksiyonunu çalıştıramadığı için politika günü buradan alır |
| `private.tr_lower(p_text text)` | Türkçe küçük harf: önce `İ`→`i`, `I`→`ı`, sonra `lower()`; `immutable` |

## 4. İş kuralları

`reviews` ekleme politikası, çağıranın tarafı olduğu rezervasyonun `completed` olduğunu denetler. Durum için başka tablo okuyan `CHECK` yazılmaz.

### [FR-021] Değişmez defter

Her kredi hareketi `point_ledger`'a bir satır olarak yazılır.

- Defter satırı silinmez ve değiştirilmez.
- Her satır, hareketten sonraki bakiyeyi (`balance_after`) taşır.
- Kullanıcı kendi hareketlerini en yeni üstte, 20'şer görür.

### [FR-022] Krediyi yalnız fonksiyonlar değiştirir

Bakiye, defter ve emanet yalnız `SECURITY DEFINER` Postgres fonksiyonlarıyla değişir.

- İstemcinin bu verilere yazma izni yoktur.

### [FR-033] Kimler başvuramaz

Kullanıcı kendi ilanına ve aralarında engelleme olan kişinin ilanına başvuramaz.

- Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde, favorilerde ve Defter ekranında göremez.
- Tarafı olunan rezervasyonun ilanı, engelleme ya da askı olsa da rezervasyondan açılır. Moderatör ve admin, inceledikleri ilanı engelden bağımsız görür.
- Aralarında engelleme olan kişinin ilanına yapılan başvuru, durumu değişmiş ilandaki gibi reddedilir: "Bu arada durum değişti. Ekran yenilendi." (UX-007).

### [FR-061] Çözüm gizli

Bulmacanın çözümü istemciye gönderilmez.

- Çözüm, istemcinin okuyamadığı ayrı bir şemada tutulur.
- İstemciye yalnız `givens` ya da `size` + `regions` ile zorluk bilgisi gider.
- Kaynak dosyalar herkese açıktır. Çözümün uygulama dışından görülebilmesi kabul edilen bir risktir; buna karşı ek önlem alınmaz.

**İzinler.** Önce `anon` ve `authenticated` rollerinin `public` şemasındaki bütün tablo izinleri geri alınır. Sonra iki role de bütün `public` tablolarında `select` verilir; hangi satırın görüneceğini politikalar belirler ve politikası olmayan rol 0 satır görür. Yazma izinleri yalnız aşağıdaki tablodaki kadardır ve yalnız `authenticated` içindir. `service_role` rolüne `wallets`, `point_ledger` ve `escrows` dışındaki bütün `public` tablolarında `select`, `insert`, `update` ve `delete` izinleri açıkça verilir; Supabase'in varsayılan izinlerine güvenilmez. `wallets`, `point_ledger` ve `escrows` tablolarında uygulamanın bağlantı rolleri (`anon`, `authenticated`, `service_role`) için doğrudan yazma ve `truncate` izinlerini kaldır. `service_role` rolüne bu üç tabloda yalnız `select` verilir. Bu tablolardaki bütün yazmalar yetkili `SECURITY DEFINER` Postgres fonksiyonları içinden yapılır. Defter satırını güncelleyen ya da silen bir uygulama fonksiyonu yazılmaz. `private` şemasında istemci rollerine tablo izni verilmez.

| Tablo | Okuma politikası (`select`) | Yazma |
|---|---|---|
| `universities`, `departments` | herkes; oturumsuz da | yok |
| `categories`, `games`, `roles`, `economy_settings` | `authenticated` | yok |
| `profiles` | `authenticated`: bütün satırlar | `update`: yalnız kendi satırı; yalnız `full_name`, `department_id`, `class_year`, `bio`, `avatar_url` sütunları |
| `user_roles` | kendi satırları; `is_staff()` ise hepsi | yok |
| `wallets`, `point_ledger` | kendi satırları; `admin` ise hepsi | yok |
| `bookings` | alıcısı ya da satıcısı olduğu; `is_staff()` ise ayrıca `disputed` olanlar | yok |
| `escrows` | `can_see_booking(booking_id)`: rezervasyonu yukarıdaki kurala uyanlar | yok |
| `listings` | `is_staff()` ise hepsi; değilse kendi ilanları, `is_party_to_listing`, ve `active` olup sahibi askıda olmayan ve arada engelleme bulunmayanlar | `insert`: `owner_id` kendisi; `id`, `owner_id`, `type`, `category_id`, `title`, `description`, `price`, `capacity`, `delivery_mode`, `location_text` sütunları. `update`: kendi ilanı ve `removed` değil; `category_id`, `title`, `description`, `price`, `capacity`, `delivery_mode`, `location_text` sütunları |
| `reviews` | `removed_at` boş olanlar; ayrıca kendi yazdıkları | `insert`: `reviewer_id` kendisi, rezervasyon `completed`, kendisi tarafı ve `reviewee_id` diğer taraf; `booking_id`, `reviewer_id`, `reviewee_id`, `rating`, `comment` sütunları |
| `daily_puzzles` | `puzzle_date` değeri `private.turkey_today()` gününden ileri olmayanlar | yok |
| `game_plays` | kendi satırları | yok |
| `conversations` | katılımcısı olduğu | yok |
| `messages` | katılımcısı olduğu sohbetin mesajları **ve** `is_active()` | `insert`: `sender_id` kendisi, `kind` `text`, katılımcı, `is_conversation_closed` değil, `is_active()`; `id`, `conversation_id`, `sender_id`, `kind`, `body` sütunları |
| `notifications` | kendi satırları | `update`: kendi satırı; yalnız `read_at` sütunu |
| `reports` | `is_staff()` **ve** `report_subject(...)` çağıranın kendisi değil | `insert`: `reporter_id` kendisi ve `report_subject(...)` boş değil; mesaj şikâyetinde ayrıca mesajın sohbetinde katılımcı; `reporter_id`, `target_type`, `target_id`, `reason`, `details` sütunları |
| `blocks` | `blocker_id` kendisi olanlar | `insert` ve `delete`: `blocker_id` kendisi |
| `favorites` | kendi satırları | `insert` ve `delete`: kendi satırları |

- Yazma izni olmayan işlem `permission denied` (`42501`), politikanın reddettiği ekleme de `42501` hatası verir. Politikanın göstermediği satırı güncelleme ya da silme denemesi 0 satır etkiler.
- Yazanın kendi kaldırılmış değerlendirmesini okuyabilmesi, rezervasyon ekranında "Değerlendir" seçeneğinin yeniden çıkmaması içindir; listelerde kaldırılan değerlendirme gösterilmez.
- `listings`, `messages` ve `escrows` politikaları yukarıdaki yardımcıları çağırır; politika içinde başka tablonun RLS'sine takılan alt sorgu yazılmaz.

### [SEC-101] Korumalı ekranlar

Kayıt, giriş, e-posta doğrulama ve şifre sıfırlama dışındaki ekranlar oturum ister. Doğrulanmamış hesap "E-postanı doğrula" ekranına yönlendirilir; askıdaki hesap giriş yapamaz.

Askı backend erişimini derhal keser. Uygulama askıyı saptadığı ilk denetimde yerel oturumu kapatır ve giriş ekranında "Hesabın askıya alındı. Giriş yapamazsın." gösterir.

Her PostgREST veri isteğinden önce `check_request()` çalışır. Denetim oturum açarken, uygulama öne gelince, sohbet kanalı yeniden bağlanırken ve Storage yetki hatasından sonra yapılır. İstemci bunun için oturumlu `public.check_session()` çağırır. Backend askıdaki hesabı `account_suspended` ile reddeder. Canlı mesaj ve dosya politikaları askıdaki hesaba erişim vermeyi de derhal durdurur. Yalnız bağlantı hatası oturumu kapatmaz.

**Askı kontrolü.** `public.check_request()`; `security definer`. Oturumsuz istek (`auth.uid()` boş) ve `service_role` isteği geçer. Oturumdaki kullanıcının profili `suspended` ise `raise exception 'account_suspended'`. İstekten önce çalışması için migration şunu içerir:

```sql
grant execute on function public.check_request() to anon, authenticated, service_role;
alter role authenticator set pgrst.db_pre_request = 'public.check_request';
notify pgrst, 'reload config';
```

Bu ayar yalnız tablo sorgularını ve fonksiyon çağrılarını kapsar. Canlı mesajlar için `messages` politikası, profil fotoğrafları için P-07'deki dosya politikası `is_active()` denetimini ayrıca yapar.

**`public.check_session()` → bool**. Yalnız `authenticated` çağırır. Profil yoksa `forbidden`, askıdaysa `account_suspended`, etkinse `true` döner. `security definer` ve boş `search_path` kullanır. PostgREST ön denetiminden geçerken askı hatası aynı kodla döner. Bu fonksiyonu veri, sohbet ve Storage kullanan istemci servisleri SEC-101 gerektirdiğinde çağırır.

## 5. Ekranlar

Bu promptta ekran yok.

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-001] İlan oluşturma ve düzenleme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-005] Mesaj okuma | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | yalnız katılımcı olduğu |
| [SEC-006] Bakiye ve defter okuma | tümü | yalnız kendi | yalnız kendi |
| [SEC-007] Bakiye, defter ve emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon |
| [SEC-011] Şikâyet oluşturma | ✓ | ✓ | ✓ |
| [SEC-013] Bulmaca çözümü okuma | ✗ | ✗ | ✗ |
| [SEC-015] Mesaj yazma | yalnız katılımcı olduğu | yalnız katılımcı olduğu | yalnız katılımcı olduğu |
| [SEC-016] Profil düzenleme (FR-007'deki alanlar) | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-017] Üniversite, bölüm, kategori ve oyun listelerini okuma | ✓ | ✓ | ✓ |
| [SEC-018] Profil görme | ✓ | ✓ | ✓ |
| [SEC-019] Değerlendirme okuma | ✓ | ✓ | ✓ |
| [SEC-020] Değerlendirme yazma | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş | yalnız tarafı olduğu tamamlanmış iş |
| [SEC-021] Bildirim okuma ve okundu işaretleme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-022] Favori ekleme, çıkarma ve görme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-023] Engel koyma, kaldırma ve engel listesini görme | yalnız kendi | yalnız kendi | yalnız kendi |
| [SEC-025] Ekonomi ayarlarını okuma | ✓ | ✓ | ✓ |
| [SEC-027] İlan görme | tümü | tümü | `active` ilanlar (sahibi askıda olan ve aralarında engelleme olan kişinin ilanı hariç); kendi ilanları ve tarafı olduğu rezervasyonun ilanı her durumda |
| [SEC-029] Şikâyet okuma | ✓ kendisi hakkında olmayan | ✓ kendisi hakkında olmayan | ✗ kendi yazdığı dahil |
| [SEC-030] Rezervasyon ve emanet okuma | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | taraf olduğu; ayrıca itirazlı (`disputed`) olanlar | yalnız taraf olduğu |
| [SEC-031] Kullanıcı rollerini okuma | tümü | tümü | yalnız kendi |

- SEC-017'de oturumsuz okuma yalnız üniversite ve bölüm listesi içindir (kayıt formu).
- SEC-005'teki itirazlı sohbet ve şikâyet edilen mesaj, `messages` politikasıyla değil P-14'teki fonksiyonlarla okunur. Moderatör ve admin katılımcısı olmadıkları mesajı tablodan okuyamaz.

## 7. Backend iletişimi

Bu promptta istemci çağrısı yok.

## 8. Kısıtlar

- **Kullanılacak paketler:** yok; testlerde `pgtap`.
- Migration dosyası: `20261227000300_access.sql`. P-03'ün dosyaları değiştirilmez.
- Politika adları İngilizcedir ve işi söyler: `listings_select_visible`, `messages_insert_participant`.
- Test yardımcıları `supabase/tests/000_setup.sql` dosyasında `tests` şemasında durur; migration'a girmez:

| Yardımcı | İşi |
|---|---|
| `tests.create_user(p_email, p_full_name, p_roles text[])` → uuid | `auth.users` satırını kayıt bilgileriyle (`raw_user_meta_data`) ekler; kayıt trigger'ı henüz yoksa profili, rolleri ve cüzdanı kendisi oluşturur, varsa yalnız eksik rolleri tamamlar; kullanıcının üniversitesi e-postasının alan adından, bölümü o üniversitenin ilk bölümünden alınır. `p_roles` varsayılanı `{student}` |
| `tests.login(p_user)` | `request.jwt.claims`'i ayarlar ve rolü `authenticated` yapar |
| `tests.login_anon()` | rolü `anon` yapar, claims'i boşaltır |
| `tests.logout()` | rolü `postgres`'e döndürür |
| `tests.set_balance(p_user, p_amount)` | testin başlangıç bakiyesini yazar |
| `tests.create_listing(p_owner, p_type, p_price, p_capacity)` → uuid | geçerli alanlarla `active` ilan ekler |

`000_setup.sql`, `tests` şemasını yerel veritabanında kalıcı oluşturur, her çalıştırmada yeniden kurar ve yardımcıları kısa testlerle dener. Sonraki test dosyaları `begin; … rollback;` içinde çalışır ve yardımcıları kullanır.

## 9. Kapsam dışı

- Krediyi, ilan durumunu ve rezervasyonu değiştiren fonksiyonlar (P-06, P-08), moderasyon fonksiyonları (P-14), dosya politikası (P-07), canlı yayın ayarı (P-11).
- Bulmaca kaynağının herkese açık olması kabul edilen bir risktir; buna karşı ek önlem alınmaz.

**Adı geçen ama burada ya da önkoşullarda açıklanmayan kimlikler:**

- FR-007: Profil düzenleme (P-07)

## 10. Çıktı

- `supabase/migrations/20261227000300_access.sql`
- `supabase/tests/000_setup.sql`, `supabase/tests/020_access.sql`
- Bitince: test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-021 AC2] Defter satırını güncelleme ya da silme denemesi her rol için reddedilir. | pgTAP |
| 2 | [FR-022 AC1] Oturum açmış bir kullanıcının kendi bakiyesini doğrudan güncelleme denemesi reddedilir. | pgTAP |
| 3 | [FR-033 AC2] A, B'yi engellediğinde A'nın ilanları B'ye, B'nin ilanları A'ya listelenmez. | pgTAP |
| 4 | [FR-061 AC1] İstemcinin aldığı bulmaca verisinde `solution` alanı yoktur. | pgTAP |
| 5 | [FR-061 AC2] Admin dahil hiçbir rol çözüm tablosunu istemciden okuyamaz. | pgTAP |
| 6 | [FR-033] Süren rezervasyonu varken ilan sahibi tarafından engellenen kullanıcı, o rezervasyonun ilanını okuyabilir; sahibin başka ilanını okuyamaz | pgTAP |
| 7 | [T1] ROLE-STUDENT: Kendi ilanını düzenler → izin verilir | pgTAP |
| 8 | [T2] ROLE-STUDENT: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 9 | [T3] ROLE-STUDENT: Kendi bakiyesini doğrudan günceller → reddedilir (RLS) | pgTAP |
| 10 | [T4] ROLE-STUDENT: Katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 11 | [T7] ROLE-MODERATOR: İtirazsız, katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 12 | [T12] ROLE-STUDENT: Başka bir öğrencinin bakiyesini okur → sonuç dönmez (RLS) | pgTAP |
| 13 | [T23] ROLE-STUDENT: Kendi puan ortalamasını günceller → reddedilir | pgTAP |
| 14 | [T24] Oturumsuz: Üniversite ve bölüm listesini okur → izin verilir | pgTAP |
| 15 | [T25] Oturumsuz: Profil ya da ilan okur → sonuç dönmez (RLS) | pgTAP |
| 16 | [T26] ROLE-STUDENT: Başkasının bildirimini ya da favorisini okur → sonuç dönmez (RLS) | pgTAP |
| 17 | [T33] ROLE-STUDENT: Kendi yazdığı şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 18 | [T35] ROLE-STUDENT: Taraf olmadığı rezervasyonu ya da emanetini okur → sonuç dönmez (RLS) | pgTAP |
| 19 | [T36] ROLE-MODERATOR: Taraf olmadığı itirazlı rezervasyonu okur → izin verilir | pgTAP |
| 20 | [T37] ROLE-MODERATOR: Taraf olmadığı, itirazsız rezervasyonu okur → sonuç dönmez (RLS) | pgTAP |
| 21 | [T38] ROLE-STUDENT: Başkasının rolünü okur → sonuç dönmez (RLS) | pgTAP |
| 22 | [T39] ROLE-ADMIN: Başkasının ilanını düzenler → reddedilir (RLS) | pgTAP |
| 23 | [T10] ROLE-ADMIN: Defter satırını siler → reddedilir | pgTAP |
| 24 | [T11] ROLE-ADMIN: Bulmaca çözümünü istemciden okur → reddedilir | pgTAP |
| 25 | [T32] ROLE-MODERATOR: Kendisi hakkındaki şikâyeti okur → sonuç dönmez (RLS) | pgTAP |
| 26 | [SEC-101] Askıdaki kullanıcıyla `check_request()` `account_suspended` hatası verir; etkin kullanıcıda ve oturumsuz çağrıda vermez | pgTAP |
| 27 | Askıdaki kullanıcı `messages` tablosunu okuyunca sonuç dönmez | pgTAP |
| 28 | Sahibi askıda olan `active` ilan başka öğrenciye görünmez, sahibine ve moderatöre görünür | pgTAP |
| 29 | `tr_lower('İNGİLİZCE IŞIK')` sonucu `ingilizce ışık` olur | pgTAP |
| 30 | İstemci yarının tarihli bulmaca satırını okuyamaz | pgTAP |
| 31 | [FR-021 AC2] `service_role` ile mevcut bir defter satırını güncelleme ve silme denemesi reddedilir. Satır aynı kalır. | pgTAP |
| 32 | [FR-022 AC2] `service_role` dahil uygulama bağlantı rolleri kredi tablolarına doğrudan yazamaz. Yetkili fonksiyon yoluyla işlem yapılır ve defter satırı eklenir. Uygulama bağlantı rollerinin doğrudan ekleme, güncelleme, silme ve `truncate` izinleri yoktur. Yetkili fonksiyon yolunun olumlu testi P-06'dadır. | pgTAP |
| 33 | [SEC-101] `check_session()` etkin hesapta `true`, askıdaki hesapta `account_suspended`, profili olmayan oturumlu hesapta `forbidden` döndürür. Oturumsuz çağrı reddedilir. | pgTAP |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Engelleme varken başvurunun reddi (FR-033) |
| 3 | 2026-12-25 | — | FR-021 ve FR-022 sunucu rolü izinlerinde ve kabul testlerinde açıkça zorlanır |
| 4 | 2026-12-25 | D-26, D-27 | Uygulama bağlantı rolleri ve oturum denetimi |
| 5 | 2026-12-26 | D-035, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-057, D-058, D-059, D-060 | Türkiye günü ve emanet görünürlüğü yardımcıları; sunucu rolünün tablo izinleri; kalıcı test yardımcıları |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-26 — rev 6 (geri yazmadan sonra rev 7) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261227000300_access.sql`, `supabase/tests/000_setup.sql`, `supabase/tests/020_access.sql`
- **Doğrulama:** `db reset` üç migration'ı hatasız uyguladı · pgTAP: 407/407 geçti (yardımcılar 12, P-03 186, P-04 209) · `flutter analyze` temiz, `flutter test` 106/106. Kurallar 207 ayrı biçimde geçici olarak bozuldu; testler 203'ünde düştü, kalan 4 bozma sonucu değiştirmiyor. Askı kontrolü ayrıca PostgREST 16.6 ile gerçek isteklerle denendi: askıdaki hesabın açık oturumla okuması, yazması ve `check_session` çağrısı `account_suspended` ile reddedildi. Buluttaki PostgREST sürümünde henüz denenmedi.
- **Kabul kontrolü:** 33/33 (32. maddedeki yetkili fonksiyon yolunun olumlu testi P-06'dadır)
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Politikanın Türkiye gününü nereden alacağı yazmıyordu (ne) → D-057. Emanetten rezervasyona bakan yardımcı tanımlı değildi (ne) → D-058. `service_role` izinleri varsayılana bırakılmıştı (ne) → D-059. Bütün test dosyaları verilerini geri alsaydı ortak yardımcılar öteki dosyalarda bulunmazdı (ne) → D-060. `tests.create_user` sınıfı 1, bölümü ada göre ilk bölüm yapar (nasıl). `check_session` çalıştırma izni `service_role` rolünden de geri alındı; `can_see_listing` oturumsuz çağrıda ilan göstermez (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

### 2026-12-26 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261227000300_access.sql` bulut projesine hatasız uygulandı. Buluttaki 33 politika, 15 fonksiyon, tablo, sütun ve çalıştırma izinleri yereldekiyle aynı; `tests` şeması bulutta yok. Herkese açık anahtarla yalnız üniversite ve bölüm listesi okunuyor, öteki 20 tablo boş dönüyor, yazma reddediliyor. Buluttaki PostgREST'in (v17.2) isteklerden önce `check_request()` çalıştırdığı sorgu kayıtlarından görüldü. Bulutta hesap olmadığı için askıdaki hesabın reddi orada denenmedi.
- **Kabul kontrolü:** 33/33
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
