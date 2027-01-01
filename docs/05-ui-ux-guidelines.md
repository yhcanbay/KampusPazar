---
tur: dokuman
durum: onayli
rev: 85
son_karar: D-128
guncelleme: 2027-01-01
---

# Arayüz ve Kullanıcı Deneyimi

> Görsel dil, ekran listesi, navigasyon ve her ekranın davranışı.

**Görsel kaynak:** `design/kampuspazar_kareli_defter_v3.html` ("kareli defter" tasarımı). Uygulama bir okul defteri sayfası gibi görünür: beyaz kareli kâğıt, mavi mürekkeple yazılmış başlıklar ve solda kırmızı kenar çizgisi. Renk, yazı tipi, çizgi ve bileşen biçimleri bu dosyadan alınmıştır. Dosyadaki örnek içerik (kredi tutarları, kişi adları, dört sekmeli menü) bağlayıcı değildir. Dosyadaki `#888888` ve `#7A7A7A` grileri beyaz üstünde zor okunduğu için uygulamada `#666666` kullanılır.

**Ekran çizimleri:** [Ana ekran, hesap, ilanlar](<../KampüsPazar ekranları - 1. Ana ekran, hesap, ilanlar.html>), [Rezervasyon, sohbet, oyunlar](<../KampüsPazar ekranları - 2. Rezervasyon, sohbet, oyunlar.html>), [Profil, kredi, moderasyon, yönetim](<../KampüsPazar ekranları - 3. Profil, kredi, moderasyon, yönetim.html>).

Telefon panoları ortak bileşen ve ekran yerleşimi için kullanılır. Uygulama adı KampüsMentör, hesap doğrulaması ve şifre yenileme 6 haneli kodla, görsel kabul 360 × 800 dp ile uygulanır. İş kuralları, metinler ve renkler aşağıdaki tanımlardan gelir. Taslak panonun yüksekliği sabit ekran veya içerik yüksekliği olarak kullanılmaz.

## 1. Tasarım tokenları

Kod ve promptlar yalnız token adlarını kullanır. Koyu tema yoktur.

**Renkler**

| Token | Değer | Kullanım |
|---|---|---|
| `color.surface` | `#FFFFFF` | Kâğıt zemini, alt menü, daire ve ikincil düğme zemini |
| `color.grid` | `#EEF3FA` | Kareli kâğıt çizgileri |
| `color.margin` | `#E46A6A` | Dikey kenar çizgisi |
| `color.primary` | `#0033A0` | Mürekkep mavisi: öğe başlıkları, kredi tutarları, birincil düğme zemini, seçili sekme |
| `color.on-primary` | `#FFFFFF` | Birincil düğme metni |
| `color.note` | `#C62828` | Kırmızı kalem: bugünün tarihini taşıyan kenar notu, günün bulmacası |
| `color.error` | `#C62828` | Hata metni ve simgesi |
| `color.text` | `#222222` | Gövde metni, bölüm başlığı |
| `color.text-secondary` | `#666666` | İkincil metin, diğer kenar notları, seçili olmayan sekme |
| `color.divider` | `#C9D6EE` | Liste öğeleri arasındaki çizgi, giriş alanının çerçevesi |
| `color.nav-border` | `#E3EBF7` | Alt menünün üst çizgisi, üst çubuğun alt çizgisi |

**Yazı**

Yazı tipi Atkinson Hyperlegible Next'tir (SIL Open Font License; dosyası uygulamaya gömülür, paket gerekmez). Normal ve kalın TTF dosyaları googlefonts/atkinson-hyperlegible-next deposunun `7925f50f649b3813257faf2f4c0b381011f434f1` revizyonundaki `fonts/ttf` klasöründen alınır. Lisans aynı revizyondandır. Tasarım dosyasındaki Atkinson Hyperlegible'ın yeni sürümüdür. Eski sürümde "İ" harfi bulunmadığı için kullanılmaz.

Tasarım 290 birim genişliğinde bir telefona çizilmiştir. Ölçüler, oranlar korunsun diye 360 birimlik gerçek telefon genişliğine büyütülmüştür (× 1,24, yuvarlanmış).

| Token | Tasarımda | Uygulamada | Kalınlık | Kullanım |
|---|---|---|---|---|
| `text.display` | 28 | 34 | 700 | Bakiye |
| `text.title` | yok | 22 | 700 | Detay ekranının başlığı |
| `text.item` | 14 | 17 | 700 | Liste öğesi başlığı, üst çubuk başlığı |
| `text.section` | 13 | 16 | 700 | Bölüm başlığı |
| `text.body` | 13 | 16 | 400 | Gövde metni |
| `text.button` | 12,5 | 16 | 700 (birincil), 400 (ikincil) | Düğme |
| `text.credit` | 12,5 | 15 | 700 | Dairedeki kredi |
| `text.secondary` | 12 | 15 | 400 | İkincil metin |
| `text.note` | 11,5 | 14 | 400 | Kenar notu |
| `text.nav` | 11 | 12 | 400 | Alt menü; beş sekme sığsın diye daha küçük |

**Ölçüler**

| Token | Değer | Kullanım |
|---|---|---|
| `space.xs` · `space.sm` · `space.md` · `space.lg` · `space.xl` · `space.xxl` | 4 · 8 · 12 · 16 · 20 · 28 | Boşluklar |
| `radius.sm` | 5 | Düğme ve giriş alanı köşesi |
| `size.grid` | 20 | Kareli kâğıdın kare kenarı; çizgi kalınlığı 1 |
| `size.margin-column` | 72 | Kenar notu sütununun genişliği; kenar çizgisi sütunun sağında, kalınlığı 2 |
| `size.credit` | 38 | Kredi dairesinin çapı; çizgi kalınlığı 2 |
| `size.nav-icon` | 24 | Alt menü simgesi |

**Renk eşlemesi.** Material 3 `ColorScheme.light`: `primary`, `secondary`, `tertiary` = `color.primary`; karşılık gelen `on*` = `color.on-primary`. Bu renklerin `*Container` ve `*Fixed` = `color.grid`; `*FixedDim` = `color.nav-border`; `on*Container` ve `on*Fixed` = `color.primary`; `on*FixedVariant` = `color.text-secondary`. `surface`, `surfaceContainer*`, `surfaceBright`, `surfaceDim` = `color.surface`; `onSurface` = `color.text`; `onSurfaceVariant` = `color.text-secondary`. `outline` = `color.divider`, `outlineVariant` = `color.nav-border`. `error` ve `onErrorContainer` = `color.error`; `onError` = `color.on-primary`; `errorContainer` = `color.surface`. `inverseSurface`, `shadow` ve `scrim` = `color.text`; `onInverseSurface` = `color.surface`; `inversePrimary` = `color.grid`. Renkleri sistem temasından veya tohumdan üretme.

## 2. Ortak bileşenler

Flutter'ın hazır Material 3 bileşenleri kullanılır ve yukarıdaki tokenlarla temalanır. Simgeler Flutter'ın hazır Material simgeleridir; simge için paket eklenmez.

### CMP-PAGE-SCAFFOLD — Ortak sayfa iskeleti

Standart sayfa iskeletinin içerik başlangıcında ve sonunda `space.lg`, iki yatay kenarında `space.lg` boşluk vardır. Kenar notlu listeler yatay yerleşimde CMP-MARGIN-ROW ölçülerini kullanır. Sabit düğme alanı güvenli alanın üstünde başlar, dört kenardan `space.lg` iç boşluk alır. Birden çok düğme arasında `space.sm` bırakılır. İçerik kaydırılabilir, sabit düğme alanı yerinde kalır.

### CMP-PAPER — Kareli zemin

- **Görünüm:** `color.surface` üzerine yatay ve dikey `color.grid` çizgileri, aralık `size.grid`.
- **Kullanım:** Bütün ekranların zemini. Kaydırınca zemin sabit kalır.

### CMP-MARGIN-ROW — Kenar notlu satır

- **Görünüm:** Solda `size.margin-column` genişliğinde not sütunu (`text.note`), kenar çizgisi (`color.margin`), sağda içerik. İçerik solundan `space.lg`, sağından `space.xl` boşluk bırakır. Not sola yaslıdır; solunda `space.md`, sağında 6 birim boşluk vardır ve ilk satırı liste öğesinin başlığıyla aynı hizadadır.
- **Not:** satırın tarihi. İlan satırında ilanın yayın tarihidir (`created_at`). Bugünse "Bugün" ve altında saat ("14.30"), dünse "Dün", daha eskiyse gün ve ay ("18 Ara"), önceki yıllardaysa yıl da ("18 Ara 2025") yazar. Bütün ekranlarda tarihler böyle yazılır; değerlendirmenin tarihinde saat yazmaz (SCR-018).
- **Not rengi:** tarih bugünse `color.note`, değilse `color.text-secondary`.
- **Kullanım:** yalnız UX-005'teki ekranlar.

### CMP-LIST-ITEM — Liste öğesi

- **Görünüm:** Başlık `text.item` `color.primary`; altında 2 birim boşlukla ikincil satır `text.secondary` `color.text-secondary`; sağda, satırın üstüne hizalı CMP-CREDIT. Üstten ve alttan `space.md` boşluk. Öğeler arasında 1 birimlik `color.divider` çizgisi.
- **Davranış:** Bütün satıra dokunulabilir. Uzun başlık alt satıra geçer.

### CMP-CREDIT — Kredi dairesi

- **Görünüm:** Çapı `size.credit`; çizgisi `color.primary`, zemini `color.surface`, sayı `text.credit` `color.primary`.
- **Uzun sayı:** Dört ve daha çok haneli sayıda daire yana doğru uzar; yüksekliği değişmez.

### CMP-BUTTON-PRIMARY — Birincil düğme

- **Görünüm:** Zemin `color.primary`, metin `text.button` 700 `color.on-primary`, köşe `radius.sm`, iç boşluk 14 × 9. Dokunma alanı en az 48 birim yüksekliğindedir.
- **Durumlar:** normal · basılı · pasif (%40 opaklık) · yükleniyor (metin yerine dönen gösterge).
- **Davranış:** Yükleniyorken ikinci dokunma yok sayılır.

### CMP-BUTTON-SECONDARY — İkincil düğme

- **Görünüm:** Zemin `color.surface`, 1 birimlik `color.primary` çizgi, metin `text.button` 400 `color.primary`. Diğer özellikleri CMP-BUTTON-PRIMARY ile aynıdır.

### CMP-BOTTOM-NAV — Alt menü

- **Görünüm:** Zemin `color.surface`, üstte 1 birimlik `color.nav-border` çizgi. Her sekmede simge ve altında `text.nav` ad. Seçili sekme `color.primary`, diğerleri `color.text-secondary`. Sohbet sekmesinin simgesinde okunmamış mesajların toplamı CMP-BADGE ile görünür. Güvenli alan hariç yükseklik 64 dp. Beş hücre eşit genişlikte, içlerinde simge ve etiket 4 dp aralıkla dikey ortalı. Kutu, simge ve metin aynı yatay merkezdedir. Her hücrenin tamamı dokunma alanıdır; seçili simgenin altında ek bir gösterge yoktur. Adlar her yazı ölçeğinde tek satırdır: telefonun yazı boyutu büyütülünce en uzun ad hücresine sığdığı kadar büyür, çubuğun yüksekliği değişmez.

### CMP-BADGE — Sayı rozeti

- **Görünüm:** En az 18 × 18 birim, uçları yuvarlak; zemin `color.primary`, sayı `text.nav` 700 `color.on-primary`. Simgenin sağ üst köşesine biner; sohbet satırında sağda tek başına durur.
- **Davranış:** Sayı 0 ise görünmez, 99'dan büyükse "99+" yazar.
- **Kullanım:** bildirim zili, Sohbet sekmesi, filtre düğmesi, sohbet satırı.

### CMP-TOP-BAR — Üst çubuk

- **Görünüm:** Zemin `color.surface`, başlık `text.item` `color.primary`, altta 1 birimlik `color.nav-border` çizgi. Çubuk %100 yazı ölçeğinde güvenli alanın altında 56 dp. Üst çubuğun ilk simgesine 4 dp sol, son eylemine 8 dp sağ pay ver. Geri simgesi olmayan sekme başlığı soldan 20 dp başlar. Düğme alanı en az 48 × 48 dp, simge 24 dp. Simge ve başlık dikey ortalanır, komşu öğeler arasında 4 dp bulunur. Başlık %100 ölçekte tek satırdır ve sığmazsa üç noktayla kısalır. %130 ölçekte başlık sarılır ve gerektiğinde çubuk yüksekliği artar. Ekran okuyucu tam başlığı okur.
- **Üç nokta menüsü:** Düğmenin ekran okuyucu adı "Diğer seçenekler"dir. Menüdeki pasif seçeneğin metni `color.text-secondary` rengindedir ve seçilemez.

### CMP-INPUT — Giriş alanı

- **Görünüm:** Alanın adı üstte, `text.secondary` `color.text`; altında `space.xs` boşlukla alan. Zemin `color.surface`, 1 birimlik `color.divider` çerçeve, köşe `radius.sm`, yatay iç boşluk `space.md`, metin `text.body`, en az 48 birim yükseklik. Örnek metin `text.body`, yardım metni ve Unicode kod noktası sayacı ("0/80") `text.note`; üçü de `color.text-secondary`. Yardım metni alanın altında solda, sayaç sağdadır; alanla araları `space.xs`. Arama alanlarında ad yerine örnek metin bulunur.
- **Durumlar:** normal · seçili (çerçeve `color.primary`) · hatalı (2 birimlik `color.error` çerçeve; alanın altında `space.xs` boşlukla, solda 18 birimlik hata simgesi ve `text.note` `color.error` hata metni, UX-002).
- **Şifre alanı:** Sağda `color.text-secondary` göz simgesi bulunur. Ekran okuyucu adı şifre gizliyken "Şifreyi göster", görünürken "Şifreyi gizle"dir.

### CMP-SELECT — Seçim alanı

- **Görünüm:** CMP-INPUT ile aynı; sağda aşağı ok simgesi. Seçim yapılmadıysa "Seç" (`color.text-secondary`).
- **Durumlar:** normal · pasif (metin ve ok `color.text-secondary`, dokunulmaz) · hatalı (CMP-INPUT'taki gibi).
- **Davranış:** Dokununca CMP-SHEET açılır: üstte alanın adı (`text.section`), altında en az 48 birim yüksekliğinde satırlar; seçili satırın sağında onay simgesi. Satıra dokununca seçilir ve pencere kapanır. 10'dan çok seçenek varsa listenin üstünde "Ara" alanı bulunur ve yazdıkça liste süzülür; uyan yoksa "Sonuç yok." yazar.

### CMP-SEGMENT — Yan yana seçim düğmeleri

- **Görünüm:** Bitişik 2–3 seçenek, 1 birimlik `color.primary` çerçeve, köşe `radius.sm`, yükseklik en az 48, metin `text.secondary`. Seçili olan `color.primary` zemin ve `color.on-primary` 700 metin, diğerleri `color.surface` zemin ve `color.primary` metin.
- **Durumlar:** normal · pasif (%40 opaklık; seçim görünür ama değiştirilemez).
- **Davranış:** Her zaman tam bir seçenek seçilidir.

### CMP-OPTION-LIST — Seçenek listesi

- **Görünüm:** Üstte `text.section` başlık; altında her biri en az 48 birim yüksekliğinde, 1 birimlik `color.divider` çizgiyle ayrılan satırlar. Solda 20 birimlik yuvarlak seçim simgesi, yanında `text.body` metin, gerekiyorsa altında `text.note` `color.text-secondary` açıklama.
- **Davranış:** En çok bir seçenek seçilir; seçili simge `color.primary`. Başlangıçta seçili seçenek yoktur.
- **Kullanım:** Şikâyet nedeni ve moderatör kararı.

### CMP-AVATAR — Profil görseli

- **Görünüm:** 44 × 44 kare, profil ekranlarında 72 × 72; köşe `radius.sm`. Fotoğraf yoksa `color.nav-border` zemin üzerinde `color.primary` 700 baş harfler; boyutu 44 birimlik görselde 16, 72 birimlikte 24.

### CMP-SHEET — Alttan açılan pencere

- **Görünüm:** Zemin `color.surface`, üst kenarında `color.primary` çizgi. Pencere kullanılabilir genişliği doldurur ve güvenli alt alanın üstüne oturur. Üst çizgi 3 dp. Ekran perdesi %45 opaklıkta `color.text`. Pencere iç boşluğu üstte 18, yatayda ve altta 20 dp. Bölümler arası 15 dp, aynı sıradaki eşit eylemler arası 12 dp. Pencere klavyenin üstüne çıkar, içerik sığmazsa kayar.

### CMP-MESSAGE — Kısa mesaj

- **Görünüm:** Ekranın altında 4 saniye görünen şerit; zemin `color.primary`, metin `text.body` `color.on-primary`. Hata bildiriyorsa metnin başında `color.on-primary` hata simgesi bulunur.

## 3. Arayüz kuralları

### UX-001 — Yükleniyor, boş ve hata durumları

- **Yükleniyor:** Ekranın ortasında dönen gösterge.
- **Boş:** Simge (UX-009), kısa açıklama (`text.body` `color.text`) ve varsa ilgili eylemin ikincil düğmesi; sola hizalı, araları `space.md`.
- **Hata:** Ekranın ortasında, alt alta ve ortalı: 24 birimlik `color.error` hata simgesi, hata mesajı (`text.body` `color.error`) ve ikincil "Tekrar dene" düğmesi; araları `space.md`.

### UX-002 — Form hataları

Form hatası, gönderme düğmesine basılınca ilgili alanın altında gösterilir. Girilen bilgiler silinmez.

### UX-003 — Yalnız tasarımın renkleri

Yukarıdaki renk tokenları dışında renk kullanılmaz. Hata rengi kenar notlarıyla aynı kırmızı olduğu için hata her zaman bir simgeyle birlikte gösterilir. Bulmaca tahtalarında simgeye yer olmadığından hatalı rakam ya da taç kırmızı ve altı çizili gösterilir.

### UX-004 — Platform

Hedef yalnız Android telefondur. Düzen 360 birim ve üzeri genişlik için yapılır. Uygulama adı, logo yerine "KampüsMentör" yazısıyla gösterilir (`color.primary`, 700).

### UX-005 — Kenar çizgisinin kullanıldığı ekranlar

Kenar çizgisi ve not sütunu yalnız Defter ekranında (SCR-028) ve liste ekranlarında bulunur: SCR-006, SCR-009, SCR-010, SCR-011, SCR-013, SCR-020, SCR-021, SCR-022, SCR-023. Form, detay, sohbet ve oyun ekranlarında yalnız kareli zemin vardır; içerik ekranın bütün genişliğini kullanır.

### UX-006 — Geri alınamayan işlemler

Geri alınamayan işlemden önce CMP-SHEET içinde onay sorulur: soru (`text.item` `color.primary`), varsa açıklama (`text.body` `color.text`) ve yan yana iki eşit düğme; solda ikincil [Geri dön], sağda işlemin adını taşıyan ana düğme.

### UX-007 — Her ekranda geçerli hatalar

- `creditLimitExceeded`: "Kredi tutarı desteklenen sınırı aşıyor." Formdaki sınır ihlalinde ilgili alanın altında, sunucu reddinde ortak hata ile gösterilir.
- `accountSuspended`: Hata ayrıca gösterilmez. Oturum kapanır ve yalnız giriş ekranındaki askı metni görünür (SEC-101).

Hata ekran yüklenirken olursa UX-001'deki gibi ekranın ortasında, düğmeyle başlatılan bir işlemde olursa CMP-MESSAGE ile gösterilir.

İşlem açık bir CMP-SHEET içinden başlatıldıysa ve pencere hatadan sonra açık kalıyorsa hata, CMP-MESSAGE yerine pencerenin içinde, düğmelerin hemen üstünde gösterilir: solda 18 birimlik `color.error` hata simgesi, `space.xs` boşlukla sağında `text.note` `color.error` hata metni. Hata yeni denemede kalkar. Pencere kapanıyorsa CMP-MESSAGE kullanılır.

| Durum | Metin | Sonuç |
|---|---|---|
| Bağlantı yok | "İnternet bağlantını kontrol edip tekrar dene." | işlem yapılmaz |
| Beklenmeyen sunucu hatası | "Bir şeyler ters gitti. Tekrar dene." | işlem yapılmaz |
| Kayıt işlem sırasında değişmiş (ör. ilan sahibi kabul ederken başvuran vazgeçmiş) | "Bu arada durum değişti. Ekran yenilendi." | işlem yapılmaz; ekran güncel hâliyle yeniden yüklenir |

### UX-008 — Yenileme ve sayfalama

- Ekranın verisi ekran açılınca, başka bir ekrandan geri dönülünce ve içerik aşağı çekilince yeniden yüklenir. Yenileme sürerken eski içerik ekranda kalır. Liste yenilenemezse satırlar kalır ve hata CMP-MESSAGE ile gösterilir. Formlar ve bulmaca tahtaları geri dönünce yeniden yüklenmez.
- Sayfalı listelerde sona yaklaşınca sonraki sayfa kendiliğinden yüklenir; bu sırada listenin altında dönen gösterge bulunur. Yüklenemezse yerinde "Tekrar dene" düğmesi çıkar, yüklenmiş satırlar kalır.
- Bakiye ve okunmamış sayıları ayrıca uygulama öne gelince, alt menüde sekme değişince ve kullanıcının bu bilgileri değiştiren her işleminden sonra yenilenir.
- Kendiliğinden güncellenen tek ekran açık sohbettir (FR-053).

### UX-009 — Simgeler

Simgeler Flutter'ın `Icons` sınıfındandır. Seçili ve seçili olmayan sekmede aynı simge kullanılır, yalnız rengi değişir. Boş durum simgesi 48 birim ve `color.text-secondary`, diğerleri 24 birimdir.

| Yer | Simge |
|---|---|
| Sekmeler: Defter · İlanlar · Rezervasyon · Sohbet · Profil | `menu_book_outlined` · `search` · `handshake_outlined` · `chat_bubble_outline` · `person_outline` |
| Bildirim zili · üç nokta · geri · sağ ok · seçim alanının oku | `notifications_outlined` · `more_vert` · `arrow_back` · `chevron_right` · `expand_more` |
| Hata · onay · yapılmış adım · yapılmamış adım | `error_outline` · `check` · `check_circle` · `radio_button_unchecked` |
| Seçenek listesi: seçili değil · seçili | `radio_button_unchecked` · `radio_button_checked` |
| Filtre · ekle · gönder · yenile · hepsini okundu işaretle | `tune` · `add` · `send` · `refresh` · `done_all` |
| Şifreyi göster · gizle | `visibility_outlined` · `visibility_off_outlined` |
| Favori: değil · favoride | `favorite_border` · `favorite` |
| Yıldız: boş · dolu | `star_border` · `star` |
| E-postanı doğrula · fotoğraf seç · rezervasyondan sohbete geçiş | `mail_outline` · `photo_camera_outlined` · `chat_bubble_outline` |
| Günün bulmacası · Sudoku · Mini Sudoku · rakam silme tuşu | `extension_outlined` · `grid_on` · `grid_view` · `backspace_outlined` |
| Profil menüsü: Kredi hareketleri · İlanlarım · Favoriler · Değerlendirmelerim · Engellenenler | `receipt_long_outlined` · `list_alt` · `favorite_border` · `star_border` · `block` |
| Profil menüsü: Şikâyetler ve itirazlar · Kullanıcılar · Ekonomi ayarları · İstatistikler · Çıkış yap | `flag_outlined` · `group_outlined` · `tune` · `bar_chart` · `logout` |
| Boş durum: Defter · İlanlar ve İlanlarım · Rezervasyonlarım · Sohbetler · Bildirimler | `menu_book_outlined` · `search_off` · `handshake_outlined` · `chat_bubble_outline` · `notifications_none` |
| Boş durum: Favoriler · Kredi hareketleri · Engellenenler · Şikâyetler ve itirazlar · Kullanıcılar · değerlendirmeler | `favorite_border` · `receipt_long_outlined` · `block` · `flag_outlined` · `person_search_outlined` · `star_border` |

Queensguard'ın tacı hazır simge değildir; uygulamada çizilir ve oyun listesinde de kullanılır.

**Uygulama simgesi:** `color.surface` zemin üzerinde `color.grid` kareli çizgiler ve ortada `color.primary` 700 "K" harfi.

### UX-010 — Metin, saat ve puan biçimi

- Girilen metnin başındaki ve sonundaki boşluklar kaydedilmez; uzunluk sınırı kalan metne uygulanır. Şifreye dokunulmaz.
- Tarih ve saatler telefonun yerel saatiyle gösterilir. Günün bulmacası, seri ve bu hafta yardım edilen kişi sayısı Türkiye saatine göre hesaplanır.
- Puan ortalaması her zaman tek ondalıkla ve virgülle yazılır: "4,8", "5,0".

### UX-011 — Flutter'ın kendi metinleri

Flutter'ın kendiliğinden gösterdiği ya da ekran okuyucuya söylediği metinler Türkçedir. `flutter_localizations` paketi eklenmez; metinler uygulamanın kendi Material yerelleştirme sınıfıyla verilir. Cupertino yerelleştirmesi de `tr_TR` dilini destekler; uygulama Cupertino bileşeni göstermediği için metinleri çevrilmez.

| Yer | Metin |
|---|---|
| Geri düğmesi · kapatma düğmesi | "Geri" · "Kapat" |
| Metin menüsü | "Kes" · "Kopyala" · "Paylaş" · "Yapıştır" · "Tümünü seç" |
| Metin menüsünde sığmayanları açan üç nokta düğmesi | "Diğer" |
| Alt menüdeki sekmenin sırası | "Sekme 1 / 5" |
| Aşağı çekip yenileme göstergesi | "Yenile" |
| Alttan açılan pencere · arkasındaki perde · perdeye dokunma ipucu · pencereyi kapatma | "Pencere" · "Arka plan" · "Pencereyi kapat" · "Kapat" |

## 4. Navigasyon

Alt menüde beş sekme vardır; adlar sırasıyla: Defter (SCR-028), İlanlar (SCR-006), Rezervasyon (SCR-011), Sohbet (SCR-013), Profil (SCR-018). Giriş yapan kullanıcı Defter ekranıyla başlar.

- Oyunlar (SCR-015) Defter ekranındaki günün bulmacası satırından açılır.
- Bildirimler (SCR-022) üstteki zil simgesinden açılır; zilde okunmamış sayısı görünür.
- Moderasyon ve yönetim ekranları Profil'den açılır. "Moderasyon" bölümünü (Şikâyetler ve itirazlar, Kullanıcılar) moderatör ve admin, "Yönetim" bölümünü (Ekonomi ayarları, İstatistikler) yalnız admin görür. Öğrenci hiçbirini görmez.
- Android geri tuşu, başka bir sekmedeyken Defter'e döner; Defter'deyken uygulamadan çıkar.
- Sekme değişince ekranlardaki seçimler korunur (ör. İlanlar'daki filtreler); Defter'den istekler açılınca İlanlar'daki arama ve filtreler temizlenir (SCR-028).

```mermaid
flowchart LR
    SCR-001[Giriş] --> SCR-028[Defter]
    SCR-028 --> SCR-006[İlanlar]
    SCR-028 --> SCR-007
    SCR-028 -- Yardım iste --> SCR-008
    SCR-028 -- günün bulmacası --> SCR-015
    SCR-001 --> SCR-002[Kayıt] --> SCR-003[E-postanı doğrula] -- doğru kod --> SCR-028
    SCR-001 --> SCR-004[Şifremi unuttum] --> SCR-005[Yeni şifre] --> SCR-001
    SCR-006 --> SCR-007[İlan detayı] --> SCR-012[Rezervasyon detayı]
    SCR-006 --> SCR-008[İlan oluştur]
    SCR-011[Rezervasyonlarım] --> SCR-012 --> SCR-014[Sohbet]
    SCR-013[Sohbetler] --> SCR-014
    SCR-015[Oyunlar] --> SCR-016[Sudoku]
    SCR-015 --> SCR-017[Queensguard]
    SCR-018[Profil] --> SCR-019[Profili düzenle]
    SCR-007 -- Düzenle --> SCR-008
    SCR-018 --> SCR-009[İlanlarım] --> SCR-007
    SCR-009 --> SCR-008
    SCR-018 --> SCR-010[Favoriler]
    SCR-018 --> SCR-020[Kredi hareketleri] --> SCR-012
    SCR-018 --> SCR-021[Engellenenler] --> SCR-018
    SCR-018 --> SCR-023[Şikâyetler ve itirazlar] --> SCR-024[İnceleme]
    SCR-024 -- itirazda, salt okunur --> SCR-014
    SCR-018 --> SCR-025[Ekonomi ayarları]
    SCR-018 --> SCR-026[İstatistikler]
    SCR-018 --> SCR-027[Kullanıcılar]
```

## 5. Ekranlar

| Kimlik | Ekran | Modül | Roller | Gereksinimler |
|---|---|---|---|---|
| SCR-001 | Giriş | MOD-AUTH | herkes | FR-004 |
| SCR-002 | Kayıt | MOD-AUTH | herkes | FR-001, FR-002 |
| SCR-003 | E-postanı doğrula | MOD-AUTH | herkes | FR-003 |
| SCR-004 | Şifremi unuttum | MOD-AUTH | herkes | FR-005 |
| SCR-005 | Yeni şifre | MOD-AUTH | herkes | FR-005 |
| SCR-006 | İlanlar (arama ve filtre) | MOD-LISTINGS | oturum açmış herkes | FR-033, FR-075 |
| SCR-007 | İlan detayı | MOD-LISTINGS | oturum açmış herkes | FR-031, FR-033, FR-034, FR-040, FR-045, FR-071, FR-073 |
| SCR-008 | İlan oluştur / düzenle | MOD-LISTINGS | oturum açmış herkes | FR-030, FR-031, FR-032 |
| SCR-009 | İlanlarım | MOD-LISTINGS | oturum açmış herkes | FR-034 |
| SCR-010 | Favoriler | MOD-LISTINGS | oturum açmış herkes | FR-071 |
| SCR-011 | Rezervasyonlarım | MOD-BOOKINGS | oturum açmış herkes | FR-040 |
| SCR-012 | Rezervasyon detayı | MOD-BOOKINGS | rezervasyonun tarafları | FR-040, FR-041, FR-042, FR-044, FR-046 |
| SCR-013 | Sohbetler | MOD-CHAT | oturum açmış herkes | FR-050, FR-054 |
| SCR-014 | Sohbet | MOD-CHAT | sohbetin katılımcıları; itirazda ROLE-MODERATOR ve ROLE-ADMIN, salt okunur | FR-051, FR-052, FR-053, FR-055, FR-073 |
| SCR-015 | Oyunlar ve seri | MOD-GAMES | oturum açmış herkes | FR-060, FR-063, FR-064 |
| SCR-016 | Sudoku (9×9 ve 6×6) | MOD-GAMES | oturum açmış herkes | FR-062, FR-063 |
| SCR-017 | Queensguard | MOD-GAMES | oturum açmış herkes | FR-062, FR-063 |
| SCR-018 | Profil (kendi ve başkasının) | MOD-AUTH | oturum açmış herkes | FR-004, FR-007, FR-046, FR-072, FR-073 |
| SCR-019 | Profili düzenle | MOD-AUTH | oturum açmış herkes | FR-007 |
| SCR-020 | Kredi hareketleri | MOD-ECONOMY | oturum açmış herkes | FR-021, FR-025 |
| SCR-021 | Engellenenler | MOD-MODERATION | oturum açmış herkes | FR-072 |
| SCR-022 | Bildirimler | MOD-NOTIFICATIONS | oturum açmış herkes | FR-070 |
| SCR-023 | Şikâyetler ve itirazlar | MOD-MODERATION | ROLE-MODERATOR, ROLE-ADMIN | FR-044, FR-073 |
| SCR-024 | İnceleme | MOD-MODERATION | ROLE-MODERATOR, ROLE-ADMIN | FR-044, FR-073, FR-074 |
| SCR-025 | Ekonomi ayarları | MOD-ECONOMY | ROLE-ADMIN | FR-023 |
| SCR-026 | İstatistikler | MOD-ADMIN | ROLE-ADMIN | FR-024, FR-081 |
| SCR-027 | Kullanıcılar (rol, kredi, askı) | MOD-ADMIN | ROLE-ADMIN; ROLE-MODERATOR yalnız öğrencileri ve askı işlemini görür | FR-025, FR-074, FR-080 |
| SCR-028 | Defter (ana ekran) | MOD-LISTINGS | oturum açmış herkes | FR-006, FR-035 |

Ayrı ekran olmayan, alttan açılan pencereler:

| Pencere | Açıldığı ekran | Gereksinim |
|---|---|---|
| Filtre | SCR-006 | FR-075 |
| Başvuru | SCR-007 | FR-040 |
| Değerlendirme | SCR-012 | FR-046 |
| İtiraz açma | SCR-012 | FR-044 |
| Şikâyet etme | SCR-007, SCR-014, SCR-018 | FR-073 |

## 6. Ekran tanımları

Görsel kabul için varsayılan görünüm 360 × 800 Flutter mantıksal birim, piksel oranı 1, açık tema, `tr_TR`, Türkiye yerel saati ve 20 Aralık 2026 14.30 örnek saatidir. Her iki çıktıda aynı örnek isim, tutar, tarih, rol ve ekran durumu kullanılır. Yerleşim, tokenlar, bileşen varlığı ve birebir metin %100 yazı ölçeğinde, taşma ve okunabilirlik ayrıca %130 ölçeğinde karşılaştırılır. Çıktılar farklı uygulama çalıştırmalarından karşılaştırılırken aynı Flutter SDK, `pubspec.lock` ve test verisi kullanılır.

Köşeli parantez içindeki ad düğmedir. "Mesaj", CMP-MESSAGE ile ekranın altında gösterilir. Kırmızı hata metinleri alanın altındadır (UX-002). Yükleniyor ve hata durumları her ekranda UX-001'e uyar; aşağıda yalnız ekrana özel olanlar yazılıdır.

İlan türleri ekranda "İstek" (`request`) ve "Teklif" (`offer`) diye geçer. Yapılış şekli: "Uzaktan" (`online`), "Yüz yüze" (`in_person`), "İkisi de" (`both`). İlan durumu: "Yayında" (`active`), "Duraklatıldı" (`paused`), "Kapalı" (`closed`), "Kaldırıldı" (`removed`).

Bağlantı hatası, sunucu hatası ve işlem sırasında değişen kayıt her ekranda UX-007'ye uyar.

### Giriş (SCR-001)

- **Ölçü ve hizalama:** Üst ve alt çubuk yok. Güvenli alanın üstünden 120 dp sonra sol hizalı başlık başlar. Başlık ve altındaki açıklama arasında 6 dp, açıklama ile ilk alan arasında 34 dp bırak. Alanlar arasında 16 dp, şifrenin altında sağdaki bağlantıya 12 dp bırak. Ana düğme içerik genişliğini doldurur, kayıt bağlantılı son satır ortalanır ve düğmenin 24 dp altındadır. Klavye açılınca içerik kayar.

- **Yerleşim:** "KampüsMentör" yazısı (`text.display`) · "Yardım et, kredi kazan. Kredinle yardım al." · Okul e-postası · Şifre (göz simgesiyle gösterilir) · sağda "Şifremi unuttum" bağlantısı · [Giriş yap] · "Hesabın yok mu? Kayıt ol". Üst çubuk yoktur.
- **Hatalar:** "E-posta ya da şifre yanlış." · "Hesabın askıya alındı. Giriş yapamazsın." · "Oturumun kapandı. Yeniden giriş yap." Son ikisi düğmenin üstünde, hata simgesiyledir ve yeni giriş denemesinde kalkar.
- **Davranış:** Doğrulanmamış hesapla girişte SCR-003 açılır. Hesap ilk kez oturum açınca Defter ekranında mesaj: "Hoş geldin! 50 kredi hesabına yüklendi." Tutar `signup_bonus` ayarından gelir; 0 ise mesaj gösterilmez.

### Kayıt (SCR-002)

- **Ölçü ve hizalama:** Üst çubuğun altında form tek sütundur. Alan grupları arasında 14 dp, alan altı açıklama ile sonraki grup arasında 14 dp bulunur. Kayıt düğmesi tam içerik genişliğinde, giriş bağlantılı satır düğmenin 16 dp altında ve ortalıdır. Uzayan açıklama veya alan hatası formu aşağı doğru genişletir.

- **Yerleşim:** Üst çubuk "Kayıt ol" · Ad soyad · Üniversite (seçim) · Okul e-postası · Bölüm (seçim) · Sınıf (seçim) · Şifre (göz simgesi; altında "En az 8 karakter; en az bir harf ve bir rakam.") · [Kayıt ol] · "Zaten hesabın var mı? Giriş yap".
- **Davranış:** Üniversite seçilmeden Bölüm pasiftir. Bölümler ada göre sıralanır, "Diğer" en sondadır. Sınıf seçenekleri: "1. sınıf", "2. sınıf", "3. sınıf", "4. sınıf", "5. sınıf", "Yüksek lisans / diğer". Şifre bir kez yazılır.
- **Hatalar:** "Bu alanı doldur." · "Ad soyad 2–60 karakter olmalı." · "E-postan @ogr.ornekuni.edu.tr ile bitmeli." (seçilen üniversitenin alan adıyla) · "Bu e-postayla bir hesap var. Giriş yap." ("Giriş yap" SCR-001'i açar) · "Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam içermeli." · mesaj: "Çok sık denedin. Biraz bekleyip tekrar dene."

### E-postanı doğrula (SCR-003)

- **Ölçü ve hizalama:** Üst çubuk altında zarf, başlık ve açıklama ortalanır. Bu grup güvenli gövdenin üstünden 110 dp sonra başlar. 14 dp dikey aralıkla devam eder. Kod alanı ve iki düğme tam içerik genişliğindedir. Yardım metni ortalıdır. İçerik klavye açıkken kayar.

- **Yerleşim:** Üst çubuk "KampüsMentör" · ortada zarf simgesi · "E-postanı doğrula" (`text.title`) · "**{e-posta}** adresine 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · [Doğrula] · ikincil [Tekrar gönder] · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Doğru kodla oturum açılır ve Defter (SCR-028) gelir. Kayıttan gelindiyse Defter'den önce son formdaki bilgiler hesaba yazılır. Bilgiler yazılamazsa kod yeniden istenmez; [Doğrula] yalnız yazmayı yineler. Yazma bitmeden ekrandan çıkılır ya da uygulama kapanırsa giriş ekranı açılır.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş." · mesaj: "Çok sık denedin. Biraz bekleyip tekrar dene."
- **Yeniden gönderme:** [Tekrar gönder] sonrası mesaj: "Yeni kod gönderildi." Düğme 60 saniye pasif kalır ve geri sayar: "Tekrar gönder (45)". Kayıttan gelindiyse geri sayım ekran açılınca başlar; girişten gelindiyse düğme hemen kullanılabilir.

### Şifremi unuttum (SCR-004)

- **Ölçü ve hizalama:** Üst çubuğun altında açıklama, giriş alanı ve tam genişlikte ana düğme sol hizalı tek sütundur. Gruplar arası 16 dp bırakılır.

- **Yerleşim:** Üst çubuk "Şifremi unuttum" · "Okul e-postanı yaz. Yeni şifre belirlemen için sana 6 haneli bir kod gönderelim." · Okul e-postası · [Kod gönder].
- **Davranış:** Gönderince SCR-005 açılır. Hesabın var olup olmadığı söylenmez; kod sık istendiği için gönderilemezse de SCR-005 açılır.

### Yeni şifre (SCR-005)

- **Ölçü ve hizalama:** Üst çubuğun altında açıklama, kod, şifre, kural ve eylemler tek sütunda. Gruplar arasında 16 dp bulunur. Şifre kuralı alanın 4 dp altındadır. Kaydet ve Tekrar gönder içerik genişliğini doldurur.

- **Yerleşim:** Üst çubuk "Yeni şifre" · "**{e-posta}** adresiyle bir hesap varsa 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · Yeni şifren (göz simgesi; altında şifre kuralı) · [Kaydet] · ikincil [Tekrar gönder] (SCR-003'teki gibi) · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Kaydedince SCR-001 açılır, mesaj: "Şifren değişti." Kod kabul edilip şifre kaydedilemezse kod yeniden istenmez. [Tekrar gönder], kod sık istendiği için gönderilemezse de gönderilmiş gibi davranır.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş." · SCR-002'deki şifre hatası · "Yeni şifren eskisinden farklı olmalı."

### Defter (SCR-028)

- **Ölçü ve hizalama:** Kareli zemin ve tam boy kenar çizgisi. Tarih solda, bakiye ile zil aynı üst sırada, ilgili ikincil metin aşağıda. Yardım iste ve İstekleri gör aynı sırada 8 dp aralıklı; alan yetmezse aynı sırayı koruyarak alt alta geçer. Düğmelerden sonra bölüm başlamadan 26 dp, bölüm başlığı ve ilk satır arasında 12 dp bulunur. Bulmaca bölümü son liste satırının altında, kenar simgesi içerikle hizalıdır. Bulmaca satırının üst ve alt iç boşluğu 14 dp, adı ile alt satırı arası 2 dp'dir.

- **Yerleşim:** Üst çubuk yoktur. Kenar notunda bugünün tarihi · bakiye (`text.display`) ve "kredi", sağda bildirim zili · "Bu hafta 2 kişiye yardım ettin" · [Yardım iste], ikincil [İstekleri gör] · "Bölümünden istekler" başlığı ve en çok 5 CMP-LIST-ITEM (ikincil satır: ilan sahibinin adı) · kırmızı bulmaca satırı, kenar notunda bulmaca simgesi.
- **Bulmaca satırı:** Ad `text.body` `color.note`, alt satır `text.secondary` `color.text-secondary`, sağda `color.note` ok. Ad "Günün bulmacası, 2 kredi"dir (tutar `game_reward`). Yeni kredi kazanılamayacaksa (`game_reward` 0, bugünün ödül sınırı dolmuş ya da günün bütün bulmacaları çözülmüş) yalnız "Günün bulmacası" yazar. Satır her durumda Oyunlar ekranını açar. Alt satırda, aşağıdakilerden uyan ilki yazar:
  1. Günün bütün bulmacaları (bugün dosyası olan etkin oyunlar) çözüldüyse "Bugünkü bulmacaları bitirdin." Bugün hiç bulmaca dosyası yoksa bu durum sayılmaz.
  2. Seri bugün tamamlandıysa "Serini tamamladın. Yarın yeni bir seriye başlayabilirsin."
  3. Seri sürüyorsa "Serin 4 gün. 3 gün daha oyna, 50 kredi kazan."
  4. Seri yoksa "7 gün üst üste oyna, 50 kredi kazan."

  `streak_bonus` 0 ise son iki cümlenin sonu "50 kredi kazan." yerine "serini tamamla." olur; kalan gün en az 1'dir.
- **Boş:** "Bölümünde henüz istek yok." ve [Bütün istekleri gör].
- **Davranış:** Bu hafta yardım edilen kişi sayısı 0 ise satır görünmez.
- **Gün değişimi:** Uygulama öne geldiğinde, ekran son yüklendiğinden beri Türkiye'de gün değişmişse ekran kendiliğinden yenilenir.
- **İstekleri açma:** [İstekleri gör] ve [Bütün istekleri gör], İlanlar'ı "İstekler" seçili açar; oradaki arama ve filtreler temizlenir.

### İlanlar (SCR-006)

- **Ölçü ve hizalama:** Üst çubuğun altında arama alanı ve filtre düğmesi aynı 48 dp yüksekliğinde. Filtre eylemi sağda, arayla 8 dp. Tür seçici arama sırasının 12 dp altında tam genişliktedir. Satırlar kenar notlu. Filtre düğmesi CMP-BUTTON-SECONDARY görünümünde 48 × 48 dp karedir; içinde yalnız simge bulunur. İlan ver düğmesi CMP-BUTTON-PRIMARY görünümündedir; adının solunda, `space.sm` boşlukla `add` simgesi bulunur. Sağ altta, alt menünün üzerinde, içeriğin üstünde yüzer; sağ ve alt kenara `space.lg` uzaktır. Listenin sonunda 80 dp boşluk kalır; düğme son satırı örtmez. Filtre penceresindeki iki kredi alanı eşit genişlikte ve 12 dp aralıklıdır.

- **Yerleşim:** Üst çubuk "İlanlar" ve zil · arama alanı "İlanlarda ara", yanında filtre düğmesi (seçili filtre sayısı rozetle) · CMP-SEGMENT: Hepsi / İstekler / Teklifler · CMP-LIST-ITEM listesi · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Uzaktan", altında "Selin Koç · ★ 4,8". Puanı olmayan kullanıcıda yalnız ad.
- **Filtre penceresi:** "Filtrele" · Kategori (seçim; SCR-008'deki liste; başlangıçta "Bütün kategoriler") · Yapılış şekli (Hepsi / Uzaktan / Yüz yüze) · Üniversite (seçim; başlangıçta "Bütün üniversiteler") · En az kredi, En çok kredi · ikincil [Temizle], [Uygula]. Hatalar, ilgili kredi alanının altında: "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kredi tutarı desteklenen sınırı aşıyor." · en az kredide "En az kredi, en çok krediden büyük olamaz." Hata varken filtre uygulanmaz ve pencere açık kalır.
- **Arama:** klavyedeki ara tuşuna basınca çalışır; alan boşken basılırsa arama kalkar. Seçili filtrelerle birlikte uygulanır.
- **Boş:** sonuç yoksa "Aramana uyan ilan yok." ve [Filtreleri temizle]; hiç ilan yoksa "Henüz ilan yok." ve [İlan ver].

### İlan detayı (SCR-007)

- **Ölçü ve hizalama:** Tür ve zaman satırından 8 dp sonra başlık ve kredi aynı üst hizadadır, araları 12 dp. Başlık alanı genişleyip satıra bölünür. Bilgi satırları sol etiket ve sağ değer kullanır, açıklama bunların altında ayrı bölümdür. Bölümler 16 dp arayla, kişi satırında avatar ile metin 12 dp arayla yerleşir. Alt eylem tam genişliktedir. Başvuruda tutar özeti, not ve eylemler aynı CMP-SHEET akışında görünür.

- **Yerleşim:** Üst çubuk "İlan", sağda favori (kalp) ve üç nokta · "Teklif · Bugün 12.10" · başlık (`text.title`) ve CMP-CREDIT · Kategori, Yapılış şekli, Konum, Kontenjan ("3 kişi, 1 yer dolu") satırları · Açıklama · ilan sahibi satırı: CMP-AVATAR, ad, "★ 4,8 (12) · Matematik, 4. sınıf", hiç değerlendirmesi yoksa "Henüz değerlendirme yok · Matematik, 4. sınıf" (SCR-018'i açar) · altta sabit ana düğme.
- **Görünmeyen satırlar:** uzaktan ilanda Konum, istek ilanında Kontenjan. İlan sahibi favori düğmesini görmez; moderatörün kaldırdığı ilanda düğme kimsede yoktur. Duraklatılmış ve kapalı ilanda düğme görünür.
- **Durum adı:** duraklatılmış ve kapalı ilanda ilk satırın sonuna eklenir: "Teklif · Bugün 12.10 · Kapalı".

| Kim bakıyor | Ana düğme | Üç nokta menüsü |
|---|---|---|
| Başkası, teklif ilanı | [Başvur] | Şikâyet et |
| Başkası, istek ilanı | [Yardım etmek istiyorum] | Şikâyet et |
| Açık rezervasyonu olan | [Başvurunu gör] → SCR-012 | Şikâyet et |
| İlan sahibi | [Düzenle] | Duraklat ya da Yayınla · Kapat ya da Yeniden aç |
| İlan sahibi, kaldırılan ilan | yok | yok |
| Başkası, yayında olmayan ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | Şikâyet et |
| Başkası, moderatörün kaldırdığı ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | yok |

- **Kapatma onayı:** "İlan kapatılsın mı? Bekleyen başvurular reddedilir."
- **Pasif "Yeniden aç":** `accepted` ya da `delivered` rezervasyonu olan (`get_listing_active_count` 0'dan büyük) istek ilanında bu seçenek pasiftir (FR-031).
- **Durumlar:** kaldırılan ilanda sahibine "Bu ilan moderatör tarafından kaldırıldı."; artık görünmeyen ilanda "Bu ilan artık yayında değil." ve [İlanlara dön].
- **Başvuru penceresi, teklif:** "Başvur: {başlık}" · "Bakiyenden **30 kredi** ayrılır ve iş bitene kadar emanette bekler. Başvurun kabul edilmezse geri döner." · "Başvurudan sonra bakiyen: 210 kredi" · Not (isteğe bağlı), 0/500 · [Başvur, 30 kredi]. Bakiye yetmiyorsa düğme pasiftir: "Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor."
- **Başvuru penceresi, istek:** "Başvur: {başlık}" · "Kabul edilirsen ve iş tamamlanırsa 36 kredi alırsın (40 kredi, %10 kesinti)." · Not (isteğe bağlı) · [Başvur].
- **Kredi bu arada değiştiyse** (FR-045) başvuru açılmaz; ekran yeni krediyle yenilenir ve mesaj: "İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur."
- **İlanın durumu bu arada değiştiyse** (`state_changed`) pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir, ekran ve bakiye yenilenir. Yanıtı gelmeyen bir başvuru yeniden gönderilince de böyle olur; ilk başvuru kaydedilmişse ekran onu gösterir.
- **Mesaj:** "Başvurun gönderildi."

### İlan ver / İlanı düzenle (SCR-008)

- **Ölçü ve hizalama:** Tür seçici, alanlar ve eylemler tek sütunda. Gruplar arası 14 dp, bitişik yöntem seçenekleri tam içerik genişliğinde. Çok satırlı açıklama en az 96 dp yüksekliğinde, sayaç alanın altında sağda. Kaydet veya Yayınla tam içerik genişliğinde, klavyeyle birlikte kaydırılabilir.

- **Yerleşim:** Üst çubuk "İlan ver" ya da "İlanı düzenle" · CMP-SEGMENT: Yardım istiyorum (`request`) / Yardım ediyorum (`offer`) · Başlık, 0/80 · Kategori (seçim) · Açıklama, 0/2000 · Kredi · Kontenjan (yalnız teklifte): "Aynı anda kaç kişiye yardım edebilirsin?" · Yapılış şekli (Uzaktan / Yüz yüze / İkisi de) · Konum, örnek metin "Ör. Merkez kütüphane, 2. kat" · [Yayınla]; düzenlerken [Kaydet].
- **Kredi alanının altı:** istekte "Birini kabul ettiğinde bakiyenden ayrılır."; teklifte "Her iş tamamlanınca %10 kesintiyle hesabına geçer." (oran `platform_fee_percent`).
- **Başlangıç değerleri:** yeni ilanda "Yardım istiyorum" ve "Uzaktan" seçili, kontenjan 1'dir.
- **Davranış:** "Uzaktan" seçilince Konum gizlenir. Düzenlerken tür değiştirilemez. Kategori listesinde ana kategori ve altında girintili alt kategorileri durur; ikisi de seçilebilir. Seçilen alt kategori "Dersler › Matematik" diye yazılır.
- **Hatalar:** "Başlık 5–80 karakter olmalı." · "Açıklama 20–2000 karakter olmalı." · "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kontenjan 1–99 arasında bir tam sayı olmalı." · "Kontenjan, süren iş sayısından az olamaz." · "Konumu yaz." · "Bu alanı doldur."
- **Mesajlar:** "İlanın yayında." · "İlanın güncellendi."
- **Yayınlanınca** formun yerine yeni ilanın detayı (SCR-007) açılır.
- **Yeniden gönderme:** Yeni ilanda ilk gönderimden sonra tür seçimi pasif olur. İlan önceki denemede kaydedildiyse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa "İlanın yayında." gösterilir (ARCH-010).
- **Kaydederken ilan kaldırılmışsa** form kapanır, ilan detayı (SCR-007) güncel hâliyle açılır ve "Bu arada durum değişti. Ekran yenilendi." orada görünür.

### İlanlarım (SCR-009)

- **Ölçü ve hizalama:** Kenar notlu satırda durum ve başvuru/kontenjan metni başlığın altına açılır. Kredi, satırın üstüne hizalıdır (CMP-LIST-ITEM). Liste satırları kayar. İlan ver düğmesi ve listenin sonundaki boşluk SCR-006'daki gibidir; düğme güvenli alanın üstünde durur.

- **Yerleşim:** Üst çubuk "İlanlarım" · CMP-LIST-ITEM listesi, en yeni ilan üstte, 20'şer · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Yayında", altında varsa "2 başvuru bekliyor" ve teklifte "Kontenjan: 3 kişi, 2 yer dolu".
- **Davranış:** Satır SCR-007'yi açar; düzenleme ve durum değiştirme oradadır.
- **Boş:** "Henüz ilanın yok." ve [İlan ver].

### Favoriler (SCR-010)

- **Ölçü ve hizalama:** Dolu listede SCR-006 satır geometrisi kullanılır. Boş görünüm sola hizalıdır: simge, metin ve düğme alt alta durur, araları 12 dp'dir (UX-001).

- **Yerleşim:** Üst çubuk "Favoriler" · satırlar SCR-006 ile aynıdır; en yeni ilan üstte, 20'şer.
- **Davranış:** Satır SCR-007'yi açar. İlan favoriden yalnız orada çıkarılır; listede çıkarma düğmesi yoktur.
- **Boş:** kalp simgesi, "Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün." ve [İlanlara göz at].
- **Favorilerin hiçbiri yayında değilse:** aynı simge ve düğmeyle "Favori ilanların şu an yayında değil. Yeniden yayınlanınca burada görünür."

### Rezervasyonlarım (SCR-011)

- **Ölçü ve hizalama:** Üst çubuk altında tam genişlikte iki eşit sekme bulunur. Grup başlıkları içerik sütunuyla sol hizalanır. Satırlarda kenar notu solda, başlık ve kişi/durum metinleri ortadaki içerikte, kredi sağda. Bölümler arasında 16 dp boşluk bulunur.

- **Yerleşim:** Üst çubuk "Rezervasyonlarım" ve zil · CMP-SEGMENT: Süren / Geçmiş · CMP-LIST-ITEM listesi. Kenar notu, durumun son değiştiği tarihtir (`status_changed_at`); en yeni üstte.
- **Satır:** ilanın başlığı; ikincil "Selin Koç · Yardım alıyorsun" ya da "Yardım ediyorsun"; altında durum adı.
- **Süren:** "Sıra sende" ve "Karşı taraf bekleniyor" başlıklarıyla iki bölümdür. Sıra sende bölümünde durum adı `color.text` rengindedir ve 700 kalınlıktadır. Boş bölümün başlığı gösterilmez.

| Durum | Kullanıcı kim | Sıra kimde | Ekrandaki ad |
|---|---|---|---|
| `requested` | ilan sahibi | onda | Yeni başvuru |
| | başvuran | karşı tarafta | Yanıt bekleniyor |
| `accepted` | yardım eden (satıcı) | onda | Sürüyor |
| | yardım alan (alıcı) | karşı tarafta | Sürüyor |
| `delivered` | yardım alan (alıcı) | onda | Onayını bekliyor |
| | yardım eden (satıcı) | karşı tarafta | Onay bekleniyor |
| `disputed` | iki taraf | karşı tarafta | İtiraz inceleniyor |
| `completed` · `rejected` · `cancelled` · `refunded` | iki taraf | Geçmiş | Tamamlandı · Reddedildi · İptal edildi · İade edildi |

- **Geçmiş:** Kullanıcının değerlendirmediği tamamlanmış işte durum adının yanında "Değerlendir" yazar; bu satır SCR-012'yi değerlendirme penceresi açık olarak açar.
- **Yükleme:** Süren işler hepsi birden, Geçmiş 20'şer yüklenir.
- **Boş:** Süren: "Süren bir işin yok." ve [İlanlara göz at]. Geçmiş: "Henüz biten bir işin yok."

### Rezervasyon detayı (SCR-012)

- **Ölçü ve hizalama:** Durum başlığı ve açıklama 8 dp aralıkla. İlan ve kişi sıraları bölüm olarak ayrılır, ikonlar ve kredi öğeleri dikey ortalanır. Başvuru notu varsa kendi başlığının altında, Adımlar dikey zaman çizelgesidir. İki alt eylem aynı sırada eşit genişliğe sahiptir. %130 ölçekte sığmazsa sıraları korunarak alt alta geçer. Değerlendirme ve itiraz CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Rezervasyon", sağda sohbet simgesi (SCR-014) · durum adı (`text.title`) ve açıklama · ilan satırı (başlık, "Teklif · 30 kredi emanette", CMP-CREDIT; SCR-007'yi açar) · karşı taraf satırı (SCR-007'deki ilan sahibi satırıyla aynı; SCR-018'i açar) · Başvuru notu (varsa) · İtiraz nedeni ve Moderatörün gerekçesi (varsa) · Adımlar · altta sabit düğmeler.
- **Sohbet simgesi:** Ekran okuyucu adı "Sohbet"tir. Karşı tarafla sohbet altta açıksa ona dönülür, ikincisi açılmaz.
- **Adımlar:** Başvuru, Kabul, İş tamamlandı ve sonuç; gerçekleşenlerde onay simgesi ve tarih, ötekilerde boş daire. İş sürerken dört adımın hepsi görünür. Son adımın adı iş bitene kadar "Sonuç", bitince durumun adıdır. Biten işte gerçekleşmemiş adımlar gösterilmez.
- **Açıklama metinleri** (burada metni olmayan durumda yalnız durum adı görünür):
  - Yeni başvuru, istek: "Kerem Tunç yardım etmek istiyor. Kabul edersen bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." İlan satırında "Kabulden sonra bakiyen 220 kredi"; bakiye yetmiyorsa yalnız "İstek".
  - Yeni başvuru, teklif: "Elif Aydın senden yardım istiyor. 30 kredisi emanette bekliyor."
  - Onayını bekliyor: "Selin Koç işi tamamladığını bildirdi. 22 Ara 16.20 tarihine kadar yanıt vermezsen iş kendiliğinden tamamlanır." (teslim anı + `auto_complete_hours`)
  - Yardım edene Yeni başvuru, Yanıt bekleniyor, Sürüyor ve Onay bekleniyor durumlarında: "Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti)." Durumun başka açıklaması varsa onun altında ayrı satırdadır.
  - İtirazda iki tarafa "İtiraz nedeni" başlığıyla itiraz nedeni, karardan sonra "Moderatörün gerekçesi" başlığıyla gerekçe de gösterilir (FR-044).

| Durum | Kim | Düğmeler |
|---|---|---|
| `requested` | ilan sahibi | [Reddet] · [Kabul et] |
| | başvuran | [Başvurudan vazgeç] |
| `accepted` | yardım eden | [İşi iptal et] · [Tamamlandı] |
| | yardım alan | [İtiraz et] |
| `delivered` | yardım alan | [İtiraz et] · [Yardımı aldım] |
| | yardım eden | yok |
| `completed` | değerlendirmemiş taraf | [Değerlendir] |
| diğer | | yok |

- **Düğmelerin görünümü:** Yan yana iki düğmeden soldaki ikincil, sağdaki birincildir. Tek başına duran [Başvurudan vazgeç] ve [İtiraz et] ikincil, [Değerlendir] birincildir.
- **Pasif [Kabul et]:** "Kontenjanın dolu. Önce süren işlerden biri bitmeli." · "Bakiyen yetmiyor. 10 kredin var, 20 kredi gerekiyor." Neden, düğmelerin üstünde hata simgesiyle `text.note` ve `color.error` ile yazar.
- **Onay soruları (UX-006):** istek ilanında "Başvuru kabul edilsin mi? Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." · teklif ilanında "Başvuru kabul edilsin mi? 30 kredi iş bitene kadar emanette kalır." · "İşi tamamladığını bildiriyor musun? Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca hesabına geçer." (düğmesi [Tamamlandı]) · "Yardımı aldığını onaylıyor musun? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. İşlem geri alınamaz." · "Başvuru reddedilsin mi?" · "Başvurudan vazgeçilsin mi?" (düğmesi [Vazgeç]) · "İş iptal edilsin mi? Kredi karşı tarafa geri döner."
- Alıcı onayında `{kesinti}`, rezervasyon fiyatı ile dondurulmuş kesinti oranından aşağı yuvarlanarak hesaplanır. `{net}`, fiyat eksi kesintidir. Örneğin 30 kredi ve %10 için 27 ve 3 yazılır, kesinti yoksa 0 yazılır.
- **Mesajlar:** "Başvuru kabul edildi." · "Başvuru reddedildi." · "Başvurundan vazgeçtin." · "İş iptal edildi." · "Karşı tarafın onayı bekleniyor."
- **Değerlendirme penceresi:** "Selin Koç ile deneyimin nasıldı?" · 5 yıldız (38 birim, `color.primary`; ekran okuyucu adları "1 yıldız" … "5 yıldız") · Yorum (isteğe bağlı), 0/500 · ikincil [Sonra], [Gönder]. [Yardımı aldım] onaylanınca kendiliğinden açılır; bu açılışta sorunun üstünde "Kredi aktarıldı." (`text.body` `color.text`) yazar, ayrıca CMP-MESSAGE gösterilmez. Yıldız seçilmeden [Gönder] pasiftir. Mesaj: "Değerlendirmen gönderildi."
- **İtiraz penceresi:** "İtiraz et" · "Karar verilene kadar 30 kredi emanette kalır. Kararı veren moderatör, **bu kişiyle sohbetinin tamamını okuyabilir.**" · "Ne oldu?", 0/500 · [İtirazı gönder]. Hata: "Ne olduğunu yaz." Mesaj: "İtirazın alındı."
- **İşlem sırasında durum değiştiyse** (`state_changed`; değerlendirmede `alreadyExists`) açık pencere kapanır, "Bu arada durum değişti. Ekran yenilendi." gösterilir, ekran ve bakiye yenilenir.

### Sohbetler (SCR-013)

- **Ölçü ve hizalama:** Kenar notlu konuşma satırında karşı taraf ve son mesaj sol hizalı. Son mesaj tek satıra sığmazsa üç noktayla kısalır. Rozet sağda dikey ortalıdır. Satırlar arasında 1 dp ayırıcı vardır.

- **Yerleşim:** Üst çubuk "Sohbet" ve zil · liste, en yeni üstte, 20'şer; kenar notu son mesajın tarihidir.
- **Satır:** karşı tarafın adı, altında tek satıra kısaltılmış son mesaj; kendi mesajının başında "Sen: ". Okunmamış mesaj varsa ad `color.primary` 700 ve sağda sayısı (CMP-BADGE), yoksa ad `color.text` 400. Ekran okuyucu rozeti "3 okunmamış mesaj" diye okur; Sohbet sekmesindeki rozet de böyle okunur.
- **Boş:** "Henüz sohbetin yok. İlk başvuruyla birlikte sohbet açılır." ve [İlanlara göz at].

### Sohbet (SCR-014)

- **Ölçü ve hizalama:** Mesaj listesinin iç boşluğu yatay 20, dikey 14 dp. Mesajlar arasında 10 dp, ortalı tarih ayırıcısında üst ve altta 2 dp ek aralık. Balonun maksimum genişliği min(264 dp, kullanılabilir içerik genişliği), iç boşluğu yatay 12, dikey 8 dp, köşesi radius.sm. Gönderen sağda, karşı taraf solda. Saat balonun içinde sağ altta. Sistem kartları tam genişlik, iç boşluğu yatay 12, dikey 9 dp, simge/metin aralığı 8 dp ve çizgisi 1 dp. Yazma çubuğunun iç boşluğu solda 20, sağda 12, üstte ve altta 10 dp. Yazma alanı ile gönder düğmesi 8 dp arayla, metin alanı kalan genişliği alır. Salt okunur görünümde yazma sırası bulunmaz.

- **Yerleşim:** Üst çubukta karşı tarafın adı (SCR-018'i açar) ve üç nokta · gün ayırıcılarıyla mesajlar · altta "Mesaj yaz" alanı ve gönder simgesi.
- **Mesaj:** kendi mesajın sağda, `color.primary` zemin ve `color.on-primary` metin; karşı tarafınki solda, `color.surface` zemin ve `color.divider` çerçeve. Metin `text.body`, altındaki saat `text.nav` boyutundadır. Saat kendi mesajında `color.on-primary`, ötekilerde `color.text-secondary` rengindedir.
- **Silinen ve kaldırılan mesaj:** yazanın tarafında durur; iki tarafta da `color.surface` zemin, `color.divider` çerçeve ve `color.text-secondary` metin. Saati kalır.
- **Sistem mesajı:** tam genişlikte kart; `color.surface` zemin, `color.divider` çerçeve, köşe `radius.sm`. Solda ilanın başlığı (`text.secondary` 700 `color.primary`) ve altında olay metni (`text.secondary` `color.text`; FR-051), sağda saat (`text.nav`) ve sağ ok; ikisi de `color.text-secondary`. Dokununca SCR-012 açılır.
- **Yazma çubuğu:** `color.surface` zemin, üstte 1 birimlik `color.nav-border` çizgi. Alan CMP-INPUT'tur ve metin uzadıkça 5 satıra kadar büyür; karakter sayacı yoktur. Gönder simgesi `color.primary` rengindedir, pasifken %40 opaktır.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır.
- **Uzun basınca:** kendi mesajında silme onayı (UX-006): "Mesaj silinsin mi?", altında "Mesaj iki tarafta da silinir.", düğmesi [Sil]. Silinince ayrıca mesaj gösterilmez. Karşı tarafın mesajında menü çıkmaz, şikâyet penceresi doğrudan açılır.
- **Davranış:** Alan boşken gönder pasiftir; 2000 karakterden fazlası yazılamaz.
- **Gönderim durumu:** Mesaj gönderilirken saatin yerinde "Gönderiliyor" yazar. Gönderilemeyen mesajda saat yoktur; balonun altında hata simgesiyle "Gönderilemedi. Tekrar dene" (`text.note` `color.error`) yazar, dokununca yeniden gönderilir. Gönderilemeyen mesaj telefonda saklanmaz; sohbetten çıkınca kaybolur.
- **Ekran okuyucu:** Mesaj, yazanın adıyla okunur: "Sen" ya da "Selin Koç". Gönder simgesinin adı "Gönder"dir.
- **Engel varsa** yazma alanının yerinde: "Bu sohbete mesaj yazılamıyor." Engeli koyan kişi metnin sağında ikincil [Engeli kaldır] düğmesini de görür; araları `space.sm`, ikisi dikey ortalıdır. Sığmayan metin alt satıra geçer.
- **Engel denetimi:** sohbet açılınca, başka ekrandan dönülünce, uygulama öne gelince, mesaj gönderimi reddedilince ve sohbet kapalıyken yeni mesaj ya da sistem kartı gelince yapılır. Engel kalktıysa yazma alanı kendiliğinden açılır.

**İtiraz incelemesinde** (moderatör ve admin, salt okunur):

- **Yerleşim:** Üst çubuk "Sohbet incelemesi", üç nokta yoktur · gün ayırıcılarıyla mesajlar · yazma alanının yerinde "Bu sohbeti yalnız okuyabilirsin."
- **Mesaj:** yardım alanın mesajları solda (karşı tarafın mesajı görünümünde), yardım edeninkiler sağda (kendi mesajın görünümünde). Her mesajın üstünde yazanın adı bulunur. Taraflar, incelenen rezervasyona göre belirlenir.
- **Silinen ve kaldırılan mesaj:** metin görünür; başında gönderenin sildiğinde "Silindi:", moderatörün kaldırdığında "Kaldırıldı:" yazar. İkisi birden olduysa "Kaldırıldı:" yazar.
- **Davranış:** Sistem mesajı kartlarına dokunulmaz; uzun basma menüsü yoktur.

### Bildirimler (SCR-022)

- **Ölçü ve hizalama:** Kenar notu solda, başlık ve varsa alt satır içerik sütununda. Başlık ile alt satır arası 2 dp, satır çerçevesi 1 dp ayırıcı. Okundu ve okunmadı aynı satır ölçülerini kullanır.

- **Yerleşim:** Üst çubuk "Bildirimler", sağda "Hepsini okundu işaretle" simgesi · liste; kenar notu bildirimin tarihidir. Metinler FR-070'tedir.
- **Satır:** okunmamış bildirimin başlığı `color.primary` 700, okunmuşunki `color.text` 400.
- **Davranış:** Dokununca ilgili ekran hemen açılır, bildirim aynı anda okundu işaretlenir; işaretlenemezse hata gösterilmez ve bildirim okunmamış kalır. Yeni mesaj bildirimi sohbet açıldığında, FR-054 okuma sınırına göre işaretlenir. 20'şer yüklenir.
- **Hepsini okundu işaretle:** Listede görünen en yeni bildirime kadar bütün bildirimler okundu olur, "Yeni mesaj" bildirimleri de dahildir. Sohbet sekmesindeki sayı değişmez. Okunmamış bildirim yokken simge pasiftir.
- **Ekran okuyucu:** Zil "Bildirimler, 2 okunmamış", okunmamış bildirim yoksa "Bildirimler" diye okunur. Okunmamış satır "Okunmamış: Yeni mesaj, Selin Koç", okunmuş satır "Yeni mesaj, Selin Koç" diye okunur.
- **Okunamayan kayıt:** İlgili kayıt artık okunamıyorsa (ör. kaldırılan değerlendirme) bildirimin alt satırı boş kalır.
- **Boş:** "Henüz bildirimin yok."

### Oyunlar (SCR-015)

- **Ölçü ve hizalama:** Seri başlığı, açıklaması ve kareler blok halinde. Kareler 40 × 40 ve bitişiktir; ortak kenarları üst üste biner. Oyun satırları tam içerik genişliğinde, üstlerinde ve listenin sonunda 1 dp `color.divider` çizgi. Satırın solunda 44 × 44, `color.nav-border` zeminli ve `radius.sm` köşeli kutuda `color.primary` simge; ortada oyun adı (`text.item` `color.primary`) ve 2 dp altında durum (`text.secondary` `color.text-secondary`); sağında ok. Gün yenilenme metni (`text.secondary` `color.text-secondary`) liste bitiminin 16 dp altında ortalıdır.

- **Yerleşim:** Üst çubuk "Günün bulmacaları" · seri başlığı (`text.title` `color.primary`) ve açıklaması · seri kareleri · Sudoku, Mini Sudoku, Queensguard satırları · "Yeni bulmacalar her gece 00.00'da gelir."

| Seri | Başlık | Açıklama | Dolu kareler |
|---|---|---|---|
| sürüyor | "Serin 5 gün" | "2 gün daha oyna, 50 kredi kazan." | serideki gün sayısı kadar |
| bugün tamamlandı (`last_play_date` bugün, `current_streak` 0) | "Serini tamamladın" | "Yarın yeni bir seriye başlayabilirsin." | hepsi |
| yok | "Serin yok" | "7 gün üst üste oyna, 50 kredi kazan." | hiçbiri |

- **Ayarların etkisi:** `streak_bonus` 0 ise açıklamalar "2 gün daha oyna, serini tamamla." ve "7 gün üst üste oyna, serini tamamla." olur. Seri uzunluğu kullanıcının serisine eşit ya da ondan küçükse kalan gün 1 yazar ve son kare boş kalır.
- **Seri kareleri:** `streak_days` kadar kare, `color.primary` 1 dp çerçeve. Dolu kareler `color.primary` zemin ve `color.on-primary` onay simgesi, ötekiler `color.surface` zemin ve gün sayısı (`text.secondary` `color.text-secondary`). Sığmayan kareler alt satıra geçer.
- **Oyun satırı:** simge, ad, "Orta · 2 kredi" ya da "Orta · Yarım kaldı" ya da "Orta · Çözüldü". Bulmacadan ödül alınmayacaksa (`game_reward` 0 ya da bugünün ödül sınırı dolmuş) kredi yerine yalnız "Orta" yazar. Zorluk adları: "Kolay" (`easy`), "Orta" (`medium`), "Zor" (`hard`), "Uzman" (`expert`). Çözülen bulmacada okun yerinde `check_circle` (`color.primary`) bulunur.
- **Davranış:** Çözülen bulmaca yeniden açılmaz. Günün dosyası olmayan oyunun satırı pasiftir: "Bugün bu bulmaca yok."; simgesi ve adı `color.text-secondary` rengindedir, sağı boştur. Etkin olmayan oyunun (`is_active = false`) satırı görünmez. Etkin oyun yoksa satırların yerinde boş durum görünür: `extension_outlined` ve "Şu an oynanacak bulmaca yok." Defter ekranı, tamamlanan bulmaca hesabında aynı etkin oyun kümesini kullanır.
- **Gün değişimi:** Satıra dokunulduğunda Türkiye'de gün değişmişse bulmaca açılmaz, ekran yeni günün bulmacalarıyla yenilenir.

### Sudoku ve Mini Sudoku (SCR-016)

**Sabit Sudoku girdileri.** Diziler satır sırasıyla, 0 boş. Sol üstten itibaren ilk boş seçili. 9 × 9 başlangıç `530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / 060000280 / 000419005 / 000080079`; çözüm `534678912 / 672195348 / 198342567 / 859761423 / 426853791 / 713924856 / 961537284 / 287419635 / 345286179`. 6 × 6 başlangıç `100406 / 050120 / 204060 / 060200 / 305010 / 012045`; çözüm `123456 / 456123 / 234561 / 561234 / 345612 / 612345`. Çözümler yalnız yerel veritabanı testi ve sahte servis girdisindedir.

- **Ölçü ve hizalama:** Tahta ortalı ve kare. 360 dp’de 9 × 9 tahta hücreleri 35 dp; daha dar kullanılabilir alanda, dış çizgileri de alana sığdıracak biçimde hücreler eşit küçülür. 6 × 6 aynı dış tahta genişliğini paylaşır. Dış çizgi ve kutular arası çizgi 2 dp, diğer hücre çizgileri 1 dp. Rakam ortalı 20 dp. Notlar hücrede artan sıra ile eşit sütunlara yerleşir, en çok 10 dp. Tahta, mod seçici ve tuş takımı dikey 16 dp aralıklıdır. Tuşlar en çok beş sütunda, 8 dp aralıkla, sağa ve aşağı artan sırada; 48 dp yüksek, `color.surface` zemin, 1 dp `color.divider` çerçeve, `radius.sm` köşe, rakam 20 dp 700 `color.primary`. Kazanma penceresi CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk oyunun adı, sağda "Orta · 2 kredi" (`text.secondary` `color.text-secondary`; ödül alınmayacaksa Oyunlar'daki gibi yalnız "Orta") · tahta · CMP-SEGMENT: Rakam / Not · 1–9 ve silme tuşları (5 sütun) · "Her satırda, sütunda ve kutuda 1–9 birer kez bulunur."
- **Tahta:** kutu çizgileri `color.primary` kalın, hücre çizgileri `color.divider`. Verilen rakamlar `color.text` 700 ve değişmez; kullanıcının rakamları `color.primary`. Seçili hücre `color.divider`, aynı satır, sütun ve kutu `color.grid` zemin.
- **Davranış:** Aynı satır, sütun ya da kutuda tekrar eden rakam kırmızı ve altı çizilidir. Not seçiliyken hücreye küçük aday rakamlar yazılır. Hücredeki rakamın tuşuna yeniden basınca rakam silinir. Süre, ipucu ve geri alma yoktur.
- **Gönderme:** Tahta dolunca ve tekrar eden rakam yoksa çözüm kendiliğinden gönderilir. Sunucu kabul etmezse mesaj: "Henüz doğru değil. Rakamlarını kontrol et." Bu tahta, bir hücresi değişmeden yeniden gönderilmez; ekrandan çıkıp dönünce de böyledir. Çözüm bağlantı ya da başka bir hata yüzünden gönderilemezse UX-007'deki mesaj çıkar, tahta korunur ve altında ikincil [Tekrar gönder] görünür. Gönderilememiş dolu tahta yeniden açılınca kendiliğinden gönderilmez, [Tekrar gönder] ile gelir.
- **Gönderme sürerken:** Tahta kilitlidir, üst çubuğun altında ince ilerleme çizgisi görünür ve geri tuşu yanıt gelene kadar (en çok 10 saniye) çalışmaz.
- **Ekran okuyucu ve yazı boyutu:** Hücre konumu ve içeriğiyle okunur: "3. satır, 5. sütun, 7"; boşsa "boş", notluysa "notlar 1, 7"; tekrar eden rakama ", hatalı" eklenir. Silme tuşunun adı "Sil"dir. Tahtadaki rakamlar ve notlar telefonun yazı boyutuyla büyümez, öteki metinler büyür.
- **Mini Sudoku:** 6 × 6 tahta, 1–6 tuşları, 3 sütun × 2 satır kutular; metinde "1–6".

### Queensguard (SCR-017)

**Sabit Queensguard girdisi.** Görsel 8 × 8’de satır ve sütun sıfır indeksli. Bölge satırları `00000011 / 00000111 / 00022211 / 00222333 / 44422333 / 44455566 / 44556666 / 77556666`; `(0,0)` çarpı, `(1,2)` taç. 10 × 10 çözüm testinde 100 hücreyi `region(row,column)=row` ile üret. Taç sütunları sıfır indeksli `[3,0,6,4,7,5,2,8,1,9]`. 5 ve 12 boyutları da satır bölgeli boş tahta ile sınanır.

- **Ölçü ve hizalama:** Tahta kare ve ortalıdır. 360 dp’de 8 × 8 örneğinde hücre 39 dp. Diğer boyutlar 316 dp dış çerçeveye eşit hücrelerle sığar; kullanılabilir alan darsa tahta küçülür. Her bölge ve tahta çizgisi aşağıdaki kendi 2 dp kuralına uyar. Tahta, açıklama, dokunma yönergesi ve temizleme düğmesi arasında 16 dp aralık bulunur. Kazanma penceresi CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Queensguard", sağda "Zor · 2 kredi" (ödül alınmayacaksa yalnız "Zor") · tahta · "Her satırda, her sütunda ve kalın çizgiyle ayrılan her bölgede bir taç olmalı. Taçlar çapraz da olsa yan yana gelemez." · "Bir kez dokun: çarpı. İki kez dokun: taç. Üçüncü dokunuş temizler." · ikincil [Tahtayı temizle].
- **Tahta:** bölgeler `color.primary` kalın çizgiyle ayrılır. Zeminleri `color.surface`, `color.grid`, `color.nav-border` ve `color.divider` tonlarındandır; komşu bölgeler farklı tondadır. Kareler tahta ekrana sığacak kadar küçülür (5–12 kare). Taç simgesi uygulamada çizilir.
- **Çizim:** Bitişik hücre sınırları 1 birim `color.divider`; `color.divider` zeminli bölgenin içinde `color.surface`. Farklı bölge sınırları ve dış çerçeve 2 birim `color.primary`. Komşuluk ortak kenardır. Bölge etiketleri sayısal artan sırayla, tonlar `color.surface`, `color.grid`, `color.nav-border`, `color.divider` sırasıyla denenir. İlk geçerli renk dizisi seçilir. Dört tonla geçerli dizi yoksa her bölgeye kendinden önce atanmış komşularda en az kullanılan ton verilir, eşitlikte listedeki ilk ton kullanılır. Taç hücre kenarının %60 genişliğindedir ve ortalanır. `24 × 24` çizim alanında dolu, çerçevesiz yol noktaları sırayla `(3,7), (8,12), (12,4), (16,12), (21,7), (19,18), (5,18)` olur ve başlangıç noktasına kapanır. Normal taç `color.primary`, hatalı taç `color.note` ve altı çizilidir; çizgi taç genişliğinde, tacın 2 birim altında, 2 birim kalınlığında ve `color.note` rengindedir.
- **Davranış:** Kurala uymayan taçlar kırmızı ve altı çizilidir. Taç sayısı tahta boyuna ulaşınca ve hata yoksa çözüm kendiliğinden gönderilir; gönderilemezse SCR-016'daki gibi [Tekrar gönder] görünür. Temizleme onayı: "Bütün taçlar ve çarpılar silinsin mi?" · [Temizle]. Tahta boşken [Tahtayı temizle] pasiftir.
- **Ekran okuyucu:** Kare; konumu, bölgesi ve durumuyla okunur: "3. satır, 5. sütun, 2. bölge, taç". Durum "boş", "çarpı" ya da "taç"tır; kurala uymayan taca ", hatalı" eklenir. Bölgeler, etiketlerinin artan sırasıyla 1'den numaralanır.

### Kazanma penceresi (SCR-016 ve SCR-017)

- **Yerleşim:** "Çözdün!" (`text.item` `color.primary`) · solda "+2" dairesi, 14 dp sağında alt alta "2 kredi hesabına geçti." ve "Serin 5 gün. 2 gün daha oyna, 50 kredi kazan." · tam genişlikte birincil [Diğer bulmacalar] (SCR-015).
- **Durumlar:** seri tamamlandıysa "7 günlük seri tamam! 50 kredi daha kazandın."; günlük ödül sınırı dolduysa "Bugünün ödül sınırı doldu, ama serin sürüyor." Serinin tamamlandığı gün sınır metni "Bugünün ödül sınırı doldu." olur ve o gün kazanılan sonraki bulmacalarda seri cümlesi yazmaz. Ödül yazılmadıysa kredi dairesi ve "hesabına geçti" cümlesi yoktur. `streak_bonus` 0 ise seri cümleleri "Serin 5 gün. 2 gün daha oyna, serini tamamla." ve "7 günlük seri tamam!" olur; kalan gün en az 1'dir.
- **Kapanınca:** pencere geri tuşuyla kapatılırsa da SCR-015 açılır.
- **Gece yarısı geçtiyse** kazanma yerine: "Yeni gün başladı. Bu bulmacanın süresi doldu." ve [Yeni bulmacalar].

### Profil, kendi (SCR-018)

- **Ölçü ve hizalama:** Kimlik sırası: 72 dp avatar solda, kimlik bloğu 12 dp sağında ve üstten hizalı. Hakkında yazısı kimlik alanının 16 dp altında. Kendi profilinde menü satırında sol simge ve etiket, varsa değer sağda; bölümler arası 16 dp ve satır ayırıcısı 1 dp. Başkasının profilinde değerlendirme satırında yıldız, yorum ve imza solda, varsa menü sağ üstte.
- **Yazı biçimleri:** Ad `text.title` `color.primary`. Bölüm ve sınıf ile üniversite, ayrı satırlarda `text.secondary` `color.text-secondary`. Puan satırı `text.secondary` `color.text`; hiç değerlendirme yoksa metni `color.text-secondary`. Hakkında yazısı ve menü satırının adı `text.body` `color.text`. Bölüm başlıkları ("Moderasyon", "Yönetim", "Değerlendirmeler") `text.section` `color.text`, altında 6 dp boşluk. Puan ve değerlendirme yıldızları 16 birimdir; ekran okuyucu değerlendirmenin yıldızlarını "5 üzerinden 4 yıldız" diye okur.

- **Yerleşim:** Üst çubuk "Profil" ve zil · CMP-AVATAR (72 × 72), yanında ad (`text.title`), "Bilgisayar Mühendisliği, 3. sınıf", üniversite ve "★ 4,7 (9)" · hakkında yazısı (varsa) · ikincil [Profili düzenle] (SCR-019) · menü satırları · alt menü.
- **Menü satırı:** en az 50 birim yükseklik, üstte `color.divider` çizgi; solda `color.primary` simge, 12 dp sağında ad, sağda `text.secondary` `color.text-secondary` bilgi ve `color.text-secondary` sağ ok.

| Bölüm | Satır | Sağdaki bilgi | Açtığı ekran | Kim görür |
|---|---|---|---|---|
| başlıksız | Kredi hareketleri | "240 kredi" | SCR-020 | herkes |
| | İlanlarım | yok | SCR-009 | herkes |
| | Favoriler | yok | SCR-010 | herkes |
| | Değerlendirmelerim | değerlendirme sayısı; 0 ise yazılmaz | kendi profilinin başkalarına görünen hâli | herkes |
| | Engellenenler | yok | SCR-021 | herkes |
| Moderasyon | Şikâyetler ve itirazlar | "4 açık" (SCR-023'teki iki sekmenin toplamı; 0 ise yazılmaz) | SCR-023 | ROLE-MODERATOR, ROLE-ADMIN |
| | Kullanıcılar | yok | SCR-027 | ROLE-MODERATOR, ROLE-ADMIN |
| Yönetim | Ekonomi ayarları | yok | SCR-025 | ROLE-ADMIN |
| | İstatistikler | yok | SCR-026 | ROLE-ADMIN |
| en altta, ayrı | Çıkış yap (sağ ok yok) | yok | SCR-001 | herkes |

- **Davranış:** [Çıkış yap] onay sormaz. Hiç değerlendirme yoksa yıldızın yerinde "Henüz değerlendirme yok" yazar.

### Profil, başkasının (SCR-018)

- **Yerleşim:** Üst çubuk "Profil", sağda üç nokta · kimlik bölümü ve hakkında yazısı, kendi profildeki gibi · "Değerlendirmeler (12)" başlığı ve liste. E-posta ve bakiye görünmez.
- **Değerlendirme:** üstte `color.divider` çizgi, dikey iç boşluk 10 dp; beş yıldız (dolular `color.primary`, boşlar `color.text-secondary`), yorum (varsa; `text.body` `color.text`), "Elif Aydın · Bugün" (tarihte saat yazmaz; `text.secondary` `color.text-secondary`), araları 2 dp; sağda üç nokta: Şikâyet et (kullanıcının kendi yazdığı değerlendirmede görünmez). En yeni üstte, 20'şer yüklenir.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır. Kullanıcı kendi profilini "Değerlendirmelerim"den ya da değerlendirme bildiriminden açtıysa bu menü görünmez; değerlendirmelerdeki Şikâyet et kalır.
- **Engelleme onayı:** "Bu kişi engellensin mi? Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren işleriniz devam eder." · [Engelle]. Engeli kaldırmak onay sormaz.
- **Boş:** "Henüz değerlendirme yok." Hiç değerlendirme yoksa "Değerlendirmeler" başlığı görünmez.
- **Mesajlar:** "Kişi engellendi." · "Engel kaldırıldı."

### Profili düzenle (SCR-019)

- **Ölçü ve hizalama:** Fotoğraf kutusu 72 dp ve işlem bağlantıları 12 dp sağında. Ardından 14 dp aralıklı bir sütunda düzenlenebilir alanlar, salt okunur hesap bilgileri ve geniş Kaydet düğmesi. Hakkında kutusu en az 96 dp ve sayaç sağ altındadır.
- **Yazı biçimleri:** Bağlantılar `text.body` `color.primary` ve altı çizili, dokunma alanı en az 48 dp; altlarındaki not `text.note` `color.text-secondary`. Hesap bilgileri `text.secondary` `color.text-secondary`, her biri ayrı satırda; üstlerinde 1 dp `color.divider` çizgi ve 12 dp boşluk.

- **Yerleşim:** Üst çubuk "Profili düzenle" · CMP-AVATAR (72 × 72), yanında kamera simgeli "Fotoğraf seç" bağlantısı, altında "JPG ya da PNG, en çok 2 MB" · Ad soyad · Bölüm (seçim) · Sınıf (seçim) · Hakkında, 0/300 · ikincil metinle e-posta, üniversite ve "E-posta ve üniversite değiştirilemez." · [Kaydet].
- **Davranış:** Fotoğraf varsa "Fotoğraf seç" bağlantısının altında "Fotoğrafı kaldır" bağlantısı da görünür. Bölümler SCR-002'deki gibi sıralanır.
- **Durumlar:** Bölümler okunurken form yerine yükleniyor görünümü, okunamazsa UX-001'deki hata ve "Tekrar dene" görünür.
- **Hatalar:** "Ad soyad 2–60 karakter olmalı." · "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli."
- **Mesaj:** "Profilin güncellendi."

### Kredi hareketleri (SCR-020)

- **Ölçü ve hizalama:** Bakiye satırı ve emanet açıklaması üstte. Defter satırında kenar notu solda, hareket ve açıklama içerik sütununda, imzalı tutar ve hareket sonrası bakiye sağda aynı sağ eksende. Açıklama 2 dp satır aralığıyla koyulur. Satırlar 1 dp ayırıcıyla ayrılır.

- **Yerleşim:** Üst çubuk "Kredi hareketleri" · bakiye (`text.display`) ve "kredi" · "45 kredi emanette bekliyor" (alıcı olduğu `held` emanetlerin toplamı; 0 ise görünmez) · hareketler, en yeni üstte, 20'şer. Kenar notu hareketin tarihidir.
- **Satır:** ad (`text.item`) ve altında ikincil satır; sağda tutar ("+2" `color.primary`, "−30" `color.text`) ve altında o hareketten sonraki bakiye (`balance_after`).
- **Davranış:** Rezervasyonla ilgili satır SCR-012'yi açar.

| Tür | Ad | İkincil satır |
|---|---|---|
| `signup_bonus` | Hoş geldin bonusu | yok |
| `game_reward` | Günün bulmacası | oyunun adı |
| `streak_bonus` | Seri bonusu | "7 günlük seri" |
| `escrow_hold` | Emanete alındı | ilanın başlığı |
| `escrow_release` | Yardım karşılığı | ilanın başlığı; altında "1 kredi kesinti" (kesinti 0 ise yok) |
| `escrow_refund` | İade | ilanın başlığı |
| `admin_adjust` | Yönetici düzeltmesi | adminin yazdığı gerekçe |

- **Boş:** "Henüz kredi hareketin yok."
- **Hata:** Bakiye hiç okunamadıysa ekranda yalnız UX-001'deki hata ve "Tekrar dene" görünür; düğme bakiyeyi de yeniden okur.

### Şikâyet penceresi (SCR-007, SCR-014 ve SCR-018)

- **Yerleşim:** "Şikâyet et" · CMP-OPTION-LIST, başlığı "Neden?", seçenekler FR-073'teki sırayla · "Ayrıntı (isteğe bağlı)", 0/500, örnek metin "Moderatöre yardımcı olacak bilgiyi yaz." · [Gönder]. "Diğer" seçiliyken alanın adı "Ayrıntı" olur. "Akademik dürüstlüğe aykırı" seçeneğinin altında "Ör. sınavda yardım istemek" yazar.
- **Davranış:** Kullanıcı, ilan, mesaj ve değerlendirme için aynıdır. Neden seçilmeden [Gönder] pasiftir. "Diğer" seçilince ayrıntı zorunlu olur; hata: "Ne olduğunu yaz."
- **Mesajlar:** "Şikâyetin alındı. Moderatör inceleyecek." · önceki şikâyeti açıksa "Bunu zaten şikâyet ettin."

### Engellenenler (SCR-021)

- **Ölçü ve hizalama:** Kenar notu solda, kişi ve bölüm içerik sütununda, Kaldır sağda. Uzun ad alt satıra geçebilir. Eylem ve kişi alanı arasında 8 dp bulunur.

- **Yerleşim:** Üst çubuk "Engellenenler" · satırlar: ad, altında bölüm, sağda ikincil [Kaldır]. Kenar notu engellediğin tarihtir; en son engellenen üstte, 20'şer.
- **Davranış:** Satır o kişinin profilini (SCR-018) açar. [Kaldır] onay sormaz. Mesaj: "Engel kaldırıldı."
- **Boş:** "Engellediğin kimse yok."

### Şikâyetler ve itirazlar (SCR-023)

- **Ölçü ve hizalama:** Üst çubuğun altında iki eşit sekme. Liste kenar notlu; başlık, neden ve varsa şikâyet sayısı solda. Şikâyette ok, itirazda kredi sağda ve dikey ortalanır.

- **Yerleşim:** Üst çubuk "Şikâyetler ve itirazlar" · CMP-SEGMENT: "Şikâyetler (3)" / "İtirazlar (1)" (parantezde satır sayısı; liste boşsa "Şikâyetler (0)", liste yüklenirken sayı yazmaz) · liste. Yalnız açık kayıtlar görünür, en eskisi üstte; liste sayfalara bölünmez, hepsi birden yüklenir.
- **Şikâyet satırı:** "İlan: {başlık}", "Mesaj: {yazanın adı}", "Değerlendirme: {yazanın adı}" ya da "Kullanıcı: {ad}"; ikincil satırda neden; birden çok şikâyet varsa altında "2 şikâyet"; sağda sağ ok. Kenar notu ilk şikâyetin tarihidir. Satır SCR-024'ü açar.
- **İtiraz satırı:** ilanın başlığı; ikincil satırlarda "Yardım alan: Elif Aydın" ve altında "Yardım eden: Selin Koç"; sağda emanetteki kredi (CMP-CREDIT). Kenar notu itirazın açıldığı tarihtir (`status_changed_at`). Satır SCR-024'ü açar.
- **Davranış:** Aynı içerik hakkındaki açık şikâyetler tek satırdır. Kullanıcı, kendisiyle ilgili şikâyeti ve taraf olduğu itirazı bu listede görmez.
- **Boş:** "Bekleyen şikâyet yok." · "Bekleyen itiraz yok."

### İnceleme: şikâyet (SCR-024)

- **Ölçü ve hizalama:** Üst çubuk altında başlık, içerik kartı veya olay bilgileri, karar ve gerekçe tek sütunda 16 dp aralıklı. İçerik kartı yatay 12 ve dikey 10 dp iç boşluklu. Bilgi satırında etiket solda, sağdaki değer satıra bölünebilir. Kaydet tam içerik genişliğinde sabit alt alandadır. Askı ve karar onayları CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "İnceleme" · "İlan şikâyeti" (`text.title`; diğerleri "Mesaj şikâyeti", "Değerlendirme şikâyeti", "Kullanıcı şikâyeti") · içerik kartı · Neden, Şikâyet eden ("Can Demir · Bugün 12.10", her biri ayrı satırda), Ayrıntı ("Can Demir: Sınav sorusu satıyor.") satırları · CMP-OPTION-LIST, başlığı "Karar" · altta sabit [Kararı kaydet].
- **İçerik kartı:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`. İlanda başlık, CMP-CREDIT, açıklama ve "Teklif · Onur Tekin" (SCR-007'yi açar); mesajda yalnız o metin ve yazanın adı; değerlendirmede beş yıldızlık puan, yorum (varsa) ve yazanın adı. Silinmiş mesajın metni de görünür. Kullanıcıda CMP-AVATAR, ad, "Fizik, 2. sınıf", üniversite, "★ 4,7 (9)" ve hakkında yazısı (varsa); SCR-018'i açar.

| Şikâyet edilen | Kararlar |
|---|---|
| ilan | İlanı kaldır · İlanı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| mesaj | Mesajı kaldır · Mesajı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| değerlendirme | Değerlendirmeyi kaldır · Değerlendirmeyi kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| kullanıcı | Kullanıcıyı askıya al · Şikâyeti reddet |

- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Moderatör, başka bir moderatör hakkındaki askı seçeneğini pasif görür: "Bu hesabı yalnız admin askıya alabilir." Admin hesabında bu seçenek iki rolde de pasiftir: "Admin hesabı askıya alınamaz."
- **Kaldırma onayları (UX-006):** "İlan kaldırılsın mı? Bekleyen başvurular reddedilir ve ilan yeniden açılamaz." · [İlanı kaldır]. "Mesaj kaldırılsın mı? Yerinde 'Bu mesaj kaldırıldı' yazar." · [Mesajı kaldır]. "Değerlendirme kaldırılsın mı? Puan ortalamasından da çıkar." · [Değerlendirmeyi kaldır]. Şikâyeti reddetmek onay sormaz; aynı içerik yeniden şikâyet edilebilir.
- **Askı onayı (UX-006):** "Kullanıcı askıya alınsın mı?" · "İlan kaldırılır, Onur Tekin'in erişimi kesilir. Bekleyen ve süren işleri iptal edilir, emanetteki krediler alıcılara döner." · [Askıya al]. İlk cümlecik yalnız içerik de kaldırılıyorsa, o içeriğin adıyla yazılır; bu durumda yalnız askı onayı sorulur, kaldırma onayı ayrıca sorulmaz.
- **İçerik bu arada kalktıysa:** içerik kartının yerinde "Bu içerik artık yok." yazar. Kullanıcı şikâyetinde, kullanıcı zaten askıdaysa kart kalır ve altında "Bu hesap zaten askıda." yazar. İki durumda da Neden, Şikâyet eden ve Ayrıntı satırları kalır, karar listesi çizilmez, altta yalnız [Şikâyeti kapat] bulunur. Sahibinin duraklattığı ya da kapattığı ilan kalkmış sayılmaz; kararlar değişmez.
- **Neden satırı:** birden çok şikâyet varsa her nedenin önünde şikâyet edenin adı yazar ("Can Demir: Spam ya da reklam"); tek şikâyette yalnız neden yazar.
- **Şikâyet bu arada kapandıysa** SCR-023'e dönülür ve "Bu arada durum değişti. Ekran yenilendi." gösterilir.
- **Mesaj:** "Karar kaydedildi."

### İnceleme: itiraz (SCR-024)

- **Yerleşim:** Üst çubuk "İnceleme" · "İtiraz" (`text.title`) · ilanın başlığı ve CMP-CREDIT · Yardım alan, Yardım eden, Kabul, Tamamlandı (teslim edildiyse), İtiraz nedeni satırları · ikincil [Sohbetin tamamını oku] (SCR-014, salt okunur) · CMP-OPTION-LIST, başlığı "Karar" · Gerekçe, 0/500, altında "İki taraf da görür." · altta sabit [Kararı kaydet].
- **Kararlar:** "Krediyi yardım alana iade et", altında "30 kredi" (`refunded`) · "Krediyi yardım edene aktar", altında "27 kredi, %10 kesinti" (`completed`).
- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Hata: "Gerekçe yaz."
- **Onay (UX-006):** aktarmada "Karar kaydedilsin mi? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. Karar geri alınamaz.", iadede "Karar kaydedilsin mi? {tutar} kredi yardım alana hemen iade edilir. Karar geri alınamaz." · [Kararı kaydet]. `{net}` ve `{kesinti}` rezervasyonun sabit fiyat ve oranından hesaplanır. `{tutar}` emanetin tamamıdır.
- **İtiraz bu arada çözüldüyse** SCR-023'e dönülür ve "Bu arada durum değişti. Ekran yenilendi." gösterilir.
- **Mesaj:** "Karar kaydedildi."

### Ekonomi ayarları (SCR-025)

- **Ölçü ve hizalama:** Açıklama ile ilk satır arasında 12 dp. Satır iki sütundadır; sol tarafta başlık, 2 dp altında açıklama, sağda değer. Arada 12 dp, üst ayırıcı 1 dp, dikey satır iç boşluğu 11 dp. Ayarı düzenleme CMP-SHEET kullanır.

- **Yerleşim:** Üst çubuk "Ekonomi ayarları" · "Değişiklik sonraki işlemlerde geçerli olur. Geçmiş işlemler değişmez." · yedi ayar satırı: ad (`text.item`), altında açıklama, sağda değer (700). Satır, ayar penceresini açar.

| Anahtar | Ad | Açıklama (`description`) | Değerin yazılışı | Alanın adı |
|---|---|---|---|---|
| `signup_bonus` | Hoş geldin bonusu | İlk girişte, bir kez | "50 kredi" | Kredi |
| `game_reward` | Bulmaca ödülü | Kazanılan her bulmaca | "2 kredi" | Kredi |
| `daily_game_reward_limit` | Günlük ödül sınırı | Günde ödül alınan en çok bulmaca | "3" | Bulmaca |
| `streak_days` | Seri uzunluğu | Bonus için gereken ardışık gün | "7 gün" | Gün |
| `streak_bonus` | Seri bonusu | Seri tamamlanınca | "50 kredi" | Kredi |
| `platform_fee_percent` | Kesinti oranı | Tamamlanan işten yakılan | "%10" | Yüzde |
| `auto_complete_hours` | Otomatik tamamlanma | Teslimden sonra yanıt gelmezse | "48 saat" | Saat |

- **Ayar penceresi:** ayarın adı · sayı alanı, altında "0–20 arasında bir tam sayı. Şu an 2." (sınırlar FR-023) · ikincil [Geri dön], [Kaydet]. Hata: "0–20 arasında bir tam sayı yaz." Mesaj: "Ayar güncellendi."

### İstatistikler (SCR-026)

- **Ölçü ve hizalama:** Dört kutu iki eşit sütun, araları yatay ve dikey 10 dp. Kutu iç boşluğu yatay 12, dikey 10 dp. Bölüm satırları tam genişlik, etiket solda ve değer sağda, iç boşluk üst ve altta 9 dp. Denetim sonucu son satırın 12 dp altında simge ve metin olarak görünür.

- **Yerleşim:** Üst çubuk "İstatistikler", sağda yenile simgesi · iki sütunda dört sayı kutusu: "kullanıcı", "yayındaki ilan", "tamamlanan iş", "açık şikâyet" · "Krediler": Dolaşan, Emanette, Yakılan · "Denetim": Üretilen − yakılan, Dolaşan + emanette · onay simgesiyle "Krediler eşit".
- **Sayı kutusu:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`; sayı `text.title` `color.primary`, altında ad `text.secondary`.
- **Bölüm satırı:** ad `text.body` `color.text-secondary`, tutar "240 kredi" biçiminde `text.section` `color.primary`. Her satırın üstünde ve bölümün sonunda `color.divider` çizgi vardır.
- **Denetim sonucu:** 24 birimlik daireli onay simgesi (`check_circle_outline`) ve `space.sm` sağında "Krediler eşit"; `text.section` `color.primary`.
- **Eşitlik bozuksa:** hata simgesi ve `color.error` ile "Krediler eşit değil. Fark: 12 kredi".
- **Davranış:** Sayılar ekran açılınca, yenile simgesine basınca ve içerik aşağı çekilince hesaplanır.

### Kullanıcılar (SCR-027)

- **Ölçü ve hizalama:** Arama tam içerik genişliğinde 48 dp; seçim sırası 10 dp aşağıda. Kullanıcı satırı solda 44 dp avatar, metin 12 dp sağında, durum sağ kenarda. Dikey satır iç boşluğu 11 dp. Kullanıcı ayrıntısı ve kredi düzeltme CMP-SHEET kullanır. Düzeltmede tür düğmeleri eşit genişlikte, alt onay düğmeleri eşit genişlikte ve 12 dp aralıklıdır.

- **Yerleşim:** Üst çubuk "Kullanıcılar" · arama alanı "Ad soyad ya da e-posta" · CMP-SEGMENT: Hepsi / Moderatörler / Askıdakiler · liste, ada göre sıralı, 20'şer.
- **Satır:** CMP-AVATAR, ad, "Fizik, 2. sınıf"; sağda hesap askıdaysa "Askıda", değilse ve kullanıcı moderatör ya da adminse rolünün adı.
- **Davranış:** Arama, klavyedeki ara tuşuna basınca ve en az 2 harfle çalışır; alan boşken basılırsa bütün liste gelir. Tek harfle basılırsa alanın altında "En az 2 harf yaz." çıkar ve liste değişmez. Moderatörde arama alanı "Ad soyad" yazar ve Moderatörler seçeneği yoktur; yalnız öğrenciler listelenir.
- **Boş:** "Bu aramaya uyan kullanıcı yok." Arama yapılmamışken Moderatörler'de "Henüz moderatör yok.", Askıdakiler'de "Askıda kullanıcı yok."
- **Kullanıcı penceresi (admin):** ad · e-posta, bölüm, sınıf, üniversite · Bakiye, Rol, Hesap ("Açık" ya da "Askıda") satırları · ikincil [Kredi düzelt] · ikincil [Moderatör yap] ya da [Moderatörlüğü geri al] · ikincil [Askıya al] ya da [Askıyı kaldır].
- **Kullanıcı penceresi (moderatör):** ad, bölüm, sınıf, Hesap satırı ve askı düğmesi.
- **Görünmeyen düğmeler:** kendi hesabında ve admin hesaplarında rol ve askı düğmeleri.
- **Onaylar (UX-006):** "Can Demir moderatör yapılsın mı?" · "Moderatörlük geri alınsın mı?" (düğmesi [Geri al]) · "Askı kaldırılsın mı?" · askıya almada SCR-024'teki askı onayı.
- **Mesajlar:** "Moderatör yapıldı." · "Moderatörlük geri alındı." · "Hesap askıya alındı." · "Askı kaldırıldı." · "Kredi düzeltildi." Kullanıcı penceresi açık kaldığı için mesaj pencerenin içinde, düğmelerin hemen üstünde yazar: solda 18 birimlik `color.primary` `check` simgesi, `space.xs` boşlukla sağında `text.note` `color.text` metin. Yeni işlem başlayınca kalkar.
- **Kredi düzeltme penceresi (admin):** "Kredi düzelt: Can Demir" · CMP-SEGMENT: Ekle / Çıkar · Kredi, altında "Bakiyesi 85 krediden 110 krediye çıkar." (çıkarmada "Bakiyesi 85 krediden 60 krediye iner.") · Gerekçe, 0/200, altında "Kullanıcı kredi hareketlerinde görür." · ikincil [Geri dön], [Kaydet]. Hatalar: "Gerekçe yaz." · "1 ya da daha büyük bir tam sayı yaz." · "Bakiyesi 85 kredi; daha fazlası çıkarılamaz." Mesaj: "Kredi düzeltildi."
- **Kesin ret:** `state_changed` kesin ret olarak gelirse UX-007'deki değişen kayıt mesajı çıkar ve bakiye yenilenir. Sonraki [Kaydet] yeni bir düzeltme sayılır.
- **Sonucu belirsiz düzeltme:** Gönderirken bağlantı koparsa ya da beklenmeyen sunucu hatası gelirse pencere kapanmaz; alanlar kilitlenir, "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] gösterilir. Pencere yeniden açılınca sonuç sorgulanır. Sonuç sorgulanırken "Düzeltme denetleniyor." gösterilir. İşlem defterde bulunursa güncel bakiye yüklenir, düzeltme penceresi kapanır ve "Kredi düzeltildi." gösterilir. Bulunmazsa veya bağlantı kurulamazsa "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] gösterilir. [Tekrar dene] ilk hedef, tutar, gerekçe ve işlem anahtarını gönderir. [Geri dön] pencereyi kapatır, bekleyen işlemi korur. Sunucudan kesin ret alındığında ilgili hata gösterilir ve yeni düzeltmeye izin verilir.

## 7. Sabit görsel kabul verisi

Her ekran 360 × 800 dp ve 14.30 kabul saatiyle aşağıdaki örnek veriyi kullanır. Sayfalarda gerçek kullanıcı verisi ve resim yoktur; avatar baş harflerle gösterilir. Adı verilmemiş alanlar, ilgili ekranın belgesindeki örnek ve varsayılan değeri alır. A = “Calculus 1-2 eğitimi veriyorum”, satıcı Selin Koç, Matematik 4. sınıf, 30 kredi, Yüz yüze, konum “Merkez kütüphane, 2. kat”, kategori Dersler › Matematik, 20 Aralık 12.10. B = “Java ödevinde hata ayıklama”, sahibi Elif Aydın, Bilgisayar Mühendisliği 3. sınıf, 20 kredi, Uzaktan, Dersler › Programlama, 20 Aralık 13.05. Süreç testleri için her rol ve durum kendi kopyasında açılır. Ekrana uygulanabilir ilk yükleme, bağlantı hatası, boş, başarı ve yenileme durumları kendi tanımıyla sınanır. Ortak hata senaryosunda çağrı `network` sonucuyla biter, [Tekrar dene] aynı çağrıyı başlatır. Ekranın belirttiği yerel durum ve metinler ortak bileşenin üstünde önceliklidir.

| Ekran | Ortak örnek veri ve görünümler |
|---|---|
| SCR-001 | alanlar boş; ikinci görüntü geçersiz giriş, üçüncü görüntü bekleyen çağrı |
| SCR-002 | Elif Aydın, Örnek Üniversitesi, Bilgisayar Mühendisliği, 3. sınıf; okul e-postası elif.aydin@ogr.ornekuni.edu.tr; gönderme öncesi |
| SCR-003 | Elif’in aynı adresi; kod boş, yeniden gönderim sayacı 45 sn; ikinci görüntü 123456 ile sahte geçersiz kod |
| SCR-004 | Elif’in aynı adresi; Kod gönder hazır, sonra aynı değerle bekleyen çağrı |
| SCR-005 | Elif’in aynı adresi; boş kod ve şifre; ikinci görüntü geçersiz kod, üçüncü görüntü bekleyen çağrı |
| SCR-006 | A ve B ilanları; filtrede Dersler, Yüz yüze, alt sınır 10 ve üst 40; ayrı boş sonuç ve ilk hata |
| SCR-007 | A ilanı, Selin sahibi; Elif başvuran görünümü. Başvuru penceresinde not “İntegral çalışmak istiyorum.”; ayrı ilan sahibi ve bulunamadı |
| SCR-008 | İstek formu “Java ödevinde hata ayıklama”, açıklama “Döngüyü birlikte inceleyelim.”, fiyat 20, Uzaktan; teklif ve düzenleme varyantı |
| SCR-009 | Elif’in B ilanı ve bir bekleyen başvuru; ayrı boş liste |
| SCR-010 | Elif için önce boş favori listesi; ayrı A ilanını içeren dolu liste |
| SCR-011 | A rezervasyonu delivered ve B rezervasyonu requested; geçmiş görüntüde A completed. Her rol için kendi satırındaki Başvuru/Durum metni |
| SCR-012 | A delivered Elif, B requested Elif; A için değerlendirme ve itiraz pencereleri. Gerekçe “Eksik teslim”, puan 5. Durum ve rol tablosundaki her eylem ayrı görüntü |
| SCR-013 | Selin sohbeti, son mesaj “Birlikte bakalım.”, okunmamış 1; Kerem sohbeti, son mesaj “Kerem Tunç başvurdu.”, okunmamış 0 |
| SCR-014 | Selin ve Elif; sistem mesajı A başlığı, ardından Selin “Birlikte bakalım.”, Elif “Olur.”, bir silinmiş ve bir moderasyonla kaldırılmış mesaj; ayrı salt okunur görünüm |
| SCR-015 | Seri 5 gün ve üç etkin oyun; Sudoku yarım, Mini Sudoku tamam, Queensguard açık; ayrı eksik dosya ve boş etkin oyun kümesi |
| SCR-016 | Sabit 9 × 9 ve 6 × 6 tahta, sol üst ilk boş hücre seçili; not, doğrulama hatası ve kazanma penceresi |
| SCR-017 | 8 × 8 tahta, (0,0) çarpı, (1,2) taç; 10 × 10 doğrulama örneği; ayrı temizleme ve kazanma pencereleri |
| SCR-018 | Elif 240 kredi, öğrenci görünümü; ayrı aynı profil moderatör ve admin. Selin profili 4,8 ve 12 değerlendirme; ilk yorum “İntegrali açık anlattı.” |
| SCR-019 | Elif, avatar baş harfleri, “Java ve veri yapılarında yardımcı olabilirim.”; ayrı yanlış fotoğraf türü hatası |
| SCR-020 | Elif 240 kredi, emanette 30; hareketler 14.30 +2 oyun, 12.10 −30 emanet; ayrı boş defter |
| SCR-021 | Onur Tekin ve Derya Uçar; en yeni engel Onur, ayrı boş liste ve tek satır kaldırma beklerken |
| SCR-022 | Selin yeni mesajı 14.30 okunmamış; A başvuru kabulü 12.10 okunmuş, ayrı boş liste |
| SCR-023 | Bir açık ilan şikâyeti ve bir itiraz; iki sekme ve ayrı boş liste |
| SCR-024 | İlan şikâyeti, neden Akademik dürüstlüğe aykırı; A itirazı, emanet 30, yardım alan Elif ve eden Selin. Onay, içerik yok ve askı durumları ayrı |
| SCR-025 | Doğrulanmış varsayılan yedi ekonomi ayarı; Bulmaca ödülü düzenleme penceresi, değer 2; hata ve kayıt görünümü ayrı |
| SCR-026 | 128 kullanıcı, 46 yayındaki ilan, 73 tamamlanan iş, 3 açık şikâyet; dolaşan 9412, emanette 615, üretilen 10258 ve yakılan 231; ikinci görüntüde dolaşan 9424, fark 12 |
| SCR-027 | Elif, Selin, Can, Onur; Can öğrenci ve 85 kredi, Onur askıda. Admin ve moderatör görünümü; Can’a +20 ve “Test düzeltmesi” önizlemesi; ayrı belirsiz sonuç |
| SCR-028 | Elif, 240 kredi, 2 okunmamış bildirim, 2 tamamlanan iş. Bölüm isteği B ve oyun bonusu 2, seri 4. Ayrı boş bölüm, bütün bulmacalar çözülmüş ve bağlantı hatası |

## Açık sorular

Açık soru kalmadı.
