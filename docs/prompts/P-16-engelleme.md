---
id: P-16
baslik: Engelleme
durum: aktif
rev: 6
kod_rev: 6
son_karar: D-124
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@81
  - docs/06-authentication-authorization.md@9
  - docs/modules/moderation.md@2
kapsar: [MOD-MODERATION, FR-033, FR-052, FR-072, SCR-014, SCR-018, SCR-021, SEC-023]
onkosul: [P-11]
cikti_dosyalari:
  - frontend/lib/main.dart
  - frontend/lib/screens/chat/chat_bar.dart
  - frontend/lib/screens/chat/chat_screen.dart
  - frontend/lib/screens/moderation/block_actions.dart
  - frontend/lib/screens/moderation/blocked_users_screen.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/screens/profile/user_profile_screen.dart
  - frontend/lib/services/app_services.dart
  - frontend/lib/services/block_service.dart
  - frontend/lib/widgets/paged_list.dart
  - frontend/test/screens/chat/chat_screen_test.dart
  - frontend/test/screens/moderation/blocked_users_screen_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/screens/profile/user_profile_screen_test.dart
  - frontend/test/state/app_state_test.dart
  - frontend/test/support/fake_block_service.dart
  - frontend/test/support/fake_calls.dart
  - frontend/test/support/fake_chat_service.dart
  - frontend/test/support/pump_app.dart
  - frontend/test/widgets/app_components_test.dart
  - supabase/tests/120_blocks.sql
---

# P-16 — Engelleme

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Kullanıcı engelleme ve engeli kaldırmayı başkasının profiline ve sohbete ekle, Engellenenler ekranını yaz. Engelin etkileri (ilan görünürlüğü, başvuru, mesaj) P-04, P-08, P-09 ve P-11'de hazırdır; bu promptta veritabanı değişikliği yoktur.

## 2. Bağlam

**[MOD-MODERATION]** Engelleme, iki öğrencinin birbirinden uzak durmasını sağlar. Süren işleri durdurmaz; yalnız ilanları gizler ve sohbeti yazmaya kapatır.

## 3. Veri modeli

Tablo P-03'tedir: `blocks` (`blocker_id`, `blocked_id`, `created_at`).

## 4. İş kuralları

### [FR-072] Engelleme

Kullanıcı başka bir kullanıcıyı engeller.

- Engellenen kullanıcı engelleyenin ilanlarını göremez, ilanlarına başvuramaz ve ona mesaj gönderemez. İlan görünürlüğü iki yönlü kapanır (FR-033).
- Açık rezervasyonlar etkilenmez; sohbet salt okunur olur.
- Engelleme için onay sorulur; engeli kaldırırken sorulmaz.
- Engeli yalnız koyan kişi kaldırır. Engel kalkınca ilanlar yeniden görünür ve sohbet yazmaya açılır.

**[FR-052]** Taraflardan biri diğerini engellediğinde sohbet iki taraf için de salt okunur olur; eski mesajlar okunur.

**[FR-033]** Aralarında engelleme olan iki kullanıcı birbirinin ilanını listelerde göremez ve ilanına başvuramaz. Tarafı olunan rezervasyonun ilanı açılmaya devam eder.

## 5. Ekranlar

### Engellenenler (SCR-021)

- **Ölçü ve hizalama:** Kenar notu solda, kişi ve bölüm içerik sütununda, Kaldır sağda. Uzun ad alt satıra geçebilir. Eylem ve kişi alanı arasında 8 dp bulunur.

- **Yerleşim:** Üst çubuk "Engellenenler" · satırlar: ad, altında bölüm, sağda ikincil [Kaldır]. Kenar notu engellediğin tarihtir; en son engellenen üstte, 20'şer.
- **Davranış:** [Kaldır] onay sormaz. Mesaj: "Engel kaldırıldı."
- **Boş:** "Engellediğin kimse yok."

- **Sınıf:** `BlockedUsersScreen` · **Giriş noktası:** Profil menüsünde "Değerlendirmelerim" satırının altındaki "Engellenenler" satırı; bu prompt ekler.
- Satıra dokununca o kişinin profili (SCR-018) açılır. [Kaldır] sürerken yalnız o satırın düğmesi pasiftir; başarıda satır listeden çıkar. Boş durum simgesi `block`.

**Başkasının profili (SCR-018)**

- Üst çubuktaki üç nokta menüsüne, "Şikâyet et"in altına "Engelle" ya da (bu kişiyi kullanıcı engellediyse) "Engeli kaldır" eklenir. Menü henüz yoksa burada oluşturulur. Kendi profilinde görünmez.
- Engelleme onayı: "Bu kişi engellensin mi? Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren işleriniz devam eder." · [Engelle]. Engeli kaldırmak onay sormaz.
- Mesajlar: "Kişi engellendi." · "Engel kaldırıldı."

**Sohbet (SCR-014)**

- Üç nokta menüsüne aynı seçenek, aynı onay ve mesajlarla eklenir; işlemden sonra yazma alanı hemen kapanır ya da açılır.
- Engel varken yazma alanının yerinde "Bu sohbete mesaj yazılamıyor." yazar. Engeli koyan kişi metnin sağında ikincil [Engeli kaldır] düğmesini de görür; araları `space.sm`, ikisi dikey ortalıdır. Sığmayan metin alt satıra geçer. İki kişi birbirini engellediyse kullanıcı yalnız kendi engelini kaldırır ve sohbet kapalı kalır.
- Engel sohbet açılınca, başka ekrandan dönülünce, uygulama öne gelince, mesaj gönderimi reddedilince ve sohbet kapalıyken yeni mesaj ya da sistem kartı gelince denetlenir. Engel kalktıysa yazma alanı kendiliğinden açılır. Uygulama öne gelince ve sohbet kapalıyken mesaj gelince yapılan denetimi bu prompt ekler; ötekiler P-11'de hazırdır.

| Tetikleyici | Sistem | Hata |
|---|---|---|
| [Engelle] | `blocks` ekleme; `alreadyExists` başarı sayılır | UX-007 |
| Engeli kaldır, [Kaldır] | kendi `blocks` satırını silme; 0 satır da başarıdır | UX-007 |

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-021 | Onur Tekin ve Derya Uçar; en yeni engel Onur, ayrı boş liste ve tek satır kaldırma beklerken |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-023] Engel koyma, kaldırma ve engel listesini görme | yalnız kendi | yalnız kendi | yalnız kendi |

- **Backend (zorunlu):** P-04'teki `blocks` politikaları: yalnız `blocker_id` kendisi olan satır okunur, eklenir ve silinir. Engellenen kişi engellendiğini tablodan okuyamaz; yalnız sohbetin kapalı olduğunu görür.

## 7. Backend iletişimi

`BlockService` (`lib/services/block_service.dart`): `fetchBlocked(offset)` (`blocks` + kişinin adı ve bölümü; `created_at` azalan, eşitse `blocked_id`, 20'şer), `isBlockedByMe(userId)`, `block(userId)`, `unblock(userId)`. Liste satırı `BlockedUser` kaydıdır: `id`, `fullName`, `departmentName`, `blockedAt`.

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter`. Yeni paket ve migration yok.

## 9. Kapsam dışı

- Engellenen kişiye haber verme, süreli engel, sohbeti gizleme. Süren rezervasyonlar değişmez.

## 10. Çıktı

- `lib/services/block_service.dart`, `lib/screens/moderation/blocked_users_screen.dart`; güncellenmiş `main.dart`, `app_services.dart`, `profile_screen.dart`, `user_profile_screen.dart`, `chat_screen.dart`
- Ortak parçalar: `lib/screens/moderation/block_actions.dart` (`blockUser` onay sorup engeller, `unblockUser` onaysız kaldırır; profil, sohbet ve Engellenenler kullanır); `PagedListState.remove(id)` satırı listeden çıkarır ve sonraki sayfanın başlangıcını bir azaltır; `chat_bar.dart` içindeki `ChatNoticeBar` isteğe bağlı düğme alır.
- `supabase/tests/120_blocks.sql`; `test/screens/moderation/blocked_users_screen_test.dart`, `test/support/fake_block_service.dart`; güncellenmiş `chat_screen_test.dart`, `profile_screen_test.dart`, `user_profile_screen_test.dart`, `app_state_test.dart`, `app_components_test.dart` ve `test/support/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-072 AC1] Engelleme sırasında `accepted` olan rezervasyon teslim edilip tamamlanabilir. | pgTAP |
| 2 | [FR-072 AC2] Kullanıcı kendisini engelleyemez. | pgTAP |
| 3 | [FR-072 AC3] Engelleyen kişi engeli kaldırınca iki taraf da yeniden mesaj yazabilir; engellenen kişinin engeli kaldırma denemesi reddedilir. | pgTAP |
| 4 | [FR-033 AC2] A, B'yi engellediğinde A'nın ilanları B'ye, B'nin ilanları A'ya listelenmez. | pgTAP |
| 5 | [FR-033 AC3] Süren rezervasyonları varken A, B'yi engellerse B o rezervasyonun ilanını açabilir; aynı ilanı İlanlar listesinde göremez. | pgTAP |
| 6 | [FR-052 AC2] Engellemeden sonra iki taraf da yazamaz, eski mesajları okuyabilir. | pgTAP, elle |
| 7 | Engelleyen kişi sohbette [Engeli kaldır] düğmesini görür; engellenen kişi yalnız "Bu sohbete mesaj yazılamıyor." metnini görür | widget testi |
| 8 | [Kaldır] sonrası satır listeden çıkar ve "Engel kaldırıldı." gösterilir | widget testi |
| 9 | Sohbet kapalıyken yeni mesaj gelince ve uygulama öne gelince engel yeniden denetlenir; engel kalktıysa yazma alanı açılır, sürüyorsa kapalı kalır | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-011 | Yinelenen engellemede `alreadyExists` |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 5 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 6 | 2027-01-01 | D-121, D-122 | Engel metni ile [Engeli kaldır] yan yana; engelin yeniden denetlendiği anlar |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`services/block_service.dart`, `services/app_services.dart`, `main.dart`, `screens/moderation/`, `screens/profile/`, `screens/chat/`, `widgets/paged_list.dart`), `frontend/test/`, `supabase/tests/120_blocks.sql`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on iki migration'ı hatasız uyguladı · pgTAP: 1395/1395 geçti (P-16 37) · `flutter analyze` temiz, `flutter test` 930/930 · yayın APK'sı derlendi. SQL 13, Dart kodu 26 ayrı yerde geçici olarak bozuldu. İlk denemede Dart'ta iki bozma kaçtı (kaldırma sürerken menüden ikinci istek, engel okunmadan menüde "Engelle"); iki test eklendi ve ikisi de yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth, Realtime ve geçici PostgREST (v16.6) ile Elif'in hesabında denendi, Selin'in istekleri kendi oturumuyla betikten gönderildi: boş liste, menüden engelleme, çubuktan kaldırma, iki tarafın da engellemesi, engel kalkınca gelen mesajla alanın açılması, arka plandayken konan ve kalkan engel, başka cihazdan zaten engellenmiş kişiyi engelleme, ilanların listeden çıkması, 24 kişilik listede sayfalama, satır kaldırma ve profilden dönünce yenilenme. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi.
- **Kabul kontrolü:** 9/9. Elle madde: 6. öykünücüde (Elif'te yazma alanı kapandı, eski mesajlar göründü; Selin'in mesajını sunucu 403 ile reddetti).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** İki eksik kodlamadan önce kullanıcıya soruldu (ne) → D-121, D-122. Gövdeye işlenen teknik ekler (nasıl): `BlockedUser` kaydı, aynı anda konan engellerin sırası, ortak dosyalar. Gövdede yazmayan ayrıntılar (nasıl): düğmeli engel çubuğu yazma çubuğuyla aynı yüksekliktedir; menüdeki seçenek, engel okunana kadar görünmez; engel kalktıktan sonra durum okunamazsa yazma alanı açılır, karşı engel sürüyorsa sunucu mesajı reddeder ve alan yeniden kapanır; eski denetimin geç gelen yanıtı atılır.
