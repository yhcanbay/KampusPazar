---
id: P-17
baslik: İstatistikler
durum: aktif
rev: 6
kod_rev: 6
son_karar: D-128
kaynaklar:
  - docs/02-functional-requirements.md@33
  - docs/03-technical-architecture.md@24
  - docs/04-database-design.md@31
  - docs/05-ui-ux-guidelines.md@85
  - docs/06-authentication-authorization.md@9
  - docs/modules/admin.md@3
kapsar: [MOD-ADMIN, FR-024, FR-081, SCR-026, SEC-026, ARCH-013]
onkosul: [P-15]
cikti_dosyalari:
  - frontend/lib/models/admin_stats.dart
  - frontend/lib/screens/admin/stats_screen.dart
  - frontend/lib/screens/profile/profile_header.dart
  - frontend/lib/screens/profile/profile_screen.dart
  - frontend/lib/screens/profile/user_profile_screen.dart
  - frontend/lib/services/admin_service.dart
  - frontend/lib/widgets/section_title.dart
  - frontend/test/models/admin_stats_test.dart
  - frontend/test/screens/admin/stats_screen_test.dart
  - frontend/test/screens/profile/profile_screen_test.dart
  - frontend/test/support/fake_admin_service.dart
  - frontend/test/support/pump_app.dart
  - supabase/migrations/20261231000300_stats.sql
  - supabase/tests/130_stats.sql
---

# P-17 — İstatistikler

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Adminin sistemin genel durumunu gördüğü İstatistikler ekranını ve verisini hesaplayan `get_admin_stats()` fonksiyonunu yaz. Kredi toplamları P-06'daki `private.credit_totals()` fonksiyonundan gelir.

## 2. Bağlam

**[MOD-ADMIN]** Admin bu ekranda kullanıcı, ilan, iş ve şikâyet sayılarını ve kredi denetiminin tutup tutmadığını görür. Denetimin tutması, projenin başarı ölçütlerindendir: bütün denemelerden sonra fark 0 olmalıdır.

## 3. Veri modeli

Tablolar P-03'tedir; yalnız okunur: `profiles`, `listings`, `bookings`, `reports`, `wallets`, `escrows`, `point_ledger`.

**Dart sınıfı:** `AdminStats(userCount, activeListingCount, completedBookingCount, openReportCount, circulating, held, minted, burned)`; `difference = (circulating + held) − (minted − burned)`.

**Ortak model alanları.**

| Model | Tam yol | Türler |
|---|---|---|
| `AdminStats` | `frontend/lib/models/admin_stats.dart` | `int userCount, activeListingCount, completedBookingCount, openReportCount, circulating, held, minted, burned, difference` |

## 4. İş kuralları

### [FR-081] İstatistikler

Admin sistemin genel durumunu tek ekranda görür.

- Sayılar: kullanıcı, `active` ilan, `completed` rezervasyon, `open` şikâyet.
- Her şikâyet ayrı sayılır; aynı içerik hakkındakiler birleştirilmez. Kullanıcı sayısına doğrulanmamış ve askıdaki hesaplar, ilan sayısına askıdaki kişinin `active` ilanı da girer.
- Krediler: dolaşan (Σ bakiyeler), emanetteki (Σ `held` emanetler) ve yakılan (FR-024'teki tanımla).
- Değerler ekran açılınca ve yenilenince hesaplanır.
- Denetim eşitliğinin (FR-024) sağlanıp sağlanmadığı; sağlanmıyorsa fark.

### [FR-024] Denetim eşitliği

Sistemdeki toplam kredi her zaman hesaplanabilir ve tutarlıdır.

- Σ bakiyeler + Σ emanette tutulan = Σ üretilen − Σ yakılan.
- Üretilen: `signup_bonus`, `game_reward`, `streak_bonus` ve artı yönlü `admin_adjust`. Yakılan: kesintiler (`escrows.fee_amount` toplamı) ve eksi yönlü `admin_adjust`.
- Eşitlik testlerde ve admin istatistik ekranında doğrulanır.

**`public.get_admin_stats()` → jsonb.** Çağıran `admin` değilse `forbidden`. Alanlar: `user_count` (bütün profiller), `active_listing_count` (`active` ilanlar), `completed_booking_count`, `open_report_count` (`open` satırlar), `circulating`, `held`, `minted`, `burned`. Hepsi aynı anın verisidir (tek sorgu).

## 5. Ekranlar

### İstatistikler (SCR-026)

- **Ölçü ve hizalama:** Dört kutu iki eşit sütun, araları yatay ve dikey 10 dp. Kutu iç boşluğu yatay 12, dikey 10 dp. Bölüm satırları tam genişlik, etiket solda ve değer sağda, iç boşluk üst ve altta 9 dp. Denetim sonucu son satırın 12 dp altında simge ve metin olarak görünür.

- **Yerleşim:** Üst çubuk "İstatistikler", sağda yenile simgesi · iki sütunda dört sayı kutusu: "kullanıcı", "yayındaki ilan", "tamamlanan iş", "açık şikâyet" · "Krediler": Dolaşan, Emanette, Yakılan · "Denetim": Üretilen − yakılan, Dolaşan + emanette · onay simgesiyle "Krediler eşit".
- **Sayı kutusu:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`; sayı `text.title` `color.primary`, altında ad `text.secondary`.
- **Bölüm satırı:** ad `text.body` `color.text-secondary`, tutar "240 kredi" biçiminde `text.section` `color.primary`. Her satırın üstünde ve bölümün sonunda `color.divider` çizgi vardır.
- **Denetim sonucu:** 24 birimlik daireli onay simgesi (`check_circle_outline`) ve `space.sm` sağında "Krediler eşit"; `text.section` `color.primary`.
- **Eşitlik bozuksa:** hata simgesi ve `color.error` ile "Krediler eşit değil. Fark: 12 kredi".
- **Davranış:** Sayılar ekran açılınca, yenile simgesine basınca ve içerik aşağı çekilince hesaplanır.

- **Sınıf:** `StatsScreen` · **Erişim:** yalnız ROLE-ADMIN · **Giriş noktası:** Profil menüsünde "Yönetim" başlığı altında, "Ekonomi ayarları"nın altındaki "İstatistikler" satırı; bu prompt ekler.
- Kutuların sırası: kullanıcı ve yayındaki ilan üstte, tamamlanan iş ve açık şikâyet altta. "Krediler" ve "Denetim" `text.section` başlıklarıdır; altlarında solda ad, sağda "240 kredi" biçiminde tutar bulunan satırlar vardır.
- Fark, işaretsiz yazılır. Yenilenirken eski sayılar kalır ve yenile simgesinin yerinde dönen gösterge bulunur. Yenilenemezse eski sayılar kalır ve hata CMP-MESSAGE ile gösterilir. İlk okumada yükleniyor ve hata durumları UX-001'dir; yenile simgesi sayılar gelince görünür. Boş durum yoktur.

**Sabit görsel kabul.** P-00’daki saat ve ortak kayıtlar kullanılır.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-026 | 128 kullanıcı, 46 yayındaki ilan, 73 tamamlanan iş, 3 açık şikâyet; dolaşan 9412, emanette 615, üretilen 10258 ve yakılan 231; ikinci görüntüde dolaşan 9424, fark 12 |

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-026] İstatistikleri görme | ✓ | ✗ | ✗ |

- **İstemci:** satırı yalnız admin görür. **Backend (zorunlu):** denetim fonksiyonun içindedir.

## 7. Backend iletişimi

**Paylaşılan çağrılar.** `AdminService.fetchStats() → Future<AdminStats>`. Sekiz RPC anahtarı tam sayıdır. `difference` istemcide hesaplanır.

`AdminService`'e `fetchStats()` eklenir; `rpc get_admin_stats` çağırır.

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter`. Grafik paketi eklenmez; ekranda grafik yoktur.
- Migration dosyası: `20261231000300_stats.sql`.

## 9. Kapsam dışı

- Tarih aralığı seçme, grafik, dışa aktarma, kendiliğinden yenilenme.

## 10. Çıktı

- `supabase/migrations/20261231000300_stats.sql`, `supabase/tests/130_stats.sql`
- `lib/models/admin_stats.dart`, `lib/screens/admin/stats_screen.dart`; güncellenmiş `admin_service.dart`, `profile_screen.dart`
- Ortak parça: `lib/widgets/section_title.dart` (`SectionTitle`; "Yönetim" gibi bölüm başlığı). Profil, başkasının profili ve İstatistikler kullanır; `profile_header.dart` içinde ayrı bir başlık sınıfı bulunmaz.
- Testler: `test/screens/admin/stats_screen_test.dart`, `test/models/admin_stats_test.dart`; güncellenmiş `profile_screen_test.dart` ve `test/support/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

### [ARCH-013] Geliştiricinin yapacakları

**Başlamadan önce:** adım yok.

**Bitince:** Yerelde `npx --yes supabase@2.122.1 db reset` ve `npx --yes supabase@2.122.1 test db` hatasız bittikten sonra migration'ları bulut projesine gönder: `npx --yes supabase@2.122.1 db push`.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-081 AC1] 30 kredilik bir rezervasyon %10 kesintiyle tamamlanınca yakılan kredi 3 artar ve eşitlik sağlanmış görünür. | pgTAP |
| 2 | [FR-081 AC2] Moderatörün ve öğrencinin istatistikleri okuma denemesi reddedilir. | pgTAP |
| 3 | [FR-024] Bonus, tamamlanan, iade edilen ve itirazlı rezervasyonlardan sonra dönen toplamlarda fark 0'dır | pgTAP |
| 4 | [T27] ROLE-MODERATOR: İstatistikleri okur → reddedilir (fonksiyon) | pgTAP |
| 5 | Eşitlik sağlanınca onay simgesi ve "Krediler eşit", 12 kredilik sapmada hata simgesi ve "Krediler eşit değil. Fark: 12 kredi" görünür | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-25 | — | Modül kimliği |
| 3 | 2026-12-26 | D-033, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 4 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 5 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 6 | 2027-01-01 | D-123, D-124 | Sayıların kapsamı; tutarların ve denetim sonucunun görünümü, aşağı çekerek yenileme |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000300_stats.sql`, `supabase/tests/130_stats.sql`, `frontend/lib/` (`models/admin_stats.dart`, `services/admin_service.dart`, `screens/admin/stats_screen.dart`, `screens/profile/`, `widgets/section_title.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on üç migration'ı hatasız uyguladı · pgTAP: 1411/1411 geçti (P-17 16) · `flutter analyze` temiz, `flutter test` 948/948 · yayın APK'sı derlendi. SQL 14, Dart kodu 18 ayrı yerde geçici olarak bozuldu; SQL'dekilerin hepsi yakalandı. Dart'ta ilk denemede iki bozma kaçtı: denetim satırlarının yer değiştirmesi için test sıkılaştırıldı; kutu boyunu bozan değişiklik görünümü değiştirmiyordu, yerine gerçekten bozan bir değişiklik denendi. İkisi de yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth ve geçici PostgREST (v16.6) ile admin hesabında denendi: Profil'deki satır, sayıların sunucudakiyle aynı olması, deftere yazılmadan eklenen 12 kredinin yenile simgesiyle fark olarak çıkması, düzeltilince aşağı çekerek eşitliğin geri gelmesi, bağlantı yokken eski sayıların kalıp hata mesajının çıkması, %130 yazı boyutu. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi.
- **Kabul kontrolü:** 5/5
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Eksikler kodlamadan önce kullanıcıya soruldu (ne) → D-123, D-124. Gövdeye işlenen teknik ek (nasıl): ortak bölüm başlığı `SectionTitle`. Gövdede yazmayan ayrıntılar (nasıl): yan yana iki kutunun boyu eşittir; ekran okuyucu sayıyı ve tutarı adıyla birlikte okur; yenileme sürerken ikinci istek gönderilmez.

### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000300_stats.sql` bulut projesine hatasız uygulandı. Migration yalnız bir fonksiyon ve iznini ekler, buluttaki veriler değişmedi. Buluttaki fonksiyonun gövdesi, `security definer` ve `search_path` ayarları dosyadakiyle aynı; yalnız oturumlu kullanıcı çağırabilir. Oturum açmadan yapılan `get_admin_stats` çağrısı 401 (`42501`) döndü. Buluttaki kredi toplamlarında fark 0'dır. Ekran bulutla denenmedi.
- **Kabul kontrolü:** 5/5
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
