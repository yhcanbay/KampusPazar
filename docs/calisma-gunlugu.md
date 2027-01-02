# KampüsMentör: çalışma günlüğü

Promptların revizyon satırları ve her çalıştırmanın kaydı. Prompt dosyalarında tarihçe bölümü yoktur (D-131); neyin neden değiştiği [`decisions/`](decisions/) altındaki karar kayıtlarındadır.

Her prompt için iki bölüm vardır: **Revizyonlar** (rev, tarih, karar, tek cümlelik değişiklik) ve **Çalıştırmalar** (`pdd-run` kaydı). Yeni satırlar ilgili bölümün sonuna eklenir; önceki kayıtlar değiştirilmez.

## P-00 — Temel bağlam ve kodlama kuralları

Prompt: [P-00-temel.md](prompts/P-00-temel.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Metin, saat ve puan biçimi (UX-010), geri tuşu, kısa mesajın süresi |
| 3 | 2026-12-22 | D-011, D-015, D-019 | `alreadyExists` hata kodu, değerlendirme tarihinin saatsiz yazılması, Defter'den istekler açılınca filtrelerin temizlenmesi |
| 4 | 2026-12-23 | D-022 | İşlem anahtarının üretildiği an; içerik değişince ilanın güncellenmesi ve kredi düzeltmenin reddi |
| 5 | 2026-12-25 | D-26, D-27, D-28, D-31, D-32 | Yetki, oturum, yeniden deneme, görsel kabul ve yazma kapsamı |
| 6 | 2026-12-26 | D-033, D-034, D-036, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin elle yaptığı adımların kuralı (ARCH-013) |
| 8 | 2026-12-26 | D-044 | Deponun klasör yolu; ARCH-009 maddeleri tek listede |
| 9 | 2026-12-26 | D-047, D-048 | Alt menü adları tek satır; bileşenlerin yazı biçimleri ve pasif düğmenin opaklığı |
| 10 | 2026-12-26 | D-049, D-050 | Listede yenileme hatası; kenar notu, kredi, avatar ve yükleme hatasının görünümü |
| 11 | 2026-12-26 | D-056 | Yerel Supabase'i başlatma komutu |
| 12 | 2026-12-28 | D-066 | Durum kodu taşıyan Auth hatası bağlantı hatası sayılmaz |
| 13 | 2026-12-28 | D-069 | Açık pencerede işlem hatasının yeri |
| 14 | 2026-12-28 | D-070, D-072 | Fotoğraf yüklemenin süresi ve belirsiz sonucu; okunamayan dosyada askı denetimi |
| 15 | 2026-12-28 | D-074, D-075 | Profil güncellemesinin beklenmeyen hatasında fotoğraf; askıda ayrıca hata gösterilmemesi |
| 16 | 2026-12-30 | D-085 | Yan yana seçim düğmelerinin pasif görünümü; üç nokta menüsünün adı ve pasif seçeneği |
| 17 | 2027-01-01 | D-120 | Kredi düzeltmede beklenmeyen hatanın belirsiz sonuç sayılması |

### Çalıştırmalar

Bu prompt tek başına çalıştırılmaz.

## P-01 — Proje iskeleti ve Supabase bağlantısı

Prompt: [P-01-iskelet.md](prompts/P-01-iskelet.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Sekme durumunun açıklaması kısaldı; kural P-00'da |
| 3 | 2026-12-22 | D-011 | `23505` hatası `alreadyExists` koduna çevrilir |
| 4 | 2026-12-25 | D-32 | SDK ve bağımlılık çözümleme kabulü |
| 5 | 2026-12-25 | — | İskelet, modül sahipliği ve arşiv kodu kısıtları doğrudan tanımlandı |
| 6 | 2026-12-26 | D-034, D-036, D-038 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-26 | D-044, D-045 | Deponun klasör yolu; Flutter'ın kendi metinlerinin tam listesi ve Cupertino yerelleştirmesi |
| 9 | 2026-12-26 | D-046 | Metin menüsünde sığmayanları açan düğmenin adı |
| 10 | 2026-12-28 | D-066 | Durum kodu taşıyan Auth hatası bağlantı hatası sayılmaz |
| 11 | 2026-12-28 | D-070, D-072 | Çağrıya özel süre sınırı; Storage’ın `404` ve `409` yanıtları |

### Çalıştırmalar

#### 2026-12-26 — rev 8 (geri yazmadan sonra rev 9) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/` (`flutter create` iskeleti, `lib/`, `test/`, Android ayarları), `supabase/config.toml`, `supabase/.gitignore`, kök `.gitignore`
- **Doğrulama:** analiz: temiz · test: 43/43 geçti · `flutter build apk --release` tamamlandı (45,5 MB) · kilit özeti P-00 ile aynı · derleme JDK'sı JetBrains Runtime 25.0.3, Gradle 9.3.1, AGP 9.1.0
- **Kabul kontrolü:** 13/13. Elle denenen 1, 4, 5 ve 9. maddeler Android 15 öykünücüsünde (Pixel 7) denendi; gerçek telefonda denenmedi. 9. maddede internet bağlantısı, kurulum dosyasının geçici bir giriş noktasıyla derlenen sürümünde Supabase'e sorgu gönderilerek görüldü; geçici dosya silindi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Metin menüsünde sığmayanları açan düğmenin adı promptta yoktu (ne) → D-046. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları (`login`, `link`) geliştiricidedir.

#### 2026-12-26 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları ve telefonda deneme
- **Değişen dosyalar:** yok
- **Doğrulama:** Supabase CLI girişi yapıldı, depo bulut projesine bağlandı; Postgres ana sürümü 17 (17.12)
- **Kabul kontrolü:** 1, 2, 4 ve 5. maddeler Android 13 telefonda (Redmi, 360 birim genişlik) release sürümüyle denendi ve karşılandı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** 360 birim genişlikte alt menüdeki "Rezervasyon" adı, Flutter'ın varsayılan yazı biçimiyle iki satıra bölünüyor. Alt menünün yazısı P-02'nin işidir; P-02 çalıştırılırken telefonda denetlenir.

#### 2026-12-28 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-05 çalıştırılırken yapılan düzeltme
- **Değişen dosyalar:** `frontend/lib/services/supabase_call.dart`, `frontend/test/services/supabase_call_test.dart`
- **Doğrulama:** `flutter analyze` temiz; `flutter test` 196/196 geçti. Kod, D-066 ile kaydedilen değişikliği içeriyor.
- **Kabul kontrolü:** 14. madde birim testiyle karşılandı; ötekiler etkilenmedi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Supabase Auth'un `500` yanıtı bağlantı hatası olarak gösteriliyordu (ne) → D-066.

#### 2026-12-28 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): P-07 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** `frontend/lib/services/supabase_call.dart`, `frontend/test/services/supabase_call_test.dart`
- **Doğrulama:** `flutter analyze` temiz; `flutter test` 313/313 geçti. `guard()` süre sınırını parametre olarak alır, Storage'ın `404` yanıtında da oturumu denetler ve `409` yanıtını `alreadyExists` koduna çevirir (D-070, D-072).
- **Kabul kontrolü:** 6 ve 15. maddeler birim testiyle karşılandı; ötekiler etkilenmedi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-02 — Tema ve ortak bileşenler

Prompt: [P-02-tema-ve-bilesenler.md](prompts/P-02-tema-ve-bilesenler.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Tam sayı puanın yazımı; kısa mesajın süresi P-00'da |
| 3 | 2026-12-22 | D-015 | Tarihi saatsiz yazan `dayText` |
| 4 | 2026-12-25 | D-31 | Ortak sayfa ölçüleri ve görsel kabul |
| 5 | 2026-12-25 | — | Tema ve ortak bileşenlerin kullanım sözleşmesi doğrudan yazıldı |
| 6 | 2026-12-26 | D-033, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-047, D-048 | Alt menü adları tek satır; pasif düğmenin opaklığı; `PagedList` satır kimliği |
| 8 | 2026-12-26 | D-049, D-050 | Bileşen kurucularının tam değerleri; listede yenileme hatası |
| 9 | 2026-12-30 | D-085 | Yan yana seçim düğmelerinin pasif durumu |
| 10 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-26 — rev 7 (geri yazmadan sonra rev 8) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/theme/`, `frontend/lib/widgets/`, `frontend/lib/app.dart`, `frontend/lib/screens/home/home_shell.dart`, `frontend/assets/fonts/`, `frontend/pubspec.yaml`, `frontend/tool/render_launcher_icon.dart`, `frontend/test/`, Android simge ve açılış kaynakları. Kullanılmayan iki `launch_background.xml` silindi; açılış zemini doğrudan renkten gelir.
- **Doğrulama:** analiz: temiz · test: 106/106 geçti · `flutter build apk --release` tamamlandı (45,6 MB) · paket kilidinin özeti değişmedi
- **Kabul kontrolü:** 13/13. Bileşenler, geçici bir deneme ekranıyla Android 15 öykünücüsünde 360 × 800 birimde ve %130 yazı boyutunda görüldü; deneme ekranı silindi. Uygulama Android 13 telefonda (Redmi, 360 birim genişlik) açıldı: alt menü adları %100 ve %130'da tek satır, geri tuşu ve dikey kilit doğru. Simgeyi telefonda proje sahibi onayladı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Promptta olmayan görünüm ayrıntıları onaylı çizimlerden alındı (ne) → D-050. Listede yenileme hatasının sonucu yazmıyordu (ne) → D-049. Giriş alanında Flutter'ın eklediği 4 birimlik gizli pay ve klavye boşluğunun içeriğe ikinci kez bildirilmesi çalıştırma sırasında düzeltildi (nasıl). Satır yüksekliği yazı tipinin doğal değeri olan 1,3'tür (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. Karanlık kipteki Android 15 öykünücüsünde sistemin gezinme düğmeleri, uygulama koyu simge istediği hâlde soluk görünüyor; neden Android tarafındadır.

#### 2026-12-30 — rev 9 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** `frontend/lib/widgets/app_segment.dart`, `frontend/lib/theme/app_theme.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 416/416. Pasif düğmelerin opaklığı ve seçilmemesi `app_components_test.dart`, menüdeki pasif seçeneğin rengi `listing_detail_screen_test.dart` ile denetlenir (D-085).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 10`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-03 — Tablolar ve ilk veriler

Prompt: [P-03-tablolar.md](prompts/P-03-tablolar.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-016, D-018 | İtirazı admin de çözer; `avatar_url` dosya yoludur |
| 3 | 2026-12-23 | D-024, D-025 | `games.is_active` ve `escrows.resolved_by` alanlarının açıklaması |
| 4 | 2026-12-25 | — | Bildirim türleri ve payload alanları |
| 5 | 2026-12-25 | D-26, D-29, D-30 | İlan bütünlüğü, oyun sonuç alanı ve mesaj okuma sınırı |
| 6 | 2026-12-26 | D-034, D-035, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-26 | D-051, D-052, D-053 | Defter satırının saati; kategori benzersizliği; zorunlu metin ve emanet kısıtları |
| 9 | 2026-12-26 | D-054, D-055 | Kredi tablolarının yazma izni; bildirim içeriğinin denetimi |
| 10 | 2026-12-28 | D-071 | Fotoğraf yolunun biçimi |
| 11 | 2026-12-30 | D-079 | Kapasitenin üst sınırı |

### Çalıştırmalar

#### 2026-12-26 — rev 8 (geri yazmadan sonra rev 9) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261227000100_tables.sql`, `supabase/migrations/20261227000200_seed.sql`, `supabase/tests/010_tables.sql`
- **Doğrulama:** `db reset` iki migration'ı hatasız uyguladı · pgTAP: 186/186 geçti · `frontend/` değişmediği için Flutter analizi ve testleri çalıştırılmadı. Alanların türü, zorunluluğu ve varsayılanı ile bölüm listesi prompttan okunup veritabanıyla karşılaştırıldı; fark yok (24 tablo, 126 alan, 70 bölüm). Kurallar 204 ayrı biçimde geçici olarak bozuldu; testler hepsinde düştü. İlk veri dosyası ikinci kez çalıştırıldı; satır eklenmedi.
- **Kabul kontrolü:** 13/13
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Kredi tablolarının yazma izninin hangi adımda kapatılacağı yazmıyordu (ne) → D-054. Bildirim içeriğini kimin denetlediği açık değildi (ne) → D-055. `supabase start`, buluttaki PostgREST sürümünün imajı yayımlanmadığı için tamamlanmadı (ne) → D-056. Ondalıklı fiyat testte, API'deki gibi JSON'dan çevrilerek denenir; SQL içinde yazılan 10.5 değerini Postgres 11'e yuvarlar (nasıl). Queensguard testi, P-19'un `20261231000400` numaralı migration'ı uygulanana kadar oyunun pasif olmasını bekler (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-26 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; iki migration bulut projesine (Postgres 17.12) hatasız uygulandı. Buluttaki sütunlar, kısıtlar, indeksler ve ilk veriler yereldekiyle aynı. Kredi tablolarında bağlantı rollerinin yazma izni yok; herkese açık anahtarla hiçbir satır okunamıyor.
- **Kabul kontrolü:** 13/13
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2026-12-28 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-07 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; `avatar_url` kısıtı P-07'nin `20261228000300_profiles.sql` dosyasındadır.
- **Doğrulama:** pgTAP 564/564 geçti; kısıt `050_profiles.sql` ile denetlenir (D-071).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2026-12-30 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; kapasitenin üst sınırı P-09'un `20261229000200_listings.sql` dosyasındadır.
- **Doğrulama:** pgTAP 957/957 geçti; kısıt `070_listings.sql` ile denetlenir (D-079).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-04 — Yetki kuralları ve askı kontrolü

Prompt: [P-04-yetki-kurallari.md](prompts/P-04-yetki-kurallari.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Engelleme varken başvurunun reddi (FR-033) |
| 3 | 2026-12-25 | — | FR-021 ve FR-022 sunucu rolü izinlerinde ve kabul testlerinde açıkça zorlanır |
| 4 | 2026-12-25 | D-26, D-27 | Uygulama bağlantı rolleri ve oturum denetimi |
| 5 | 2026-12-26 | D-035, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-057, D-058, D-059, D-060 | Türkiye günü ve emanet görünürlüğü yardımcıları; sunucu rolünün tablo izinleri; kalıcı test yardımcıları |

### Çalıştırmalar

#### 2026-12-26 — rev 6 (geri yazmadan sonra rev 7) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261227000300_access.sql`, `supabase/tests/000_setup.sql`, `supabase/tests/020_access.sql`
- **Doğrulama:** `db reset` üç migration'ı hatasız uyguladı · pgTAP: 407/407 geçti (yardımcılar 12, P-03 186, P-04 209) · `flutter analyze` temiz, `flutter test` 106/106. Kurallar 207 ayrı biçimde geçici olarak bozuldu; testler 203'ünde düştü, kalan 4 bozma sonucu değiştirmiyor. Askı kontrolü ayrıca PostgREST 16.6 ile gerçek isteklerle denendi: askıdaki hesabın açık oturumla okuması, yazması ve `check_session` çağrısı `account_suspended` ile reddedildi. Buluttaki PostgREST sürümünde henüz denenmedi.
- **Kabul kontrolü:** 33/33 (32. maddedeki yetkili fonksiyon yolunun olumlu testi P-06'dadır)
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Politikanın Türkiye gününü nereden alacağı yazmıyordu (ne) → D-057. Emanetten rezervasyona bakan yardımcı tanımlı değildi (ne) → D-058. `service_role` izinleri varsayılana bırakılmıştı (ne) → D-059. Bütün test dosyaları verilerini geri alsaydı ortak yardımcılar öteki dosyalarda bulunmazdı (ne) → D-060. `tests.create_user` sınıfı 1, bölümü ada göre ilk bölüm yapar (nasıl). `check_session` çalıştırma izni `service_role` rolünden de geri alındı; `can_see_listing` oturumsuz çağrıda ilan göstermez (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-26 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261227000300_access.sql` bulut projesine hatasız uygulandı. Buluttaki 33 politika, 15 fonksiyon, tablo, sütun ve çalıştırma izinleri yereldekiyle aynı; `tests` şeması bulutta yok. Herkese açık anahtarla yalnız üniversite ve bölüm listesi okunuyor, öteki 20 tablo boş dönüyor, yazma reddediliyor. Buluttaki PostgREST'in (v17.2) isteklerden önce `check_request()` çalıştırdığı sorgu kayıtlarından görüldü. Bulutta hesap olmadığı için askıdaki hesabın reddi orada denenmedi.
- **Kabul kontrolü:** 33/33
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-05 — Kayıt, giriş, şifre ve test hesapları

Prompt: [P-05-kimlik-dogrulama.md](prompts/P-05-kimlik-dogrulama.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-23 | — | Çıktı listesinde `format.dart`; T24 maddesinin doğrulama yöntemi |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-27 | Kurtarma oturumu kalıcılığı ve askı yaşam döngüsü |
| 5 | 2026-12-26 | D-033, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-28 | D-062, D-063, D-064, D-065 | Yeniden kayıtta son form, sık istek, geçersiz oturum; örnek veri tablosu ve çıkış maddesinin doğrulaması |
| 8 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-28 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `screens/auth/`, `services/`, `state/`, `widgets/`, `app.dart`, `main.dart`), `frontend/test/`, `supabase/migrations/20261228000100_auth.sql`, `supabase/templates/`, `supabase/config.toml`, `supabase/tests/030_auth.sql`, `tool/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` dört migration'ı hatasız uyguladı · pgTAP: 438/438 geçti (P-05 31) · `flutter analyze` ve `dart analyze tool` temiz, `flutter test` 196/196. Kod 35 ayrı yerde geçici olarak bozuldu (12 SQL, 23 Dart); testler hepsinde düştü. Kurulum betiği yerelde art arda çalıştırıldı: dört hesap bir kez açıldı, eksik rolü tamamladı. Kayıt, doğrulama, giriş, oturum ve şifre akışları Android 13 telefonda (Redmi, 360 birim genişlik) denendi; deneme sürümü geçici bir giriş noktasıyla yerel Supabase'e ve yerel posta kutusuna bağlıydı, geçici dosya silindi. Bulut projesi ve Gmail'den gönderim denenmedi.
- **Kabul kontrolü:** 27/27. 13. maddenin elle denemesi P-07'dedir; 25 ve 27. maddeler yalnız otomatik testle doğrulandı. Süresi dolmuş kod (10 ve 14. maddeler) telefonda değil, yerel sunucuya doğrudan istekle denendi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Supabase Auth'un `500` yanıtı bağlantı hatası olarak gösteriliyordu (ne) → D-066. Adres başına istek sınırında (`over_request_rate_limit`) genel hata metni, zarf simgesinde 24 birim proje sahibinin kararıyla korundu. `verifySignup` ayrıca `temporary` alır; `AppState`'te `sessionError` ve `clearLoginNotice()` da vardır; bağlantılı metin ve geri sayan düğme `text_link.dart` ile `resend_button.dart` bileşenleridir (nasıl). `Profile.ratingAvg`, değerlendirme yokken 0'dır (nasıl). İşlem sürerken SCR-003 ve SCR-005'ten geri çıkılamaz; SCR-003, kayıt ekranının yerine açılır (nasıl). Supabase 72 bayttan uzun şifreyi reddeder ve genel hata metni görünür. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları geliştiricidedir.

#### 2026-12-28 — rev 7 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları
- **Değişen dosyalar:** yok
- **Doğrulama:** Dört migration da bulutta, kayıt trigger'ı etkin ve API rollerinin onu çalıştırma izni yok. Dört test hesabının bölümü, sınıfı ve rolleri tablodaki gibi. Proje sahibi telefondan gerçek okul e-postasıyla kayıt oldu; hesap kodla doğrulandı, profil, `student` rolü ve bakiyesi 0 olan cüzdan oluştu. Bulut 7 karakterli, yalnız harfli ve yalnız rakamlı şifreyi reddediyor; alan adı uymayan kayıtta kullanıcı oluşmuyor. Gmail'den gelen kodla şifre yenilemeyi proje sahibi denedi. Paneldeki kod süresi dışarıdan okunamadığı için denetlenmedi.
- **Kabul kontrolü:** 27/27
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Panelde kod uzunluğu ile en kısa şifre uzunluğu karıştırılmış, kod 8 haneli gelmişti; kod uzunluğu 6, şifre uzunluğu 8 yapıldı.

#### 2027-01-02 — rev 8 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 8`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-06 — Kredi ekonomisi

Prompt: [P-06-kredi-ekonomisi.md](prompts/P-06-kredi-ekonomisi.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-23 | D-022 | Aynı işlem anahtarı farklı içerikle gelince kredi düzeltmenin reddi |
| 3 | 2026-12-25 | — | Modül kimliği, ayar testi kapsamı |
| 4 | 2026-12-25 | D-26, D-28 | Kredi tabloları izinleri ve eşzamanlı düzeltme doğrulaması |
| 5 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 8 | 2026-12-28 | D-067, D-068 | Bakiye hiç okunamayınca görünüm, kredi düzeltmede olmayan hedef; bonus mesajı, bonus hatası ve ayar kaydı için kabul maddeleri |
| 9 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-28 — rev 8 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261228000200_economy.sql`, `supabase/tests/040_economy.sql`, `frontend/lib/` (`models/`, `screens/economy/`, `screens/home/home_shell.dart`, `services/`, `state/app_state.dart`, `main.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` beş migration'ı hatasız uyguladı · pgTAP: 522/522 geçti (P-06 84) · `flutter analyze` temiz, `flutter test` 245/245. Kod 58 ayrı yerde geçici olarak bozuldu (30 SQL, 28 Dart). Biri dışında hepsi yakalandı; kaçan yer için teste denetim eklendi ve o da yakalandı. Eşzamanlılık iki veritabanı oturumuyla denendi: aynı istek, farklı tutar, farklı gerekçe, farklı hedef, aynı cüzdandan iki harcama, iki bonus çağrısı. Servislerin gerçek sorguları geçici bir yerel PostgREST (v16.6) ile uçtan uca denendi; deneme verisi silindi. Ekranlar 360 × 800'de onaylı çizimle karşılaştırıldı. Telefonda ve bulut projesinde denenmedi.
- **Kabul kontrolü:** 30/30 (20. madde kod incelemesi ve eşzamanlı deneme, 24. madde eşzamanlı deneme, diğerleri otomatik test).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** UX-007, düğmeyle başlatılan işlemin hatasını kısa mesajla gösterir; açık pencerede kısa mesaj pencerenin arkasında kalıp görünmüyor. Ayar penceresi bu hatayı kendi içinde, düğmelerin üstünde gösterir (ne) → D-069. `refreshBalance()` hatayı döndürür, böylece Kredi hareketleri nedenini gösterebilir; yüklenen bonusun tutarı `AppState.signupBonus`'tadır ve bonus, kabuk açılmadan önce istenir (nasıl). Ayarlar ekranının yan boşluğu çizimde 20, ortak sayfa iskeletinde 16 birimdir; iskelet uygulandı (nasıl). Sahte servislerin ortak bölümü `test/support/fake_calls.dart`'a alındı (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-28 — rev 8 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, bulut ve telefon denemesi
- **Değişen dosyalar:** `frontend/test/screens/economy/economy_settings_screen_test.dart` (pencere hatasının yeri ve yeni denemede kalkması)
- **Doğrulama:** Proje sahibi `db push` çalıştırdı; beş migration da bulutta, yedi fonksiyonun tanımı ve izinleri yereldekiyle aynı. Bulutta (Postgres 17.12) bonus, düzeltme, ayar, yetki ve doğrudan yazma 28 adımda denendi; hepsi beklenen sonucu verdi. Deneme sonunda geri alındı, bulutta iz kalmadı. Android 13 telefonda (Redmi, 360 birim genişlik) öğrenci hesabıyla: ilk açılışta "Hoş geldin! 50 kredi hesabına yüklendi." göründü, bulutta tek `signup_bonus` satırı oluştu, bakiye 50 oldu; ikinci açılışta bonus yinelenmedi. Kredi hareketleri ve Ekonomi ayarları geçici bir giriş noktasıyla açıldı; bakiye, hareket, yerel saat ve yedi ayar doğru. Pencere klavyenin üstüne çıkıyor, sınır dışı değer alanın altında, sunucunun reddi düğmelerin üstünde gösteriliyor. Sonra asıl sürüm geri kuruldu; bulutta hiçbir ayar değişmedi. `flutter analyze` temiz, `flutter test` 245/245.
- **Kabul kontrolü:** 30/30
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Admin'in ayar kaydetmesi ve kredi düzeltmesi bulutta veritabanından denendi; uygulamadan admin hesabıyla denenmedi. Bağlantısız durum yalnız otomatik testle doğrulandı.

#### 2027-01-02 — rev 9 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 9`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-07 — Profil

Prompt: [P-07-profil.md](prompts/P-07-profil.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-014, D-015 | Bildirimden açılan kendi profili, değerlendirme tarihinin saatsiz yazılması |
| 3 | 2026-12-23 | D-024 | Kendi yazdığı değerlendirmede ve açık kayıt yokken görünmeyen bilgiler |
| 4 | 2026-12-25 | — | Modül kimliği |
| 5 | 2026-12-25 | D-27 | Storage yetki reddinden sonra askı denetimi |
| 6 | 2026-12-25 | — | Profil giriş noktaları geçerli ekran sözleşmesiyle tanımlandı |
| 7 | 2026-12-26 | D-033, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2026-12-28 | D-067, D-070, D-071, D-072, D-073 | Fotoğraf kaydının belirsiz sonucu ve süresi, yol kısıtı, okunamayan dosyada askı denetimi, ekranların eksik görünüm ve durumları, kabul maddeleri |
| 11 | 2026-12-28 | D-074, D-075 | Beklenmeyen hatada yeni fotoğrafın silinmemesi; askıda ayrıca hata mesajı çıkmaması |
| 12 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-28 — rev 10 (geri yazmadan sonra rev 11) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261228000300_profiles.sql`, `supabase/tests/050_profiles.sql`, `MainActivity.java`, `frontend/lib/` (`screens/profile/`, `services/`, `models/`, `widgets/`, `state/app_state.dart`, `home_shell.dart`, `register_screen.dart`, `main.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` altı migration'ı hatasız uyguladı · pgTAP: 564/564 geçti (P-07 42) · `flutter analyze` temiz, `flutter test` 313/313 · release APK derlendi. Kod 75 ayrı yerde geçici olarak bozuldu (22 SQL, 53 Dart). Testlerin kaçırdığı dört gerçek boşluğa test eklendi ve bozmalar yakalandı; beş bozma davranışı değiştirmiyor (ör. silmek için okuma politikası da gerekir), biri derlenmedi. Servisler yerel Auth, Storage ve geçici PostgREST (v16.6) ile uçtan uca denendi: yükleme, aynı dosyanın tekrarı, tam 2 MB, retler, silme, 45 değerlendirme, askı. Uygulama Android 15 öykünücüsünde yerel sunucuyla gezildi: seçicide vazgeçme, 2 MB + 1 bayt, uzantısı `.jpg` yapılmış GIF, yatay JPG, dikey PNG, tam 2 MB; değiştirme, kaldırma, bağlantısız kaydetme, askı, çıkış ve seçici açıkken uygulamanın ölmesi. Ekranlar 360 × 800'de ve %130 yazı boyutunda onaylı çizimle karşılaştırıldı. Deneme verisi silindi. Telefonda ve bulut projesinde denenmedi.
- **Kabul kontrolü:** 19/19
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Profil güncellemesi beklenmeyen hatayla bittiğinde de kayıt sunucuda yapılmış olabilir; prompt yalnız bağlantı hatasını ve kesin reddi yazıyor. Kod bu durumda da yeni dosyayı silmez (ne) → D-074. Askı anlaşılınca giriş ekranındaki askı metninin yanında UX-007'nin "Bir şeyler ters gitti" mesajı da çıkıyordu; `showError` askı hatasında mesaj göstermez (ne) → D-075. `AppAvatar`, fotoğraf kalkınca eski görüntüyü tutuyordu; P-02'nin bileşeni düzeltildi ve büyük fotoğrafı bellekte küçük tutar (nasıl). Storage SDK'sı indirme hatasının asıl kodunu mesajın içinde veriyor; `PhotoService` bu kodu okur (nasıl). `TextLink` isteğe bağlı simge alır (nasıl). Yan boşluk çizimde 20, ortak sayfa iskeletinde 16 birimdir; iskelet uygulandı (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-29 — rev 11 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** Proje sahibinin isteğiyle `db push --linked` çalıştırıldı; bekleyen iki migration (P-07 ve P-08) buluta uygulandı, yedi migration da bulutta. Bulutta (Postgres 17.12) fonksiyonların tanımı ve çalıştırma izinleri, politikalar, trigger'lar, fotoğraf yolu kısıtı, dosya kovası ve zamanlanmış görev salt okunur sorguyla yereldekiyle karşılaştırıldı: 87 tanımın hepsi aynı (satır sonu biçimi dışında). Telefonda ve bulutta fotoğraf yükleme denenmedi.
- **Kabul kontrolü:** 19/19
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 12 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 12`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-08 — Rezervasyon ve emanet fonksiyonları

Prompt: [P-08-rezervasyon-fonksiyonlari.md](prompts/P-08-rezervasyon-fonksiyonlari.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Engelleme varken başvurunun reddi (FR-033) |
| 3 | 2026-12-22 | D-017 | Duraklatılmış talep ilanının kabulle kapanması |
| 4 | 2026-12-23 | D-023 | Süren işi olan talep ilanının yeniden açılamaması için kabul maddesi |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-26 | Kapasite değişikliği ve kabul aynı ilan kilidinde |
| 7 | 2026-12-26 | D-035, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-29 | D-076, D-077 | İptalde dönen hata kodları, otomatik tamamlamada hata alan iş |
| 10 | 2026-12-30 | D-079 | Kapasitenin sınırları |
| 11 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-29 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261229000100_bookings.sql`, `supabase/tests/060_bookings.sql`, `supabase/tests/061_disputes.sql`, `supabase/tests/062_listing_status.sql`, `supabase/tests/063_reviews.sql`
- **Doğrulama:** `db reset` yedi migration'ı hatasız uyguladı · pgTAP: 894/894 geçti (P-08 330) · `flutter analyze` temiz, `flutter test` 313/313 (Dart kodu değişmedi). Fonksiyonlar 110 ayrı yerde geçici olarak bozuldu. İlk denemede kaçan dokuz bozmadan yedisi için teste denetim eklendi ve hepsi yakalandı; ikisi davranışı değiştirmiyor (aynı koşul ikinci bir yerde de denetleniyor). Eşzamanlılık iki veritabanı oturumuyla denendi: kabul ile kapasite düzenleme (iki sırayla), tek yere iki kabul, talepte iki kabul, çift başvuru, vazgeçme ile kabul, kapatma ile başvuru, fiyat değişikliği ile başvuru, aynı cüzdandan iki başvuru, onay ile otomatik tamamlama, ilk sohbetin iki yönden açılması, aynı kişiye iki değerlendirme ve ortak başvuranları olan iki ilanın birlikte kapatılması (12 tur). Hepsi beklenen sonucu verdi, kilitlenme olmadı. Zamanlanmış görev yerelde `pg_cron` ile kendiliğinden çalıştı ve süresi dolan işi tamamladı. Deneme verisi silindi. Bulut projesinde denenmedi.
- **Kabul kontrolü:** 52/52 (7. maddede görünmezlik RLS ile denendi; arama fonksiyonu P-09'dadır).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Prompttaki yardımcılara iki iç fonksiyon eklendi: dolu yer sayısı `private.active_booking_count`, tamamlama adımı `private.complete_booking` (nasıl). Ret sırası yazılmayan fonksiyonlarda önce yetki, sonra metin ve değer, en son durum denetlenir (nasıl). Cüzdanlar toplu işlemlerde kullanıcı kimliği sırasıyla kilitlenir; otomatik tamamlama, o anda başka bir işlemin elindeki rezervasyonu beklemez ve sonraki çalışmaya bırakır (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-29 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** Proje sahibinin isteğiyle `db push --linked` çalıştırıldı; bekleyen iki migration (P-07 ve P-08) buluta uygulandı, yedi migration da bulutta. Bulutta (Postgres 17.12) fonksiyonların tanımı ve çalıştırma izinleri, politikalar, trigger'lar, fotoğraf yolu kısıtı, dosya kovası ve zamanlanmış görev salt okunur sorguyla yereldekiyle karşılaştırıldı: 87 tanımın hepsi aynı (satır sonu biçimi dışında). Mevcut beş profil ve denetim eşitliği korundu. Otomatik tamamlama görevi bulutta etkin; ilk saat başı çalışması henüz görülmedi. Fonksiyonlar bulutta çağrılarak denenmedi.
- **Kabul kontrolü:** 52/52
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2026-12-30 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** yok; fonksiyonlar aynıdır, kapasitenin üst sınırı P-09'un `20261229000200_listings.sql` dosyasındadır.
- **Doğrulama:** pgTAP 957/957 geçti; kısıt `070_listings.sql` ile denetlenir (D-079).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 11`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-09 — İlanlar ve başvuru

Prompt: [P-09-ilanlar.md](prompts/P-09-ilanlar.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | İlan detayında durum adı ve favori düğmesi, yeni ilan formunun başlangıç değerleri |
| 3 | 2026-12-20 | D-010 | Yayınlanan ilanın detayı açılır; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yeniden denenen ilanda `alreadyExists` |
| 5 | 2026-12-23 | D-022, D-023 | İçeriği değişen ilanın yeniden gönderilmesi; "Yeniden aç" seçeneğinin pasifliği ve testi |
| 6 | 2026-12-25 | — | Modül kimliği |
| 7 | 2026-12-25 | D-26 | Kontenjan düzenlemesi ve hata metni |
| 8 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 9 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 10 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 11 | 2026-12-28 | — | `newUuid()` P-07’de yazılır |
| 12 | 2026-12-30 | D-078, D-079, D-080, D-081, D-082, D-083 | Üniversite ve bölüm parametreleri, kontenjan sınırı, kaldırılan ilanda form, liste düğmeleri, başvuruda bakiye, filtre hataları; çıktı listesi ve okuma servisleri |
| 13 | 2026-12-30 | D-084 | İstekte başvuru penceresinin başlığı; değerlendirmesi olmayan ilan sahibi |
| 14 | 2027-01-01 | D-112 | Kaldırılan ilanda "Şikâyet et" yoktur; seçeneği P-14 ekler |
| 15 | 2027-01-01 | D-126 | Kaldırılan ilanda favori düğmesi yoktur; düğmeyi P-18 ekler |
| 16 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-30 — rev 13 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261229000200_listings.sql`, `supabase/tests/070_listings.sql`, `frontend/lib/` (`screens/listings/`, `models/`, `services/`, `state/app_state.dart`, `theme/app_theme.dart`, `widgets/`, `home_shell.dart`, `screens/profile/`, `main.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` sekiz migration'ı hatasız uyguladı · pgTAP: 957/957 geçti (P-09 63) · `flutter analyze` temiz, `flutter test` 416/416. Dart kodu 57 ayrı yerde geçici olarak bozuldu; ilk denemede kaçan üçü için teste denetim eklendi ve üçü de yakalandı. Migration'ın bozulmuş sürümlerinin hepsi yakalandı. Servisler yerel Auth ve geçici PostgREST (v16.6) ile uçtan uca denendi: tekrarlanan anahtar, güncelleme, başkasının ilanı, bütün süzgeçler, "%" ve "_" araması, 45 ilanın üç sayfası, başvuru ve retleri, başvuru sayıları, durum değişiklikleri, kaldırılan ilan, askı. Uygulama Android öykünücüsünde yerel sunucuyla denendi: ilan kaydedildikten sonra yanıtı kesilen [Yayınla], içeriği değiştirilip yeniden gönderilince tek ilan ve son içerik kaldı; arama, başvuru ve klavye açıkken iki pencere. Ekranlar 360 × 800'de ve %130 yazı boyutunda görüntüyle denetlendi. Deneme verisi ve geçici sürüm silindi. Telefonda ve bulut projesinde denenmedi.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Promptta yazmayan üç görünüm ayrıntısını kullanıcı onayladı (ne) → D-085: pasif CMP-SEGMENT %40 opaktır; menüdeki pasif seçeneğin metni `color.text-secondary` rengindedir; üç nokta düğmesinin ekran okuyucu adı "Diğer seçenekler"dir. Üniversite ve bölüm okuması askı hatasını bildirmiyordu; `AuthService` düzeltildi (nasıl). Çıktı listesinde olmayan dosyalar: kategori seçenekleri ile kredi ve kontenjan metninin okunması `listing_fields.dart`'ta ortaktır; yıldız boyutu profil ekranlarından `list_item.dart`'a taşındı; `app_segment.dart` ad ve pasif durum aldı (nasıl). Veritabanı yazmayı 8 saniyede keser; bu, istemcide bağlantı hatası değil "Bir şeyler ters gitti. Tekrar dene." olarak görünür ve ilan kaydedilmez (nasıl). "Bitince" adımı (`db push`) geliştiricidedir.

#### 2026-12-30 — rev 13 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** Proje sahibinin isteğiyle `db push --linked` çalıştırıldı; bekleyen tek migration (P-09) buluta uygulandı, sekiz migration da bulutta. Fonksiyonların tanımı ve çalıştırma izinleri, tablo kısıtları ve politikalar salt okunur sorguyla yereldekiyle karşılaştırıldı: 213 tanımın hepsi aynı (satır sonu biçimi dışında). `get_listed_listings` bulutta giriş yapmış kullanıcı rolüyle çalıştı, girişsiz REST isteği reddedildi. Mevcut beş profil ve denetim eşitliği korundu; bulutta henüz ilan yok. P-08'in otomatik tamamlama görevi bulutta 17 kez hatasız çalışmış. Telefonda denenmedi.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-01 — rev 14 — elle değişiklik

- **Mod:** elle (günlük): karar D-112; kod P-14 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/listings/listing_detail_screen.dart`, `frontend/lib/widgets/info_row.dart`, `frontend/lib/widgets/more_menu.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 819/819. Başkasının ilanındaki üç nokta menüsü ve şikâyet telefonda yerel sunucuyla denendi; kaldırılan ilanda menünün görünmediğini widget testi doğrular.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-01 — rev 15 — elle değişiklik

- **Mod:** elle (günlük): karar D-126; kod P-18 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/listings/listing_detail_screen.dart`, `frontend/test/screens/listings/listing_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 982/982. Kalbin duraklatılmış ve kapalı ilanda göründüğünü, kendi ilanında ve kaldırılan ilanda görünmediğini widget testi doğrular.
- **Kabul kontrolü:** 34/34
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 16 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 16`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-10 — Rezervasyon ekranları

Prompt: [P-10-rezervasyon-ekranlari.md](prompts/P-10-rezervasyon-ekranlari.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | İtiraz nedeni ve gerekçe başlıkları |
| 3 | 2026-12-20 | D-010 | Süren ve Geçmiş bölümlerinin yüklenmesi, adımların sonu, açıklaması olmayan durumlar, [Vazgeç] |
| 4 | 2026-12-22 | D-011, D-012 | [Kabul et] ve [Tamamlandı] onayları; ikinci değerlendirmede `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-31 | Net ödeme ve kesintinin onayı |
| 7 | 2026-12-25 | — | Rezervasyon bağlantılarının ve migration düzeltmesinin sahipliği açık yazıldı |
| 8 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2026-12-30 | D-086, D-087, D-088, D-089 | Adımlar, açıklamalar, düğme görünümleri, yıldızlar, değişen durum ve Geçmiş'ten değerlendirme; kapasite ve rezervasyon kimliği alanları, çıktı listesi, dört kabul maddesi |
| 11 | 2026-12-30 | D-090 | "Kredi aktarıldı." değerlendirme penceresinin içinde |
| 12 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-30 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `screens/bookings/`, `screens/listings/listing_detail_screen.dart`, `screens/economy/ledger_screen.dart`, `screens/home/home_shell.dart`, `services/booking_service.dart`, `state/app_state.dart`, `widgets/`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 506/506. Dart kodu geçici kopyalarda 51 ayrı yerde bozuldu, testler hepsini yakaladı. `BookingService` yerel Auth ve geçici PostgREST (v16.6) ile üç hesapla uçtan uca denendi: başvuru, kabul, teslim, onay, ret, vazgeçme, itiraz ve moderatör kararı, iki tarafın değerlendirmesi, ikinci değerlendirmenin reddi, taraf olmayanın ve moderatörün okuması, ilanın kredisi ve kesinti oranı sonradan değişince rezervasyonunkinin korunması, sıralama. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla iki hesapta denendi: 50 kredilik bakiye başvuruda 20'ye indi, onayda 27 kredi geçti ve 3 kredi kesildi; kabul ederken başvuranın vazgeçmesi, Kredi hareketlerinden rezervasyona geçiş, itiraz ve karar, klavye açıkken iki pencere, %130 yazı ölçeği. Deneme verisi silindi. Gerçek telefonda denenmedi.
- **Kabul kontrolü:** 17/18 (eksik: 10. "Kredi aktarıldı." mesajı çıkıyor, ama hemen açılan değerlendirme penceresinin arkasında kaldığı için görünmüyor)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** 10. maddedeki mesajın yeri kullanıcıya soruldu (ne). Ekran okuyucu yıldızın adını ve seçili olduğunu ayrı okuyordu; test yakaladı, birleştirildi (nasıl). Promptta yazmayan teknik ayrıntılar (nasıl): `PagedList.pageSize` boş olabilir, o zaman bütün satırlar birden yüklenir; Kredi hareketleri rezervasyondan dönünce yenilenir (UX-008); düğmelerin yan yana sığıp sığmadığını `PrimaryButton.widthOf` ölçer; Geçmiş'teki "Değerlendir" ikincil metin rengindedir. `wallet_service.dart` çıktı listesindedir ama değişmedi; `ref_type` ve `ref_id` zaten okunuyordu. `test/models/booking_test.dart` listede yoktu, eklendi. Bu promptun migration'ı yoktur.

#### 2026-12-30 — rev 10 (geri yazmadan sonra rev 11) — Claude Code / Claude Opus 5.6

- **Mod:** düzeltme (bir önceki çalıştırmanın eksik kalan 10. maddesi)
- **Değişen dosyalar:** `frontend/lib/screens/bookings/booking_detail_screen.dart`, `frontend/lib/screens/bookings/review_sheet.dart`, `frontend/test/screens/bookings/booking_detail_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 506/506. Onaydan sonra açılan pencerenin görüntüsüne %100 ve %130 yazı ölçeğinde bakıldı; satır görünüyor, taşma yok. Bu değişiklikten sonra öykünücüde yeniden denenmedi, gerçek telefonda denenmedi.
- **Kabul kontrolü:** 18/18
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** "Kredi aktarıldı." mesajını değerlendirme penceresi örtüyordu (ne) → D-090: satır pencerenin içinde, sorunun üstündedir.

#### 2027-01-02 — rev 12 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 12`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-11 — Sohbet

Prompt: [P-11-sohbet.md](prompts/P-11-sohbet.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Silinen ve kaldırılan mesajlar okunmamış sayısına girmez |
| 3 | 2026-12-22 | D-011 | Yeniden gönderilen mesajda `alreadyExists` |
| 4 | 2026-12-25 | — | Modül kimliği |
| 5 | 2026-12-25 | D-27, D-30 | Askı denetimi, yeniden bağlanma ve iki alanlı okuma sınırı |
| 6 | 2026-12-26 | D-033, D-037, D-038, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 8 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 9 | 2026-12-30 | D-091, D-092, D-093, D-094, D-095, D-096, D-097 | Sohbetin görünümü, gönderim durumu, okundu koşulu, 5 saniyelik bekleme, silme onayı ve mesajın saati |
| 10 | 2026-12-31 | D-110 | Mesaj bildirimi, bütün bildirimler birden okundu işaretlenince de okundu olur |
| 11 | 2027-01-01 | D-112 | Karşı tarafın mesajına uzun basınca şikâyet penceresi doğrudan açılır; P-14 ekler |
| 12 | 2027-01-01 | D-121, D-122 | Engel metni ile [Engeli kaldır] yan yana; engelin yeniden denetlendiği anlar. Kodunu P-16 yazar |
| 13 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-30 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261230000100_chat.sql`, `supabase/tests/080_chat.sql`, `frontend/lib/` (`models/`, `services/chat_service.dart`, `screens/chat/`, `screens/bookings/booking_detail_screen.dart`, `screens/home/home_shell.dart`, `state/app_state.dart`, `widgets/`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` dokuz migration'ı hatasız uyguladı · pgTAP: 1038/1038 geçti (P-11 81) · `flutter analyze` temiz, `flutter test` 590/590. SQL 25, Dart kodu 24 ayrı yerde geçici olarak bozuldu; Dart'ta ilk denemede kaçan iki bozma (5 saniyelik bekleme, arka planda okunmama) için testler düzeltildi ve hepsi yakalandı. `ChatService` ve `ChatMessages` yerel Auth, Realtime ve geçici PostgREST (v16.6) ile üç hesapla uçtan uca denendi: aynı mikrosaniyeli 70 mesajın sayfaları, okuma sınırı, canlı mesaj ve silme, katılımcı olmayana olay gitmemesi, bağlantı kesikken gelen 65 mesaj, aynı kimlikle yeniden gönderme, engel. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla Elif'in hesabında denendi; Selin'in mesajları veritabanından yazıldı: rozet, canlı mesaj, bağlantı kesikken gönderme ve yeniden bağlanma, silme, arka plana geçip dönme, karttan rezervasyona ve sohbete geçiş, 70'ten uzun liste, engel, boş liste, klavye, %130 yazı ölçeği. Deneme verisi silindi. Migration buluta gönderilmedi, gerçek telefonda denenmedi.
- **Kabul kontrolü:** 26/27 (eksik: 4. iki telefonla elle denenecek)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** Abonelik, kütüphanenin "replication" olayıyla değil `postgres_changes` olayıyla hazır sayılır; yeni başlatılan yerel sunucuda ikisinin arasında 1,5 saniye ölçüldü (nasıl). Öykünücüde görülen iki kusur düzeltildi (nasıl): başka ekrandan dönünce klavye kendiliğinden açılıyordu; yukarıda okurken gelen ilk mesajın üstündeki aralık 10 yerine 14 birimdi. Mesaj listesi ayrı dosyaya alındı ve çıktı listesine eklendi. Promptta yazmayan teknik ayrıntılar (nasıl): gönderilen mesajlar sunucuya sırayla gider; gönderilemeyen mesajlar listenin sonunda durur; engelli sohbette kullanıcı kendi eski mesajını silebilir, çünkü silmede engel koşulu yoktur; okundu işaretlenemezse sonraki mesajda ya da ekrana dönünce yeniden denenir; mesaj saati trigger'ı sohbet satırını kilitler, aynı sohbete aynı anda yazılan iki mesaj sırayla kaydedilir.

#### 2026-12-30 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): "Bitince" adımı, buluta gönderme
- **Değişen dosyalar:** yok
- **Doğrulama:** `migration list` çıktısında dokuz migration da hem yerelde hem bulutta görünüyor; P-11'inki dahildir. Bulut tanımları yereldekiyle ayrıca karşılaştırılmadı, telefonda denenmedi.
- **Kabul kontrolü:** 26/27 (eksik: 4. iki telefonla elle denenecek)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** yok

#### 2026-12-31 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): karar D-110
- **Değişen dosyalar:** yok
- **Doğrulama:** Kod, D-110 ile yazılan kurala zaten uygundur: bildirimi okundu yapma izni P-04'te vardır, yeni mesaj bildirimi yalnız okunmamış bildirim yoksa yazılır. İşlemin kendisi P-13'tedir.
- **Kabul kontrolü:** 26/27 (eksik: 4. iki telefonla elle denenecek)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-01 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): karar D-112; kod P-14 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/chat/` (`chat_screen.dart`, `chat_messages.dart`, `message_list.dart`, `message_bubble.dart`, `system_message_card.dart`, `message_source.dart`, `chat_bar.dart`), `frontend/lib/models/message.dart`, `frontend/test/screens/chat/chat_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 819/819. Karşı tarafın mesajına uzun basınca pencerenin doğrudan açılması ve üç nokta menüsü telefonda yerel sunucuyla denendi. Gün ayırıcısı mesaj listesine taşındı; görünümü değişmedi.
- **Kabul kontrolü:** 26/27 (eksik: 4. iki telefonla elle denenecek)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-01 — rev 12 — elle değişiklik

- **Mod:** elle (günlük): karar D-121, D-122; kod P-16 ile yazıldı
- **Değişen dosyalar:** `frontend/lib/screens/chat/` (`chat_screen.dart`, `chat_bar.dart`), `frontend/test/screens/chat/chat_screen_test.dart`, `frontend/test/support/fake_chat_service.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 930/930. Engel çubuğu ve engelin iki yeni denetim anı öykünücüde yerel sunucuyla denendi.
- **Kabul kontrolü:** 26/27 (eksik: 4. iki telefonla elle denenecek)
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 13 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 13`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-12 — Günlük oyunlar ve Sudoku

Prompt: [P-12-gunluk-oyunlar.md](prompts/P-12-gunluk-oyunlar.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Rakam tuşuna yeniden basma, yanlış tahtanın yeniden gönderilmemesi |
| 3 | 2026-12-22 | D-013 | Serinin tamamlandığı gün sonraki bulmacada seri cümlesi yazmaz |
| 4 | 2026-12-22 | D-020 | Serinin tamamlandığı gün ödül sınırı metni seriden söz etmez |
| 5 | 2026-12-25 | — | Modül kimliği, onaylı zorluk sınırı ve ödül değişikliğinin kabul testi |
| 6 | 2026-12-25 | D-29 | Etkin oyun sözleşmesi ve değişmez ilk kazanma yanıtı |
| 7 | 2026-12-26 | D-033, D-035, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2026-12-31 | D-098, D-099, D-100, D-101, D-102, D-103, D-104, D-105, D-106 | Saatlik yeniden deneme, bozuk çözüm denetimi, gün değişimi, seri ve ödül metinleri, dolu tahtaya dönüş, geri tuşu, erişilebilirlik ve çizim ölçüleri |
| 11 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-31 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261230000200_games.sql`, `supabase/functions/fetch-daily-puzzles/index.ts`, `supabase/tests/090_games.sql`, `supabase/config.toml`, `frontend/lib/` (`models/`, `services/`, `screens/games/`, `widgets/format.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on migration'ı hatasız uyguladı · pgTAP: 1115/1115 geçti (P-12 77) · `flutter analyze` temiz, `flutter test` 664/664. SQL 40, Dart kodu 35 ayrı yerde geçici olarak bozuldu; ilk denemede SQL'de dört, Dart'ta bir bozma kaçtı, testler güçlendirildi ve hepsi yakalandı. Edge Function yerelde gerçek kaynak dosyalarıyla ve sahte yanıtlarla denendi: 401 ve 400 yanıtları, ikinci çağrıda yeniden istek gitmemesi, bir adres bozukken ötekilerin kaydedilmesi, `expert` zorluk, çözümünde 0 bulunan ve `givens` ile uyuşmayan dosya, Vault ile `request_puzzles` üzerinden bütün zincir. `GameService` yerel Auth ve geçici PostgREST ile denendi: yanlış ve doğru çözüm, bağlantı kopunca yeniden gönderme, dünün bulmacası, ertesi günün ve çözümün görünmemesi, kapatılan oyun. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla oynandı: iki bulmacanın çözülmesi, not, tekrar eden rakam, uygulama kapatılıp yarım tahtaya dönüş, bağlantı kesikken gönderme, serinin tamamlandığı gün, eksik bulmaca, 360 birim genişlik ve %130 yazı ölçeği. Oyunlar ekranına Defter'den giriş P-13'te geldiğinden ekran geçici bir başlangıç dosyasıyla açıldı; dosya silindi. Deneme verisi silindi. Migration buluta gönderilmedi, Edge Function yayımlanmadı, gerçek telefonda denenmedi.
- **Kabul kontrolü:** 37/37
- **Sonuç:** başarılı
- **Sapmalar ve düzeltmeler:** Öykünücüde ve görüntülerde bulunan üç kusur düzeltildi (nasıl): kutu çizgisi ince çizgilerle kesiştiği yerde çentikliydi; bulmaca çözülünce kazanma penceresinin arkasında [Tekrar gönder] beliriyordu; çözülen bulmaca saklanan tahtaların temizliğinde telefonu paylaşan öteki kullanıcının tahtasını da siliyordu. Promptta yazmayan teknik ayrıntılar (nasıl): uygulama yalnız ekranı olan oyunları listeler, Queensguard P-19'da eklenir; boş tahta saklanmaz, "Yarım kaldı" saklanan tahta varsa yazar; 9×9 hücresi tam sayı ölçüdedir ve geniş ekranda büyür, Mini Sudoku aynı dış ölçüyü paylaşır; notların hücredeki yeri sabittir; kazanma penceresindeki daireyi ekran okuyucu okumaz, tutarı cümle söyler. "Henüz doğru değil" mesajı, bulmacaların tek çözümü olduğu için gerçek bulmacalarla görülmez; widget testiyle doğrulandı. İstek sırasında kopan bağlantı (sunucuya ulaşıldıktan sonra kapanan) P-00'daki eşlemeye göre "Bir şeyler ters gitti. Tekrar dene." yazar; bağlantı hiç kurulamazsa bağlantı mesajı çıkar.

#### 2026-12-31 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımları ve telefonda deneme
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` ve `functions deploy` proje sahibinin isteğiyle çalıştırıldı; `20261230000200_games.sql` bulut projesine hatasız uygulandı. Buluttaki fonksiyonlar, çalıştırma izinleri, eklentiler, zamanlanmış görevler ve etkin oyunlar yereldekiyle aynı. Gizli değeri proje sahibi panelden girdi (`CRON_SECRET`, Vault `cron_secret`); proje adresi Vault'a `project_url` adıyla yazıldı. Gizli değer olmadan yapılan çağrı 401 döndü. `private.request_puzzles` ile 31 Aralık'ın Sudoku ve Mini Sudoku dosyaları indi, çözümleriyle kaydedildi. Uygulamanın yayın sürümü gerçek telefonda (Android 13, 360 birim genişlik) bulutla denendi: Oyunlar listesi, yarım bırakılan Mini Sudoku'nun uygulama kapatılıp açılınca aynen gelmesi, çözülünce kazanma penceresi; deftere 2 kredi `game_reward` yazıldı, bakiye 50'den 52'ye, seri 1'e çıktı. Zamanlanmış görevlerin kendiliğinden bulmaca getirmesi henüz görülmedi; ilki 23.00'te ertesi gün için çalışır.
- **Kabul kontrolü:** 37/37
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 11`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-13 — Defter ekranı ve bildirimler

Prompt: [P-13-defter-ve-bildirimler.md](prompts/P-13-defter-ve-bildirimler.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-014, D-019 | Değerlendirme bildiriminin açtığı görünüm, istekler açılınca filtrelerin temizlenmesi |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-29, D-30 | Defter etkin oyun kümesi ve mesaj bildirim sınırı |
| 5 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 7 | 2026-12-30 | D-078 | `fetchDepartmentRequests` bölüm parametresini kullanır |
| 8 | 2026-12-31 | D-102 | Seri bonusu 0 iken bulmaca satırının metni |
| 9 | 2026-12-31 | D-107, D-108, D-109, D-110, D-111 | Bulmaca satırının bütün durumları, yeni günde yenileme, bildirimin beklemeden açılması, hepsini okundu işaretlemenin sınırı, ekran okuyucu |
| 10 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2026-12-31 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`models/`, `services/`, `state/app_state.dart`, `screens/home/`, `screens/notifications/`, `widgets/notification_bell.dart`, `format.dart`, `list_item.dart`, `margin_row.dart` ve zil eklenen dört sekme ekranı), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır. Veritabanı değişmedi.
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 729/729 · pgTAP: 1115/1115 geçti (SQL değişmedi). Dart kodu 49 ayrı yerde geçici olarak bozuldu; ilk denemede dört bozma kaçtı (profilin yenilenmesi, görünmeyen sekmenin yeni günde yenilenmesi, zilden çıkınca sayının yenilenmesi, zildeki sayının iki kez okunması), testler güçlendirildi ve hepsi yakalandı. `NotificationService` ve `HomeService` yerel Auth ve geçici PostgREST ile denendi: her bildirim, uygulamanın kullandığı fonksiyonlarla doğuruldu; alt satırlar, kaldırılan değerlendirme, okunma saatinin veritabanından gelmesi, görünen en yeni bildirimden bir mikrosaniye sonra gelenin okunmamış kalması, başkasının bildirimi, aynı saatli bildirimlerde sayfalama, haftanın pazartesi 00.00 sınırı. Uygulama Android öykünücüsünde (Pixel 7) yerel sunucuyla kullanıldı: Defter, bildirimden açılan ekranlar, sohbet okununca bildirimin kapanması, sohbetten çıkınca gelen mesajın yeni bildirimi, hepsini okundu işaretleme, bağlantı kesikken bildirime dokunma ve yenileme, 320 birim genişlik ve %130 yazı ölçeği. Yeni günde öne gelme yalnız widget testiyle doğrulandı. Deneme verisi silindi. Gerçek telefonda denenmedi.
- **Kabul kontrolü:** 20/20
- **Sonuç:** başarılı
- **Sapmalar ve düzeltmeler:** Öykünücüde bulunan bir kusur düzeltildi (nasıl): ekran okuyucu "Bölümünden istekler" başlığını düğmelerden önce, haftalık satırla birlikte okuyordu. Promptta yazmayan teknik ayrıntılar (nasıl): `AppState` içindeki bakiye ve iki sayı aynı sınıfla okunur, geç gelen eski yanıt atılır; okunma saatini telefon değil Postgres verir; dokunulan bildirim, yanıt beklenmeden okunmuş görünür, istek başarısız olursa geri döner; Defter'deki zil, öteki sekmelerin üst çubuğundaki zille aynı hizadadır; liste satırının başlığı da "★" karakterini simge olarak çizer; sohbet ve Sudoku ekranları bakiye yerine bütün sayıları yeniler. Önceki promptların testleri, Defter açılışta veri okuduğu ve üst çubuklara zil geldiği için uyarlandı; doğruladıkları davranış değişmedi. 320 birim genişlikte ve %130 yazıda "Yeni değerlendirme: ★ 5" başlığında puan alt satıra geçebilir; metin kesilmez.

#### 2026-12-31 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): telefonda deneme ve düzeltme
- **Değişen dosyalar:** `frontend/lib/theme/app_theme.dart`, `frontend/lib/screens/chat/chat_screen.dart`, `frontend/test/screens/notifications/notifications_screen_test.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 729/729. Uygulamanın yayın sürümü gerçek telefonda (Android 13, 360 birim genişlik) bulutla denendi: Defter'in boş bölüm görünümü ve bulmaca satırı, bulmaca çözülünce bakiyenin yenilenmesi, beş sekmedeki zil, Bildirimler'in boş görünümü, [Yardım iste] ve [İstekleri gör]. Bulutta başka kullanıcının ilanı ve bildirim olmadığından dolu listeler telefonda görülmedi; onlar öykünücüde yerel sunucuyla denenmiştir.
- **Kabul kontrolü:** 20/20
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Telefonda bulunan bir kusur düzeltildi (nasıl): okunmamış bildirim yokken pasif olan "Hepsini okundu işaretle" simgesi etkin gibi görünüyordu. Pasif simge düğmesi artık öteki düğmeler ve sohbetteki gönder simgesi gibi %40 opaktır; kural ortak temaya alındı.

#### 2027-01-02 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 10`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-14 — Şikâyet, itiraz ve askıya alma

Prompt: [P-14-moderasyon.md](prompts/P-14-moderasyon.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Şikâyet ve itiraz listeleri sayfalara bölünmez |
| 3 | 2026-12-20 | D-010 | İçerik kaldırma ve askı birlikteyse tek onay; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yinelenen şikâyette `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-25 | D-27, D-30, D-31 | Askı bildirimi, itiraz sohbeti imleci ve karar onayı |
| 7 | 2026-12-26 | D-033, D-036, D-037, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 8 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 9 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 10 | 2027-01-01 | D-112, D-113, D-114, D-115, D-116 | Şikâyet penceresinin açılışı, sayı ve ad biçimleri, değerlendirme kartında puan, kalkan içeriğin ve çözülmüş itirazın ekranı |
| 11 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000100_moderation.sql`, `supabase/tests/100_moderation.sql`, `supabase/tests/101_suspension.sql`, `frontend/lib/` (`models/`, `services/`, `screens/moderation/`, `screens/chat/`, `screens/listings/listing_detail_screen.dart`, `screens/profile/`, `widgets/`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on bir migration'ı hatasız uyguladı · pgTAP: 1296/1296 geçti (P-14 181) · `flutter analyze` temiz, `flutter test` 819/819. SQL 60, Dart kodu 53 ayrı yerde geçici olarak bozuldu; Dart'ta ilk denemede dört bozma kaçtı (kaydedilirken seçimin değişmesi, birden çok şikâyette hangi kimliğin gönderildiği, yoldaki yenilemenin iki denetimi), testler güçlendirildi ve hepsi yakalandı. SQL'de kaçanlar için test eklendi; kalanlar davranışı değiştirmeyen bozmalardı. Uygulama gerçek telefonda (Android 13, 360 birim genişlik) yerel Auth, Realtime, Storage ve geçici PostgREST (v16.6) ile denendi: dört yerden şikâyet, ikinci şikâyetin reddi, "Diğer"de zorunlu ayrıntı, iki sekme ve sayılar, 40'tan çok mesajlı itiraz sohbeti, kredinin aktarılması (27 ve 3), mesajın kaldırılması, başka moderatörün aynı anda verdiği karar, ilanı kaldırıp askıya alma (üç şikâyet birden kapandı, iki işin kredisi döndü), zaten askıdaki hesabın şikâyeti. Öykünücüde (Pixel 7, %130 yazı) admin hesabıyla: moderatörü askıya alma onayı, göndereni silmiş mesaj, duraklatılmış ilan, kalkmış ilan, kredinin iadesi. Deneme verisi silindi. Bulutla denenmedi; migration buluta gönderilmedi.
- **Kabul kontrolü:** 40/40. Elle maddeler: 20. ve 21. telefonda (askıdaki hesabın girişi ve açık oturumdaki ilk isteği reddedildi, oturum kapandı); 40. telefonda ve öykünücüde (askıdan sonraki canlı mesaj gelmedi, sohbet yeniden bağlanırken giriş ekranı askı metniyle açıldı, fotoğraf yüklemesi 403 ile reddedildi; fotoğraf yüklemesi uygulama arayüzünden değil doğrudan istekle denendi).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Beş eksik kodlamadan önce kullanıcıya soruldu (ne) → D-112…D-116. Test sırasında bulunan kusur düzeltildi (nasıl): gerekçe alanı ekranın altındayken "Gerekçe yaz." görünmüyor, düğme çalışmıyor sanılıyordu; liste artık alana kayar. Gövdeye işlenen teknik ekler (nasıl): iki yardımcı SQL fonksiyonu, `get_reported_message`'ın `sender_id` sütunu, `fetchDispute`, `fetchContent` ve `fetchAccount`, ekranların gerçek parametreleri, ortak dosyalar. Gövdede yazmayan ayrıntılar (nasıl): silinen ya da kaldırılan mesaja uzun basınca bir şey olmaz, çünkü şikâyet edilecek metin kalmamıştır; kullanıcı kartı profil ekranının başlığıyla çizilir; karar kaydedilirken seçim değişmez ve ekran yenilenmez; `UserProfileScreen` `AppState` alır.

#### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000100_moderation.sql` bulut projesine hatasız uygulandı. Migration yalnız fonksiyon ve izin ekler, buluttaki veriler değişmedi. Buluttaki sekiz fonksiyonun gövdesi, `security definer` ve `search_path` ayarları dosyadakiyle aynı; beşini yalnız oturumlu kullanıcı çağırabilir, üç özel fonksiyon istemciye kapalıdır. Ekranlar bulutla denenmedi.
- **Kabul kontrolü:** 40/40
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 11`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-15 — Kullanıcı yönetimi

Prompt: [P-15-kullanici-yonetimi.md](prompts/P-15-kullanici-yonetimi.md)

### Revizyonlar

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
| 9 | 2027-01-01 | D-117, D-118, D-119, D-120 | Pencere içinde başarı mesajı, admin hesabının rolü, kısa arama ve boş liste metinleri, düzeltmenin belirsiz sonucu |
| 10 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-01 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000200_users.sql`, `supabase/tests/110_users.sql`, `frontend/lib/` (`models/`, `services/`, `screens/admin/`, `state/app_state.dart`, `widgets/`), `frontend/android/` (`PendingAdjustmentStore.java`, `MainActivity.java`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on iki migration'ı hatasız uyguladı · pgTAP: 1358/1358 geçti (P-15 62) · `flutter analyze` temiz, `flutter test` 890/890 · yayın APK'sı derlendi. SQL 31, Dart kodu 50 ayrı yerde geçici olarak bozuldu. İlk denemede SQL'de bir (Türkçe ad sırası), Dart'ta bir (pencere kapanırken gelen yanıt) bozma kaçtı; testler güçlendirildi ve ikisi de yakalandı. Dart'ta kalan bir bozma davranışı değiştirmiyordu. Uygulama öykünücüde (Pixel 7) yerel Auth, Realtime, Storage ve geçici PostgREST (v16.6) ile denendi: iki admin ve bir moderatör hesabı, arama ve süzgeçler, e-postayla arama, tek harf, moderatör yapma, askıya alma, admin hesabının penceresi, %130 yazıda moderatör görünümü, kredi ekleme ve çıkarma. Bekleyen düzeltme üç durumda denendi: bağlantı kesikken gönderme, sunucunun zaman aşımı, gönderirken uygulamanın öldürülmesi (sunucu uyguladı, uygulama yanıtı almadı). Üçünde de bakiye bir kez değişti. Gerekçe, işlem anahtarı ve e-posta cihaz loglarında aranıp bulunmadı. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi; migration buluta gönderilmedi.
- **Kabul kontrolü:** 30/30. Elle madde: 26. öykünücüde (uygulama öldürülüp açılınca düzeltme aynı anahtarla geldi; çıkıştan sonra kayıt cihazda kaldı, öteki adminin penceresi boş açıldı). Aynı maddenin "cihazda saklanamazsa fonksiyon çağrılmaz" bölümü yalnız widget testiyle denendi.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Dört eksik kodlamadan önce kullanıcıya soruldu (ne) → D-117…D-120. Gövdeye işlenen teknik ekler (nasıl): `removePendingAdjustment`'ın kaydın kendisini alması, kaydın yedeğe girmeyen klasörde durması, ortak dosyalar. Gövdede yazmayan ayrıntılar (nasıl): dosya yazıldıktan sonra geri okunup karşılaştırılır, çünkü `AtomicFile.finishWrite` hatayı bildirmez; uygulanmış düzeltmenin kaydı silinememişse sonraki açılışta pencere sonucu öğrenip kendiliğinden kapanır; pencere açıkken moderatör olan hesapta moderatör hiçbir düğme görmez.

#### 2027-01-01 — rev 9 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000200_users.sql` bulut projesine hatasız uygulandı. Migration yalnız fonksiyon ve izin ekler, buluttaki veriler değişmedi. Buluttaki iki fonksiyonun gövdesi, `security definer` ve `search_path` ayarları dosyadakiyle aynı; ikisini de yalnız oturumlu kullanıcı çağırabilir. Oturum açmadan yapılan `search_users` çağrısı 401 (`42501`) döndü. Ekranlar bulutla denenmedi.
- **Kabul kontrolü:** 30/30
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 10`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-16 — Engelleme

Prompt: [P-16-engelleme.md](prompts/P-16-engelleme.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-22 | D-011 | Yinelenen engellemede `alreadyExists` |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 5 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 6 | 2027-01-01 | D-121, D-122 | Engel metni ile [Engeli kaldır] yan yana; engelin yeniden denetlendiği anlar |
| 7 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`services/block_service.dart`, `services/app_services.dart`, `main.dart`, `screens/moderation/`, `screens/profile/`, `screens/chat/`, `widgets/paged_list.dart`), `frontend/test/`, `supabase/tests/120_blocks.sql`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on iki migration'ı hatasız uyguladı · pgTAP: 1395/1395 geçti (P-16 37) · `flutter analyze` temiz, `flutter test` 930/930 · yayın APK'sı derlendi. SQL 13, Dart kodu 26 ayrı yerde geçici olarak bozuldu. İlk denemede Dart'ta iki bozma kaçtı (kaldırma sürerken menüden ikinci istek, engel okunmadan menüde "Engelle"); iki test eklendi ve ikisi de yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth, Realtime ve geçici PostgREST (v16.6) ile Elif'in hesabında denendi, Selin'in istekleri kendi oturumuyla betikten gönderildi: boş liste, menüden engelleme, çubuktan kaldırma, iki tarafın da engellemesi, engel kalkınca gelen mesajla alanın açılması, arka plandayken konan ve kalkan engel, başka cihazdan zaten engellenmiş kişiyi engelleme, ilanların listeden çıkması, 24 kişilik listede sayfalama, satır kaldırma ve profilden dönünce yenilenme. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi.
- **Kabul kontrolü:** 9/9. Elle madde: 6. öykünücüde (Elif'te yazma alanı kapandı, eski mesajlar göründü; Selin'in mesajını sunucu 403 ile reddetti).
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** İki eksik kodlamadan önce kullanıcıya soruldu (ne) → D-121, D-122. Gövdeye işlenen teknik ekler (nasıl): `BlockedUser` kaydı, aynı anda konan engellerin sırası, ortak dosyalar. Gövdede yazmayan ayrıntılar (nasıl): düğmeli engel çubuğu yazma çubuğuyla aynı yüksekliktedir; menüdeki seçenek, engel okunana kadar görünmez; engel kalktıktan sonra durum okunamazsa yazma alanı açılır, karşı engel sürüyorsa sunucu mesajı reddeder ve alan yeniden kapanır; eski denetimin geç gelen yanıtı atılır.

#### 2027-01-02 — rev 7 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 7`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-17 — İstatistikler

Prompt: [P-17-istatistikler.md](prompts/P-17-istatistikler.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-25 | — | Modül kimliği |
| 3 | 2026-12-26 | D-033, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 4 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 5 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 6 | 2027-01-01 | D-123, D-124 | Sayıların kapsamı; tutarların ve denetim sonucunun görünümü, aşağı çekerek yenileme |
| 7 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000300_stats.sql`, `supabase/tests/130_stats.sql`, `frontend/lib/` (`models/admin_stats.dart`, `services/admin_service.dart`, `screens/admin/stats_screen.dart`, `screens/profile/`, `widgets/section_title.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** `db reset` on üç migration'ı hatasız uyguladı · pgTAP: 1411/1411 geçti (P-17 16) · `flutter analyze` temiz, `flutter test` 948/948 · yayın APK'sı derlendi. SQL 14, Dart kodu 18 ayrı yerde geçici olarak bozuldu; SQL'dekilerin hepsi yakalandı. Dart'ta ilk denemede iki bozma kaçtı: denetim satırlarının yer değiştirmesi için test sıkılaştırıldı; kutu boyunu bozan değişiklik görünümü değiştirmiyordu, yerine gerçekten bozan bir değişiklik denendi. İkisi de yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth ve geçici PostgREST (v16.6) ile admin hesabında denendi: Profil'deki satır, sayıların sunucudakiyle aynı olması, deftere yazılmadan eklenen 12 kredinin yenile simgesiyle fark olarak çıkması, düzeltilince aşağı çekerek eşitliğin geri gelmesi, bağlantı yokken eski sayıların kalıp hata mesajının çıkması, %130 yazı boyutu. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi.
- **Kabul kontrolü:** 5/5
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Eksikler kodlamadan önce kullanıcıya soruldu (ne) → D-123, D-124. Gövdeye işlenen teknik ek (nasıl): ortak bölüm başlığı `SectionTitle`. Gövdede yazmayan ayrıntılar (nasıl): yan yana iki kutunun boyu eşittir; ekran okuyucu sayıyı ve tutarı adıyla birlikte okur; yenileme sürerken ikinci istek gönderilmez.

#### 2027-01-01 — rev 6 — Claude Code / Claude Opus 5.6

- **Mod:** elle (günlük): geliştiricinin "Bitince" adımı
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000300_stats.sql` bulut projesine hatasız uygulandı. Migration yalnız bir fonksiyon ve iznini ekler, buluttaki veriler değişmedi. Buluttaki fonksiyonun gövdesi, `security definer` ve `search_path` ayarları dosyadakiyle aynı; yalnız oturumlu kullanıcı çağırabilir. Oturum açmadan yapılan `get_admin_stats` çağrısı 401 (`42501`) döndü. Buluttaki kredi toplamlarında fark 0'dır. Ekran bulutla denenmedi.
- **Kabul kontrolü:** 5/5
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 7 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 7`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-18 — Favoriler

Prompt: [P-18-favoriler.md](prompts/P-18-favoriler.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Favorilerin sırası ilanın yayın tarihine göredir |
| 3 | 2026-12-20 | D-010 | Favoriden çıkarma yalnız ilan detayında; kural ekran tanımında |
| 4 | 2026-12-22 | D-011 | Yinelenen favoride `alreadyExists` |
| 5 | 2026-12-25 | — | Modül kimliği |
| 6 | 2026-12-26 | D-033, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 7 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 8 | 2027-01-01 | D-125, D-126 | Boş görünümün hizası ve ikinci boş metin; kalbin göründüğü ilanlar; süren istek ve yenileme |

### Çalıştırmalar

#### 2027-01-01 — rev 8 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/` (`services/favorite_service.dart`, `screens/listings/favorites_screen.dart`, `screens/listings/listing_detail_screen.dart`, `screens/profile/profile_screen.dart`, `services/app_services.dart`, `main.dart`), `frontend/test/`, `supabase/tests/140_favorites.sql`. Migration yoktur. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** pgTAP: 1430/1430 geçti (P-18 19) · `flutter analyze` temiz, `flutter test` 982/982 · yayın APK'sı derlendi. Dart kodu 23 ayrı yerde geçici olarak bozuldu, hepsi yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth ve geçici PostgREST (v16.6) ile denendi: kalple ekleme, listenin sırası, detayda çıkarıp hemen dönme, duraklatılan ve yeniden yayınlanan ilan, iki boş metin, [İlanlara göz at], moderatörün kaldırdığı ilan, bağlantı yokken kalbin geri dönmesi ve hata mesajı, %130 yazı boyutu. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi.
- **Kabul kontrolü:** 7/7
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Eksikler kodlamadan önce kullanıcıya soruldu (ne) → D-125, D-126. İlk sürümde liste yerel sunucuda açılmadı: birleştirilen `favorites` tablosuna konan kullanıcı süzgecini PostgREST reddetti. Gereksiz süzgeç kaldırıldı, sorgunun biçimi servis testine eklendi, kural 7. bölüme işlendi (nasıl). Gövdede yazmayan ayrıntılar (nasıl): kalbe dokunmadan önce gönderilmiş okumanın yanıtı simgeyi geri çevirmez; [İlanlara göz at] İlanlar sekmesindeki arama ve filtreleri değiştirmez. Oturum açmış deneme istemcisi fotoğraf testinden `signed_in_client.dart`'a taşındı.

## P-19 — Queensguard ekranı

Prompt: [P-19-queensguard.md](prompts/P-19-queensguard.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-010 | Temizleme onayının düğmesi ve boş tahta; kural ekran tanımında |
| 3 | 2026-12-25 | — | Modül kimliği |
| 4 | 2026-12-25 | D-29, D-31 | Etkinleştirme ve ölçülü tahta çizimi |
| 5 | 2026-12-26 | D-033, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-041 | Etkinleştirilen günün bulmacasını isteme adımı |
| 8 | 2026-12-28 | — | Sabit görsel kabul tablosunda ekranların örnek verisi |
| 9 | 2026-12-31 | D-102, D-104, D-105 | Ödül alınmayacakken üst çubuk; gönderme sırasında ve sonrasında Sudoku ile aynı davranış |
| 10 | 2027-01-01 | D-127, D-128 | En koyu bölgenin çizgisi, hatalı tacın alt çizgisi, karenin bölgesiyle okunması; kendiliğinden göndermenin anı |
| 11 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/migrations/20261231000400_enable_queensguard.sql`, `supabase/tests/` (`150_queensguard.sql`, `090_games.sql`), `frontend/lib/` (`models/queensguard_board.dart`, `models/puzzle_board.dart`, `models/daily_puzzle.dart`, `models/sudoku_board.dart`, `screens/games/` altında beş dosya, `services/game_service.dart`, `widgets/crown_icon.dart`), `frontend/test/`. Tam liste `cikti_dosyalari` alanındadır.
- **Doğrulama:** pgTAP: 1436/1436 geçti (P-19 6) · `flutter analyze` temiz, `flutter test` 1029/1029 · yayın APK'sı derlendi. Dart kodu 36 ayrı yerde geçici olarak bozuldu, hepsi yakalandı. Uygulama öykünücüde (Pixel 7) yerel Auth ve geçici PostgREST (v16.6) ile, 1 Ocak 2027'nin gerçek 9 × 9 bulmacasıyla denendi: çarpı, taç ve hatalı taç, koyu bölgenin beyaz çizgileri, geri dönünce ve uygulama kapatılıp açılınca yarım tahta, temizleme, bağlantı yokken [Tekrar gönder], kazanma ve deftere geçen 2 kredi, %130 yazı boyutu. Deneme verisi silindi. Gerçek telefonda ve bulutla denenmedi; migration buluta gönderilmedi.
- **Kabul kontrolü:** 10/10. 2. maddenin ertesi gün bölümü yalnız widget testiyle doğrulandı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Eksikler kodlamadan önce kullanıcıya soruldu (ne) → D-127, D-128. Gövdeye işlenen ayrıntılar (nasıl): Sudoku ekranıyla ortak davranış `puzzle_screen.dart`'a alındı, Sudoku testlerinin beklentileri değişmedi; fazla taç kaldırılınca tamamlanan tahta da gönderilir. Queensguard etkin olduğu için `090_games.sql` onu baştan pasif yapar, Defter'in "bitirdin" cümlesi üç oyunu bekler.

#### 2027-01-01 — rev 10 — Claude Code / Claude Opus 5.6

- **Mod:** buluta alma ("Geliştiricinin yapacakları", "Bitince" 1 ve 2)
- **Değişen dosyalar:** yok
- **Doğrulama:** `db push` proje sahibinin isteğiyle çalıştırıldı; `20261231000400_enable_queensguard.sql` bulut projesine hatasız uygulandı, üç oyun da etkin. Günün bulmacası istendi (yanıt 200): 1 Ocak 2027'nin 9 × 9 Queensguard'ı 81 kare ve 9 bölgeyle kaydedildi. Çözüm yalnız `private.puzzle_solutions` tablosundadır, istemci rolleri okuyamaz. Telefondaki eski sürüm yalnız kendi bildiği iki oyunu okuduğu için etkilenmez (koddan görüldü). Queensguard ekranı bulutla denenmedi.
- **Kabul kontrolü:** değişmedi (10/10)
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

#### 2027-01-02 — rev 11 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 11`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok

## P-20 — Uçtan uca senaryolar ve yetki testleri

Prompt: [P-20-uctan-uca.md](prompts/P-20-uctan-uca.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-25 | — | 15 ekran ve 15 tablo başarı ölçütünün açık kabul maddesi |
| 3 | 2026-12-25 | D-27, D-31, D-32 | Tam teslim zinciri, görsel kabul ve kök kurulum kılavuzu |
| 4 | 2026-12-25 | — | Çıktı eşdeğerliği ölçütleri ve düzeltme sahipliği açık yazıldı |
| 5 | 2026-12-26 | D-033, D-034, D-036, D-039 | Onaylı uygulama, ortam veya kabul sözleşmesi derlendi |
| 6 | 2026-12-26 | D-040 | Geliştiricinin yapacakları |
| 7 | 2026-12-26 | D-044 | Kurulum kılavuzunda klasör yolu şartı |
| 8 | 2026-12-29 | D-076 | T16'nın beklenen hata kodu |
| 9 | 2027-01-02 | D-129, D-130 | Elle denemeler telefon ve öykünücüyle, kayıt adımı tekrarlanmaz; ekran karşılaştırması çalıştırma günlüğüne |
| 10 | 2027-01-02 | D-131 | Kodda uygulanmış ayrıntılar gövdeye işlendi; tarihçe bölümleri bu dosyaya taşındı |

### Çalıştırmalar

#### 2027-01-02 — rev 9 — Claude Code / Opus 5.5

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `supabase/tests/900_access_matrix.sql`, `supabase/tests/910_credit_audit.sql`, `README.md`. APK `frontend/build/app/outputs/flutter-apk/app-release.apk` olarak derlendi, depoya eklenmedi. Migration ve uygulama kodu değişmedi.
- **Doğrulama:** `flutter analyze` temiz · `flutter test` 1029/1029 · `npx --yes supabase@2.122.1 test db` 22 dosya, 1569/1569. `900_access_matrix.sql` T1–T39'u (T27 dahil) 92 testle, `910_credit_audit.sql` dokuz adımı 41 testle geçer; karma senaryo 267 dolaşımda, 0 emanette, 289 üretilen, 22 yakılanla biter.
- **Elle adımlar:** Telefon (Android 13, 720 × 1650, 320 dpi) ve Pixel 7 öykünücüsü, aynı yayın APK'sı, bulut projesi. Telefonda Selin, öykünücüde Kerem; moderatör ve admin adımlarında telefona geliştirici yeniden giriş yaptı. Kayıt, kodla doğrulama ve başlangıç bonusu P-05'te denendiği için tekrarlanmadı (D-129).
  1. Selin "Lineer cebir tekrar dersi" teklifini açtı (20 kredi, uzaktan). Kerem Matematik + Uzaktan filtresi ve "lineer" aramasıyla buldu, notla başvurdu; 20 kredi emanete geçti. "DETERMINANT" araması sonuç vermez: büyük I Türkçe küçültmede ı olur. — geçti
  2. Selin'e başvuru bildirimi geldi, kabul etti. İki cihaz arasında mesajlar canlı geldi; Kerem sohbeti açınca okunmamış mesaj 2 → 1, zil 8 → 7. Zil rozeti yenileme anlarında değişir, canlı değil. — geçti
  3. Selin "Tamamlandı", Kerem "Yardımı aldım" dedi ve 5 yıldız verdi. Kerem 82 → 62, Selin 50 → 68; Selin'in puanı 5,0 (1). — geçti
  4. Kerem "Olasilik odevine yardim" talebini açtı (15 kredi); Selin Defter'den başvurdu, Kerem kabul etti (15 kredi emanette), Selin teslim etti, Kerem itiraz etti. Moderatör sohbetin tamamını salt okunur gördü, "yardım alana iade" kararı verdi; Kerem 47 → 62. — geçti
  5. Selin, Kerem'in "Kerem Flutter ders veriyor" ilanını spam diye şikâyet etti; moderatör ilanı kaldırdı, ilan listeden düştü, kuyruk boşaldı. — geçti
  6. Moderatör Kerem'i askıya aldı; Kerem'in açık oturumu ilk dokunuşta kapandı, giriş ekranı "Hesabın askıya alındı. Giriş yapamazsın." ile açıldı. Askı kaldırılınca Kerem yeniden girdi. — geçti
  7. Moderatör hesabında günün Sudoku'su çevrimiçi çözüldü (+2, seri 1). Mini Sudoku uçak kipinde dolduruldu, [Tekrar gönder] göründü; bağlantı gelince bu düğmeyle gönderildi ve kabul edildi (+2). — geçti
  8. Ekran karşılaştırması aşağıdaki tabloda. — geçti
- **Ekran karşılaştırması (NFR-002):** 360 × 800 dp: telefon `wm size 720x1600` (320 dpi), öykünücü `wm size 945x2100` (420 dpi); yazı ölçeği `font_scale` 1.0 ve 1.3, açık tema. Telefon `tr-TR`, öykünücü `en-US` (yalnız giriş ekranları; tarih ve sayı içermez). Aynı SDK (Flutter 3.47.5) ve `pubspec.lock`. Veri bulut projesinin o anki verisidir; P-00'daki sabit örnek veri ve 20 Aralık 14.30 saatiyle karşılaştırma `flutter test` içindeki widget testlerindedir. Her satır iki ölçekte de geçti: %100'de yerleşim, metin ve durumlar önkoşul promptundaki tanıma uyar; %130'da metin kırpılmaz, düğmelere kaydırmayla ulaşılır. Ekran görüntüleri depoya eklenmedi.

| Ekran | Cihaz ve hesap | %100 | %130 | Not |
|---|---|---|---|---|
| SCR-001 Giriş | öykünücü, oturumsuz | geçti | geçti | Askı metniyle |
| SCR-002 Kayıt | öykünücü, oturumsuz | geçti | geçti | %130'da alt düğmeler kaydırmayla |
| SCR-004 Şifremi unuttum | öykünücü, oturumsuz | geçti | geçti | Kod gönderilmedi |
| SCR-006 İlanlar | telefon, moderatör | geçti | geçti | Boş arama durumu da |
| SCR-007 İlan detayı | telefon, moderatör | geçti | geçti | |
| SCR-008 İlan ver | telefon, moderatör | geçti | geçti | |
| SCR-009 İlanlarım | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-010 Favoriler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-011 Rezervasyonlarım | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-012 Rezervasyon detayı | öykünücü, Kerem | geçti | geçti | Tamamlandı |
| SCR-013 Sohbetler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-014 Sohbet | öykünücü, Kerem | geçti | geçti | İtiraz incelemesi adım 4'te |
| SCR-015 Oyunlar ve seri | telefon, moderatör | geçti | geçti | İki oyun çözüldü |
| SCR-016 Sudoku (6×6) | öykünücü, Kerem | geçti | geçti | 9×9 adım 7'de |
| SCR-017 Queensguard | telefon, moderatör | geçti | geçti | |
| SCR-018 Profil | telefon, moderatör | geçti | geçti | Kendi ve Selin'in profili |
| SCR-019 Profili düzenle | telefon, moderatör | geçti | geçti | |
| SCR-020 Kredi hareketleri | telefon, moderatör | geçti | geçti | |
| SCR-021 Engellenenler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-022 Bildirimler | telefon, moderatör | geçti | geçti | Boş durum |
| SCR-023 Şikâyetler ve itirazlar | telefon, moderatör | geçti | geçti | Boş kuyruk |
| SCR-024 İnceleme | telefon, admin | geçti | geçti | Kerem'in deneme şikâyeti; sonra reddedildi |
| SCR-025 Ekonomi ayarları | telefon, admin | geçti | geçti | |
| SCR-026 İstatistikler | telefon, admin | geçti | geçti | "Krediler eşit" |
| SCR-027 Kullanıcılar | telefon, moderatör | geçti | geçti | |
| SCR-028 Defter | telefon, moderatör | geçti | geçti | %130'da iki düğme alt alta |

- **Kabul kontrolü:** 46/46. 1–40 pgTAP. 41: bulutta `get_admin_stats()` 253 dolaşımda + 0 emanette = 268 üretilen − 15 yakılan; panel sorgusu geliştirici adımıdır. 44: 26 ekran (SCR-001, 002, 004, 006–028; SCR-003 ve 005 e-posta gerektirdiği için cihazda açılmadı, widget testlerinde) ve 24 uygulama tablosu (`public` 22, `private` 2) şema ve adla doğrulandı. 46: yukarıdaki tablo; sabit örnek veri widget testlerinde.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Senaryolar birbirinin verisini görmesin diye her T senaryosu kurulumunu bir istisna bloğunda yapar, sonucu değişkenlerde tutar ve bloğu geri alır; doğrulamalar geri almadan sonra yapılır, pgTAP sayacı korunur (nasıl). `stable` işaretli yardımcılar planlama sırasında kurulumdan önceki veriyi gördüğü için `volatile` yazıldı (nasıl). `reports.id` istemciye açık olmadığından şikâyet kimliği yazıldıktan sonra test rolüyle okunur (nasıl). Askı, kabul edilmiş işi `cancelled` yapar ve emaneti iade eder; kredi denetimi bunu emanet durumuyla doğrular (nasıl). Öykünücünün saat dilimi GMT'ydi; `Europe/Istanbul` yapıldı (nasıl). Uygulamada hata bulunmadı. Uygulama, alt ajan yerine ana oturumda yapıldı. "Bitince" adımları (panel sorgusu, şifrelerin hocaya verilmesi) geliştiricidedir.

#### 2027-01-02 — rev 10 — elle değişiklik

- **Mod:** elle (günlük): karar D-131
- **Değişen dosyalar:** yok (yalnız prompt)
- **Doğrulama:** Gövdeye işlenen ayrıntılar önceki çalıştırma notlarından alındı; kod onları zaten içeriyor. `kod_rev: 10`.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
