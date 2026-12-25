---
tur: dokuman
durum: onayli
rev: 23
son_karar: D-031
guncelleme: 2026-12-25
---

# Arayüz ve Kullanıcı Deneyimi

> Görsel dil, ekran listesi, navigasyon ve her ekranın davranışı.

**Görsel kaynak:** `design/kampuspazar_kareli_defter_v3.html` ("kareli defter" tasarımı). Uygulama bir okul defteri sayfası gibi görünür: beyaz kareli kâğıt, mavi mürekkeple yazılmış başlıklar ve solda kırmızı kenar çizgisi. Renk, yazı tipi, çizgi ve bileşen biçimleri bu dosyadan alınmıştır. Dosyadaki örnek içerik (kredi tutarları, kişi adları, dört sekmeli menü) bağlayıcı değildir. Dosyadaki `#888888` ve `#7A7A7A` grileri beyaz üstünde zor okunduğu için uygulamada `#666666` kullanılır.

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

## 2. Ortak bileşenler

Flutter'ın hazır Material 3 bileşenleri kullanılır ve yukarıdaki tokenlarla temalanır. Simgeler Flutter'ın hazır Material simgeleridir; simge için paket eklenmez.

### CMP-PAGE-SCAFFOLD — Ortak sayfa iskeleti

Standart sayfa iskeletinin içerik başlangıcında ve sonunda `space.lg`, iki yatay kenarında `space.lg` boşluk vardır. Kenar notlu listeler yatay yerleşimde CMP-MARGIN-ROW ölçülerini kullanır. Sabit düğme alanı güvenli alanın üstünde başlar, dört kenardan `space.lg` iç boşluk alır. Birden çok düğme arasında `space.sm` bırakılır. İçerik kaydırılabilir, sabit düğme alanı yerinde kalır.

### CMP-PAPER — Kareli zemin

- **Görünüm:** `color.surface` üzerine yatay ve dikey `color.grid` çizgileri, aralık `size.grid`.
- **Kullanım:** Bütün ekranların zemini. Kaydırınca zemin sabit kalır.

### CMP-MARGIN-ROW — Kenar notlu satır

- **Görünüm:** Solda `size.margin-column` genişliğinde not sütunu (`text.note`), kenar çizgisi (`color.margin`), sağda içerik. İçerik solundan `space.lg`, sağından `space.xl` boşluk bırakır.
- **Not:** satırın tarihi. İlan satırında ilanın yayın tarihidir (`created_at`). Bugünse "Bugün" ve altında saat ("14.30"), dünse "Dün", daha eskiyse gün ve ay ("18 Ara"), önceki yıllardaysa yıl da ("18 Ara 2025") yazar. Bütün ekranlarda tarihler böyle yazılır; değerlendirmenin tarihinde saat yazmaz (SCR-018).
- **Not rengi:** tarih bugünse `color.note`, değilse `color.text-secondary`.
- **Kullanım:** yalnız UX-005'teki ekranlar.

### CMP-LIST-ITEM — Liste öğesi

- **Görünüm:** Başlık `text.item` `color.primary`; altında 2 birim boşlukla ikincil satır `text.secondary` `color.text-secondary`; sağda CMP-CREDIT. Üstten ve alttan `space.md` boşluk. Öğeler arasında 1 birimlik `color.divider` çizgisi.
- **Davranış:** Bütün satıra dokunulabilir. Uzun başlık alt satıra geçer.

### CMP-CREDIT — Kredi dairesi

- **Görünüm:** Çapı `size.credit`; çizgisi `color.primary`, zemini `color.surface`, sayı `text.credit` `color.primary`.
- **Uzun sayı:** Fiyatın üst sınırı olmadığı için dört ve daha çok haneli sayıda daire yana doğru uzar; yüksekliği değişmez.

### CMP-BUTTON-PRIMARY — Birincil düğme

- **Görünüm:** Zemin `color.primary`, metin `text.button` 700 `color.on-primary`, köşe `radius.sm`, iç boşluk 14 × 9. Dokunma alanı en az 48 birim yüksekliğindedir.
- **Durumlar:** normal · basılı · pasif · yükleniyor (metin yerine dönen gösterge).
- **Davranış:** Yükleniyorken ikinci dokunma yok sayılır.

### CMP-BUTTON-SECONDARY — İkincil düğme

- **Görünüm:** Zemin `color.surface`, 1 birimlik `color.primary` çizgi, metin `text.button` 400 `color.primary`. Diğer özellikleri CMP-BUTTON-PRIMARY ile aynıdır.

### CMP-BOTTOM-NAV — Alt menü

- **Görünüm:** Zemin `color.surface`, üstte 1 birimlik `color.nav-border` çizgi. Her sekmede simge ve altında `text.nav` ad. Seçili sekme `color.primary`, diğerleri `color.text-secondary`. Sohbet sekmesinin simgesinde okunmamış mesajların toplamı CMP-BADGE ile görünür.

### CMP-BADGE — Sayı rozeti

- **Görünüm:** En az 18 × 18 birim, uçları yuvarlak; zemin `color.primary`, sayı `text.nav` 700 `color.on-primary`. Simgenin sağ üst köşesine biner; sohbet satırında sağda tek başına durur.
- **Davranış:** Sayı 0 ise görünmez, 99'dan büyükse "99+" yazar.
- **Kullanım:** bildirim zili, Sohbet sekmesi, filtre düğmesi, sohbet satırı.

### CMP-TOP-BAR — Üst çubuk

- **Görünüm:** Zemin `color.surface`, başlık `text.item` `color.primary`, altta 1 birimlik `color.nav-border` çizgi.

### CMP-INPUT — Giriş alanı

- **Görünüm:** Alanın adı üstte, `text.secondary` `color.text`; altında `space.xs` boşlukla alan. Zemin `color.surface`, 1 birimlik `color.divider` çerçeve, köşe `radius.sm`, metin `text.body`, en az 48 birim yükseklik. Örnek metin ve sayaç ("0/80") `color.text-secondary`; sayaç alanın altında, sağdadır. Arama alanlarında ad yerine örnek metin bulunur.
- **Durumlar:** normal · seçili (çerçeve `color.primary`) · hatalı (çerçeve `color.error`; hata metni alanın altında, UX-002).

### CMP-SELECT — Seçim alanı

- **Görünüm:** CMP-INPUT ile aynı; sağda aşağı ok simgesi. Seçim yapılmadıysa "Seç" (`color.text-secondary`).
- **Durumlar:** normal · pasif (metin ve ok `color.text-secondary`, dokunulmaz) · hatalı (CMP-INPUT'taki gibi).
- **Davranış:** Dokununca CMP-SHEET açılır: üstte alanın adı (`text.section`), altında en az 48 birim yüksekliğinde satırlar; seçili satırın sağında onay simgesi. Satıra dokununca seçilir ve pencere kapanır. 10'dan çok seçenek varsa listenin üstünde "Ara" alanı bulunur ve yazdıkça liste süzülür; uyan yoksa "Sonuç yok." yazar.

### CMP-SEGMENT — Yan yana seçim düğmeleri

- **Görünüm:** Bitişik 2–3 seçenek, 1 birimlik `color.primary` çerçeve, köşe `radius.sm`, yükseklik en az 48. Seçili olan `color.primary` zemin ve `color.on-primary` 700 metin, diğerleri `color.surface` zemin ve `color.primary` metin.
- **Davranış:** Her zaman tam bir seçenek seçilidir.

### CMP-OPTION-LIST — Seçenek listesi

- **Görünüm:** Üstte `text.section` başlık; altında her biri en az 48 birim yüksekliğinde, 1 birimlik `color.divider` çizgiyle ayrılan satırlar. Solda 20 birimlik yuvarlak seçim simgesi, yanında `text.body` metin, gerekiyorsa altında `text.note` `color.text-secondary` açıklama.
- **Davranış:** En çok bir seçenek seçilir; seçili simge `color.primary`. Başlangıçta seçili seçenek yoktur.
- **Kullanım:** Şikâyet nedeni ve moderatör kararı.

### CMP-AVATAR — Profil görseli

- **Görünüm:** 44 × 44 kare, profil ekranlarında 72 × 72; köşe `radius.sm`. Fotoğraf yoksa `color.nav-border` zemin üzerinde `color.primary` 700 baş harfler.

### CMP-SHEET — Alttan açılan pencere

- **Görünüm:** Zemin `color.surface`, üst kenarında `color.primary` çizgi.

### CMP-MESSAGE — Kısa mesaj

- **Görünüm:** Ekranın altında 4 saniye görünen şerit; zemin `color.primary`, metin `color.on-primary`. Hata bildiriyorsa metnin başında `color.on-primary` hata simgesi bulunur.

## 3. Arayüz kuralları

### UX-001 — Yükleniyor, boş ve hata durumları

- **Yükleniyor:** Ekranın ortasında dönen gösterge.
- **Boş:** Simge (UX-009), kısa açıklama ve varsa ilgili eylem düğmesi.
- **Hata:** Hata mesajı ve "Tekrar dene" düğmesi.

### UX-002 — Form hataları

Form hatası, gönderme düğmesine basılınca ilgili alanın altında gösterilir. Girilen bilgiler silinmez.

### UX-003 — Yalnız tasarımın renkleri

Yukarıdaki renk tokenları dışında renk kullanılmaz. Hata rengi kenar notlarıyla aynı kırmızı olduğu için hata her zaman bir simgeyle birlikte gösterilir. Bulmaca tahtalarında simgeye yer olmadığından hatalı rakam ya da taç kırmızı ve altı çizili gösterilir.

### UX-004 — Platform

Hedef yalnız Android telefondur. Düzen 360 birim ve üzeri genişlik için yapılır. Uygulama adı, logo yerine "KampüsMentör" yazısıyla gösterilir (`color.primary`, 700).

### UX-005 — Kenar çizgisinin kullanıldığı ekranlar

Kenar çizgisi ve not sütunu yalnız Defter ekranında (SCR-028) ve liste ekranlarında bulunur: SCR-006, SCR-009, SCR-010, SCR-011, SCR-013, SCR-020, SCR-021, SCR-022, SCR-023. Form, detay, sohbet ve oyun ekranlarında yalnız kareli zemin vardır; içerik ekranın bütün genişliğini kullanır.

### UX-006 — Geri alınamayan işlemler

Geri alınamayan işlemden önce CMP-SHEET içinde onay sorulur: soru, ikincil [Geri dön] ve işlemin adını taşıyan ana düğme.

### UX-007 — Her ekranda geçerli hatalar

Hata ekran yüklenirken olursa UX-001'deki gibi ekranın ortasında, düğmeyle başlatılan bir işlemde olursa CMP-MESSAGE ile gösterilir.

| Durum | Metin | Sonuç |
|---|---|---|
| Bağlantı yok | "İnternet bağlantını kontrol edip tekrar dene." | işlem yapılmaz |
| Beklenmeyen sunucu hatası | "Bir şeyler ters gitti. Tekrar dene." | işlem yapılmaz |
| Kayıt işlem sırasında değişmiş (ör. ilan sahibi kabul ederken başvuran vazgeçmiş) | "Bu arada durum değişti. Ekran yenilendi." | işlem yapılmaz; ekran güncel hâliyle yeniden yüklenir |

### UX-008 — Yenileme ve sayfalama

- Ekranın verisi ekran açılınca, başka bir ekrandan geri dönülünce ve içerik aşağı çekilince yeniden yüklenir. Yenileme sürerken eski içerik ekranda kalır. Formlar ve bulmaca tahtaları geri dönünce yeniden yüklenmez.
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

- **Yerleşim:** "KampüsMentör" yazısı (`text.display`) · "Yardım et, kredi kazan. Kredinle yardım al." · Okul e-postası · Şifre (göz simgesiyle gösterilir) · sağda "Şifremi unuttum" bağlantısı · [Giriş yap] · "Hesabın yok mu? Kayıt ol". Üst çubuk yoktur.
- **Hatalar:** "E-posta ya da şifre yanlış." · "Hesabın askıya alındı. Giriş yapamazsın."
- **Davranış:** Doğrulanmamış hesapla girişte SCR-003 açılır. Hesap ilk kez oturum açınca Defter ekranında mesaj: "Hoş geldin! 50 kredi hesabına yüklendi." Tutar `signup_bonus` ayarından gelir; 0 ise mesaj gösterilmez.

### Kayıt (SCR-002)

- **Yerleşim:** Üst çubuk "Kayıt ol" · Ad soyad · Üniversite (seçim) · Okul e-postası · Bölüm (seçim) · Sınıf (seçim) · Şifre (göz simgesi; altında "En az 8 karakter; en az bir harf ve bir rakam.") · [Kayıt ol] · "Zaten hesabın var mı? Giriş yap".
- **Davranış:** Üniversite seçilmeden Bölüm pasiftir. Bölümler ada göre sıralanır, "Diğer" en sondadır. Sınıf seçenekleri: "1. sınıf", "2. sınıf", "3. sınıf", "4. sınıf", "5. sınıf", "Yüksek lisans / diğer". Şifre bir kez yazılır.
- **Hatalar:** "Bu alanı doldur." · "Ad soyad 2–60 karakter olmalı." · "E-postan @ogr.ornekuni.edu.tr ile bitmeli." (seçilen üniversitenin alan adıyla) · "Bu e-postayla bir hesap var. Giriş yap." ("Giriş yap" SCR-001'i açar) · "Şifren en az 8 karakter olmalı; en az bir harf ve bir rakam içermeli."

### E-postanı doğrula (SCR-003)

- **Yerleşim:** Üst çubuk "KampüsMentör" · ortada zarf simgesi · "E-postanı doğrula" (`text.title`) · "**{e-posta}** adresine 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · [Doğrula] · ikincil [Tekrar gönder] · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Doğru kodla oturum açılır ve Defter (SCR-028) gelir.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş."
- **Yeniden gönderme:** [Tekrar gönder] sonrası mesaj: "Yeni kod gönderildi." Düğme 60 saniye pasif kalır ve geri sayar: "Tekrar gönder (45)". Kayıttan gelindiyse geri sayım ekran açılınca başlar; girişten gelindiyse düğme hemen kullanılabilir.

### Şifremi unuttum (SCR-004)

- **Yerleşim:** Üst çubuk "Şifremi unuttum" · "Okul e-postanı yaz. Yeni şifre belirlemen için sana 6 haneli bir kod gönderelim." · Okul e-postası · [Kod gönder].
- **Davranış:** Gönderince SCR-005 açılır. Hesabın var olup olmadığı söylenmez.

### Yeni şifre (SCR-005)

- **Yerleşim:** Üst çubuk "Yeni şifre" · "**{e-posta}** adresiyle bir hesap varsa 6 haneli bir kod gönderdik. Kod 1 saat geçerlidir." · Kod (sayı klavyesi) · Yeni şifren (göz simgesi; altında şifre kuralı) · [Kaydet] · ikincil [Tekrar gönder] (SCR-003'teki gibi) · "Gelmediyse istenmeyen klasörüne bak."
- **Davranış:** Kaydedince SCR-001 açılır, mesaj: "Şifren değişti." Kod kabul edilip şifre kaydedilemezse kod yeniden istenmez.
- **Hatalar:** "6 haneli kodu yaz." · "Kod yanlış ya da süresi dolmuş." · SCR-002'deki şifre hatası · "Yeni şifren eskisinden farklı olmalı."

### Defter (SCR-028)

- **Yerleşim:** Üst çubuk yoktur. Kenar notunda bugünün tarihi · bakiye (`text.display`) ve "kredi", sağda bildirim zili · "Bu hafta 2 kişiye yardım ettin" · [Yardım iste], ikincil [İstekleri gör] · "Bölümünden istekler" başlığı ve en çok 5 CMP-LIST-ITEM (ikincil satır: ilan sahibinin adı) · kırmızı bulmaca satırı, kenar notunda bulmaca simgesi.
- **Bulmaca satırı:** "Günün bulmacası, 2 kredi" (tutar `game_reward`). Altında seri varsa "Serin 4 gün. 3 gün daha oyna, 50 kredi kazan.", yoksa "7 gün üst üste oyna, 50 kredi kazan." Günün bütün bulmacaları (bugün dosyası olan etkin oyunlar) çözüldüyse "Bugünkü bulmacaları bitirdin." `game_reward` 0 ise satır yalnız "Günün bulmacası" olur. Bugün hiç bulmaca dosyası yoksa satır olağan metniyle kalır.
- **Boş:** "Bölümünde henüz istek yok." ve [Bütün istekleri gör].
- **Davranış:** Bu hafta yardım edilen kişi sayısı 0 ise satır görünmez.
- **İstekleri açma:** [İstekleri gör] ve [Bütün istekleri gör], İlanlar'ı "İstekler" seçili açar; oradaki arama ve filtreler temizlenir.

### İlanlar (SCR-006)

- **Yerleşim:** Üst çubuk "İlanlar" ve zil · arama alanı "İlanlarda ara", yanında filtre düğmesi (seçili filtre sayısı rozetle) · CMP-SEGMENT: Hepsi / İstekler / Teklifler · CMP-LIST-ITEM listesi · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Uzaktan", altında "Selin Koç · ★ 4,8". Puanı olmayan kullanıcıda yalnız ad.
- **Filtre penceresi:** "Filtrele" · Kategori (seçim; SCR-008'deki liste; başlangıçta "Bütün kategoriler") · Yapılış şekli (Hepsi / Uzaktan / Yüz yüze) · Üniversite (seçim; başlangıçta "Bütün üniversiteler") · En az kredi, En çok kredi · ikincil [Temizle], [Uygula]. Hata: "En az kredi, en çok krediden büyük olamaz."
- **Arama:** klavyedeki ara tuşuna basınca çalışır; alan boşken basılırsa arama kalkar. Seçili filtrelerle birlikte uygulanır.
- **Boş:** sonuç yoksa "Aramana uyan ilan yok." ve [Filtreleri temizle]; hiç ilan yoksa "Henüz ilan yok." ve [İlan ver].

### İlan detayı (SCR-007)

- **Yerleşim:** Üst çubuk "İlan", sağda favori (kalp) ve üç nokta · "Teklif · Bugün 12.10" · başlık (`text.title`) ve CMP-CREDIT · Kategori, Yapılış şekli, Konum, Kontenjan ("3 kişi, 1 yer dolu") satırları · Açıklama · ilan sahibi satırı: CMP-AVATAR, ad, "★ 4,8 (12) · Matematik, 4. sınıf" (SCR-018'i açar) · altta sabit ana düğme.
- **Görünmeyen satırlar:** uzaktan ilanda Konum, istek ilanında Kontenjan. İlan sahibi favori düğmesini görmez.
- **Durum adı:** duraklatılmış ve kapalı ilanda ilk satırın sonuna eklenir: "Teklif · Bugün 12.10 · Kapalı".

| Kim bakıyor | Ana düğme | Üç nokta menüsü |
|---|---|---|
| Başkası, teklif ilanı | [Başvur] | Şikâyet et |
| Başkası, istek ilanı | [Yardım etmek istiyorum] | Şikâyet et |
| Açık rezervasyonu olan | [Başvurunu gör] → SCR-012 | Şikâyet et |
| İlan sahibi | [Düzenle] | Duraklat ya da Yayınla · Kapat ya da Yeniden aç |
| İlan sahibi, kaldırılan ilan | yok | yok |
| Başkası, yayında olmayan ilan | yok; açık rezervasyonu varsa [Başvurunu gör] | Şikâyet et |

- **Kapatma onayı:** "İlan kapatılsın mı? Bekleyen başvurular reddedilir."
- **Pasif "Yeniden aç":** `accepted` ya da `delivered` rezervasyonu olan (`get_listing_active_count` 0'dan büyük) istek ilanında bu seçenek pasiftir (FR-031).
- **Durumlar:** kaldırılan ilanda sahibine "Bu ilan moderatör tarafından kaldırıldı."; artık görünmeyen ilanda "Bu ilan artık yayında değil." ve [İlanlara dön].
- **Başvuru penceresi, teklif:** "Başvur: {başlık}" · "Bakiyenden **30 kredi** ayrılır ve iş bitene kadar emanette bekler. Başvurun kabul edilmezse geri döner." · "Başvurudan sonra bakiyen: 210 kredi" · Not (isteğe bağlı), 0/500 · [Başvur, 30 kredi]. Bakiye yetmiyorsa düğme pasiftir: "Bakiyen yetmiyor. 20 kredin var, 30 kredi gerekiyor."
- **Başvuru penceresi, istek:** "Kabul edilirsen ve iş tamamlanırsa 36 kredi alırsın (40 kredi, %10 kesinti)." · Not (isteğe bağlı) · [Başvur].
- **Kredi bu arada değiştiyse** (FR-045) başvuru açılmaz; ekran yeni krediyle yenilenir ve mesaj: "İlanın kredisi değişti. Yeni tutara bakıp yeniden başvur."
- **Mesaj:** "Başvurun gönderildi."

### İlan ver / İlanı düzenle (SCR-008)

- **Yerleşim:** Üst çubuk "İlan ver" ya da "İlanı düzenle" · CMP-SEGMENT: Yardım istiyorum (`request`) / Yardım ediyorum (`offer`) · Başlık, 0/80 · Kategori (seçim) · Açıklama, 0/2000 · Kredi · Kontenjan (yalnız teklifte): "Aynı anda kaç kişiye yardım edebilirsin?" · Yapılış şekli (Uzaktan / Yüz yüze / İkisi de) · Konum, örnek metin "Ör. Merkez kütüphane, 2. kat" · [Yayınla]; düzenlerken [Kaydet].
- **Kredi alanının altı:** istekte "Birini kabul ettiğinde bakiyenden ayrılır."; teklifte "Her iş tamamlanınca %10 kesintiyle hesabına geçer." (oran `platform_fee_percent`).
- **Başlangıç değerleri:** yeni ilanda "Yardım istiyorum" ve "Uzaktan" seçili, kontenjan 1'dir.
- **Davranış:** "Uzaktan" seçilince Konum gizlenir. Düzenlerken tür değiştirilemez. Kategori listesinde ana kategori ve altında girintili alt kategorileri durur; ikisi de seçilebilir. Seçilen alt kategori "Dersler › Matematik" diye yazılır.
- **Hatalar:** "Başlık 5–80 karakter olmalı." · "Açıklama 20–2000 karakter olmalı." · "Kredi 1 ya da daha büyük bir tam sayı olmalı." · "Kontenjan 1 ya da daha büyük bir tam sayı olmalı." · "Kontenjan, süren iş sayısından az olamaz." · "Konumu yaz." · "Bu alanı doldur."
- **Mesajlar:** "İlanın yayında." · "İlanın güncellendi."
- **Yayınlanınca** formun yerine yeni ilanın detayı (SCR-007) açılır.
- **Yeniden gönderme:** Yeni ilanda ilk gönderimden sonra tür seçimi pasif olur. İlan önceki denemede kaydedildiyse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa "İlanın yayında." gösterilir (ARCH-010).

### İlanlarım (SCR-009)

- **Yerleşim:** Üst çubuk "İlanlarım" · CMP-LIST-ITEM listesi, en yeni ilan üstte, 20'şer · sağ altta sabit [+ İlan ver].
- **Satır:** başlık; ikincil "İstek · Yayında", altında varsa "2 başvuru bekliyor" ve teklifte "Kontenjan: 3 kişi, 2 yer dolu".
- **Davranış:** Satır SCR-007'yi açar; düzenleme ve durum değiştirme oradadır.
- **Boş:** "Henüz ilanın yok." ve [İlan ver].

### Favoriler (SCR-010)

- **Yerleşim:** Üst çubuk "Favoriler" · satırlar SCR-006 ile aynıdır; en yeni ilan üstte, 20'şer.
- **Davranış:** Satır SCR-007'yi açar. İlan favoriden yalnız orada çıkarılır; listede çıkarma düğmesi yoktur.
- **Boş:** kalp simgesi, "Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün." ve [İlanlara göz at].

### Rezervasyonlarım (SCR-011)

- **Yerleşim:** Üst çubuk "Rezervasyonlarım" ve zil · CMP-SEGMENT: Süren / Geçmiş · CMP-LIST-ITEM listesi. Kenar notu, durumun son değiştiği tarihtir (`status_changed_at`); en yeni üstte.
- **Satır:** ilanın başlığı; ikincil "Selin Koç · Yardım alıyorsun" ya da "Yardım ediyorsun"; altında durum adı.
- **Süren:** "Sıra sende" ve "Karşı taraf bekleniyor" başlıklarıyla iki bölümdür. Sıra sende bölümünde durum adı 700 kalınlıktadır. Boş bölümün başlığı gösterilmez.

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

- **Geçmiş:** Kullanıcının değerlendirmediği tamamlanmış işte durum adının yanında "Değerlendir" yazar.
- **Yükleme:** Süren işler hepsi birden, Geçmiş 20'şer yüklenir.
- **Boş:** Süren: "Süren bir işin yok." ve [İlanlara göz at]. Geçmiş: "Henüz biten bir işin yok."

### Rezervasyon detayı (SCR-012)

- **Yerleşim:** Üst çubuk "Rezervasyon", sağda sohbet simgesi (SCR-014) · durum adı (`text.title`) ve açıklama · ilan satırı (başlık, "Teklif · 30 kredi emanette", CMP-CREDIT; SCR-007'yi açar) · karşı taraf satırı (SCR-018'i açar) · Başvuru notu (varsa) · Adımlar · altta sabit düğmeler.
- **Adımlar:** Başvuru, Kabul, İş tamamlandı ve sonuç; gerçekleşenlerde onay simgesi ve tarih, sıradakinde boş daire. Son adımın adı iş bitene kadar "Sonuç", bitince durumun adıdır. Biten işte gerçekleşmemiş adımlar gösterilmez.
- **Açıklama metinleri** (burada metni olmayan durumda yalnız durum adı görünür):
  - Yeni başvuru, istek: "Kerem Tunç yardım etmek istiyor. Kabul edersen bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." İlan satırında "Kabulden sonra bakiyen 220 kredi".
  - Yeni başvuru, teklif: "Elif Aydın senden yardım istiyor. 30 kredisi emanette bekliyor."
  - Onayını bekliyor: "Selin Koç işi tamamladığını bildirdi. 22 Ara 16.20 tarihine kadar yanıt vermezsen iş kendiliğinden tamamlanır." (teslim anı + `auto_complete_hours`)
  - Yardım edene, iş bitene kadar: "Tamamlanınca 27 kredi alırsın (30 kredi, %10 kesinti)."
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

- **Pasif [Kabul et]:** "Kontenjanın dolu. Önce süren işlerden biri bitmeli." · "Bakiyen yetmiyor. 10 kredin var, 20 kredi gerekiyor."
- **Onay soruları (UX-006):** istek ilanında "Başvuru kabul edilsin mi? Bakiyenden 20 kredi ayrılır ve diğer başvurular reddedilir." · teklif ilanında "Başvuru kabul edilsin mi? 30 kredi iş bitene kadar emanette kalır." · "İşi tamamladığını bildiriyor musun? Bundan sonra işi iptal edemezsin; kredi, karşı taraf onaylayınca hesabına geçer." (düğmesi [Tamamlandı]) · "Yardımı aldığını onaylıyor musun? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. İşlem geri alınamaz." · "Başvuru reddedilsin mi?" · "Başvurudan vazgeçilsin mi?" (düğmesi [Vazgeç]) · "İş iptal edilsin mi? Kredi karşı tarafa geri döner."
- Alıcı onayında `{kesinti}`, rezervasyon fiyatı ile dondurulmuş kesinti oranından aşağı yuvarlanarak hesaplanır. `{net}`, fiyat eksi kesintidir. Örneğin 30 kredi ve %10 için 27 ve 3 yazılır, kesinti yoksa 0 yazılır.
- **Mesajlar:** "Başvuru kabul edildi." · "Başvuru reddedildi." · "Başvurundan vazgeçtin." · "İş iptal edildi." · "Karşı tarafın onayı bekleniyor." · "Kredi aktarıldı."
- **Değerlendirme penceresi:** "Selin Koç ile deneyimin nasıldı?" · 5 yıldız · Yorum (isteğe bağlı), 0/500 · ikincil [Sonra], [Gönder]. [Yardımı aldım] onaylanınca kendiliğinden açılır. Yıldız seçilmeden [Gönder] pasiftir. Mesaj: "Değerlendirmen gönderildi."
- **İtiraz penceresi:** "İtiraz et" · "Karar verilene kadar 30 kredi emanette kalır. Kararı veren moderatör, **bu kişiyle sohbetinin tamamını okuyabilir.**" · "Ne oldu?", 0/500 · [İtirazı gönder]. Hata: "Ne olduğunu yaz." Mesaj: "İtirazın alındı."

### Sohbetler (SCR-013)

- **Yerleşim:** Üst çubuk "Sohbet" ve zil · liste, en yeni üstte, 20'şer; kenar notu son mesajın tarihidir.
- **Satır:** karşı tarafın adı, altında tek satıra kısaltılmış son mesaj; kendi mesajının başında "Sen: ". Okunmamış mesaj varsa ad `color.primary` 700 ve sağda sayısı (CMP-BADGE), yoksa ad `color.text` 400.
- **Boş:** "Henüz sohbetin yok. İlk başvuruyla birlikte sohbet açılır." ve [İlanlara göz at].

### Sohbet (SCR-014)

- **Yerleşim:** Üst çubukta karşı tarafın adı (SCR-018'i açar) ve üç nokta · gün ayırıcılarıyla mesajlar · altta "Mesaj yaz" alanı ve gönder simgesi.
- **Mesaj:** kendi mesajın sağda, `color.primary` zemin ve `color.on-primary` metin; karşı tarafınki solda, `color.surface` zemin ve `color.divider` çerçeve. Saat, mesajın altında `text.nav` boyutundadır.
- **Sistem mesajı:** tam genişlikte kart: ilanın başlığı, olay metni (FR-051), saat. Dokununca SCR-012 açılır.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır.
- **Uzun basınca:** kendi mesajında "Mesaj iki tarafta da silinir." ve [Sil]; karşı tarafın mesajında [Şikâyet et].
- **Davranış:** Alan boşken gönder pasiftir; 2000 karakterden fazlası yazılamaz. Gönderilemeyen mesajın altında "Gönderilemedi. Tekrar dene" yazar.
- **Engel varsa** yazma alanının yerinde: "Bu sohbete mesaj yazılamıyor." Engeli koyan kişi ayrıca [Engeli kaldır] görür.

**İtiraz incelemesinde** (moderatör ve admin, salt okunur):

- **Yerleşim:** Üst çubuk "Sohbet incelemesi", üç nokta yoktur · gün ayırıcılarıyla mesajlar · yazma alanının yerinde "Bu sohbeti yalnız okuyabilirsin."
- **Mesaj:** yardım alanın mesajları solda (karşı tarafın mesajı görünümünde), yardım edeninkiler sağda (kendi mesajın görünümünde). Her mesajın üstünde yazanın adı bulunur. Taraflar, incelenen rezervasyona göre belirlenir.
- **Silinen ve kaldırılan mesaj:** metin görünür; başında gönderenin sildiğinde "Silindi:", moderatörün kaldırdığında "Kaldırıldı:" yazar. İkisi birden olduysa "Kaldırıldı:" yazar.
- **Davranış:** Sistem mesajı kartlarına dokunulmaz; uzun basma menüsü yoktur.

### Bildirimler (SCR-022)

- **Yerleşim:** Üst çubuk "Bildirimler", sağda "Hepsini okundu işaretle" simgesi · liste; kenar notu bildirimin tarihidir. Metinler FR-070'tedir.
- **Satır:** okunmamış bildirimin başlığı `color.primary` 700, okunmuşunki `color.text` 400.
- **Davranış:** Dokununca okundu olur ve ilgili ekran açılır. Yeni mesaj bildirimi sohbet açıldığında, FR-054 okuma sınırına göre işaretlenir. 20'şer yüklenir. Okunmamış bildirim yokken "Hepsini okundu işaretle" pasiftir. İlgili kayıt artık okunamıyorsa (ör. kaldırılan değerlendirme) bildirimin alt satırı boş kalır.
- **Boş:** "Henüz bildirimin yok."

### Oyunlar (SCR-015)

- **Yerleşim:** Üst çubuk "Günün bulmacaları" · "Serin 5 gün" (`text.title`) ve "2 gün daha oyna, 50 kredi kazan." · seri kareleri · Sudoku, Mini Sudoku, Queensguard satırları · "Yeni bulmacalar her gece 00.00'da gelir."
- **Seri kareleri:** `streak_days` kadar 40 × 40 bitişik kare; geçen günler `color.primary` zemin ve onay simgesi, kalanlar gün sayısı. Sığmayan kareler alt satıra geçer. Seri yoksa "Serin yok" ve "7 gün üst üste oyna, 50 kredi kazan."
- **Oyun satırı:** simge, ad, "Orta · 2 kredi" ya da "Orta · Yarım kaldı" ya da "Orta · Çözüldü". Zorluk adları: "Kolay" (`easy`), "Orta" (`medium`), "Zor" (`hard`), "Uzman" (`expert`).
- **Davranış:** Çözülen bulmaca yeniden açılmaz. Günün dosyası olmayan oyunun satırı pasiftir: "Bugün bu bulmaca yok." Etkin olmayan oyunun (`is_active = false`) satırı görünmez. Defter ekranı, tamamlanan bulmaca hesabında aynı etkin oyun kümesini kullanır.

### Sudoku ve Mini Sudoku (SCR-016)

- **Yerleşim:** Üst çubuk oyunun adı, sağda "Orta · 2 kredi" · tahta · CMP-SEGMENT: Rakam / Not · 1–9 ve silme tuşları (5 sütun) · "Her satırda, sütunda ve kutuda 1–9 birer kez bulunur."
- **Tahta:** kutu çizgileri `color.primary` kalın, hücre çizgileri `color.divider`. Verilen rakamlar `color.text` 700 ve değişmez; kullanıcının rakamları `color.primary`. Seçili hücre `color.divider`, aynı satır, sütun ve kutu `color.grid` zemin.
- **Davranış:** Aynı satır, sütun ya da kutuda tekrar eden rakam kırmızı ve altı çizilidir. Not seçiliyken hücreye küçük aday rakamlar yazılır. Hücredeki rakamın tuşuna yeniden basınca rakam silinir. Süre, ipucu ve geri alma yoktur.
- **Gönderme:** Tahta dolunca ve tekrar eden rakam yoksa çözüm kendiliğinden gönderilir. Sunucu kabul etmezse mesaj: "Henüz doğru değil. Rakamlarını kontrol et." Bu tahta, bir hücresi değişmeden yeniden gönderilmez. Bağlantı yoksa UX-007'deki mesaj çıkar, tahta korunur ve altında [Tekrar gönder] görünür.
- **Mini Sudoku:** 6 × 6 tahta, 1–6 tuşları, 3 sütun × 2 satır kutular; metinde "1–6".

### Queensguard (SCR-017)

- **Yerleşim:** Üst çubuk "Queensguard", sağda "Zor · 2 kredi" · tahta · "Her satırda, her sütunda ve kalın çizgiyle ayrılan her bölgede bir taç olmalı. Taçlar çapraz da olsa yan yana gelemez." · "Bir kez dokun: çarpı. İki kez dokun: taç. Üçüncü dokunuş temizler." · ikincil [Tahtayı temizle].
- **Tahta:** bölgeler `color.primary` kalın çizgiyle ayrılır. Zeminleri `color.surface`, `color.grid`, `color.nav-border` ve `color.divider` tonlarındandır; komşu bölgeler farklı tondadır. Kareler tahta ekrana sığacak kadar küçülür (5–12 kare). Taç simgesi uygulamada çizilir.
- **Çizim:** Bitişik hücre sınırları 1 birim `color.divider`, farklı bölge sınırları ve dış çerçeve 2 birim `color.primary`. Komşuluk ortak kenardır. Bölge etiketleri sayısal artan sırayla, tonlar `color.surface`, `color.grid`, `color.nav-border`, `color.divider` sırasıyla denenir. İlk geçerli renk dizisi seçilir. Dört tonla geçerli dizi yoksa her bölgeye kendinden önce atanmış komşularda en az kullanılan ton verilir, eşitlikte listedeki ilk ton kullanılır. Taç hücre kenarının %60 genişliğindedir ve ortalanır. `24 × 24` çizim alanında dolu, çerçevesiz yol noktaları sırayla `(3,7), (8,12), (12,4), (16,12), (21,7), (19,18), (5,18)` olur ve başlangıç noktasına kapanır. Normal taç `color.primary`, hatalı taç `color.note` ve altı çizilidir.
- **Davranış:** Kurala uymayan taçlar kırmızı ve altı çizilidir. Taç sayısı tahta boyuna ulaşınca ve hata yoksa çözüm kendiliğinden gönderilir; gönderilemezse SCR-016'daki gibi [Tekrar gönder] görünür. Temizleme onayı: "Bütün taçlar ve çarpılar silinsin mi?" · [Temizle]. Tahta boşken [Tahtayı temizle] pasiftir.

### Kazanma penceresi (SCR-016 ve SCR-017)

- **Yerleşim:** "Çözdün!" · "+2" dairesi · "2 kredi hesabına geçti." · "Serin 5 gün. 2 gün daha oyna, 50 kredi kazan." · [Diğer bulmacalar] (SCR-015).
- **Durumlar:** seri tamamlandıysa "7 günlük seri tamam! 50 kredi daha kazandın."; günlük ödül sınırı dolduysa "Bugünün ödül sınırı doldu, ama serin sürüyor." Serinin tamamlandığı gün sınır metni "Bugünün ödül sınırı doldu." olur ve o gün kazanılan sonraki bulmacalarda seri cümlesi yazmaz. Ödül yazılmadıysa kredi dairesi ve "hesabına geçti" cümlesi yoktur.
- **Kapanınca:** pencere geri tuşuyla kapatılırsa da SCR-015 açılır.
- **Gece yarısı geçtiyse** kazanma yerine: "Yeni gün başladı. Bu bulmacanın süresi doldu." ve [Yeni bulmacalar].

### Profil, kendi (SCR-018)

- **Yerleşim:** Üst çubuk "Profil" ve zil · CMP-AVATAR (72 × 72), yanında ad (`text.title`), "Bilgisayar Mühendisliği, 3. sınıf", üniversite ve "★ 4,7 (9)" · hakkında yazısı (varsa) · ikincil [Profili düzenle] (SCR-019) · menü satırları · alt menü.
- **Menü satırı:** en az 50 birim yükseklik, üstte `color.divider` çizgi; solda `color.primary` simge, ad, sağda `color.text-secondary` bilgi ve sağ ok.

| Bölüm | Satır | Sağdaki bilgi | Açtığı ekran | Kim görür |
|---|---|---|---|---|
| başlıksız | Kredi hareketleri | "240 kredi" | SCR-020 | herkes |
| | İlanlarım | yok | SCR-009 | herkes |
| | Favoriler | yok | SCR-010 | herkes |
| | Değerlendirmelerim | değerlendirme sayısı | kendi profilinin başkalarına görünen hâli | herkes |
| | Engellenenler | yok | SCR-021 | herkes |
| Moderasyon | Şikâyetler ve itirazlar | "4 açık" (SCR-023'teki iki sekmenin toplamı; 0 ise yazılmaz) | SCR-023 | ROLE-MODERATOR, ROLE-ADMIN |
| | Kullanıcılar | yok | SCR-027 | ROLE-MODERATOR, ROLE-ADMIN |
| Yönetim | Ekonomi ayarları | yok | SCR-025 | ROLE-ADMIN |
| | İstatistikler | yok | SCR-026 | ROLE-ADMIN |
| en altta, ayrı | Çıkış yap (sağ ok yok) | yok | SCR-001 | herkes |

- **Davranış:** [Çıkış yap] onay sormaz. Hiç değerlendirme yoksa yıldızın yerinde "Henüz değerlendirme yok" yazar.

### Profil, başkasının (SCR-018)

- **Yerleşim:** Üst çubuk "Profil", sağda üç nokta · kimlik bölümü ve hakkında yazısı, kendi profildeki gibi · "Değerlendirmeler (12)" başlığı ve liste. E-posta ve bakiye görünmez.
- **Değerlendirme:** beş yıldız (dolular `color.primary`), yorum (varsa), "Elif Aydın · Bugün" (tarihte saat yazmaz); sağda üç nokta: Şikâyet et (kullanıcının kendi yazdığı değerlendirmede görünmez). En yeni üstte, 20'şer yüklenir.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır. Kullanıcı kendi profilini "Değerlendirmelerim"den ya da değerlendirme bildiriminden açtıysa bu menü görünmez; değerlendirmelerdeki Şikâyet et kalır.
- **Engelleme onayı:** "Bu kişi engellensin mi? Birbirinizin ilanlarını göremez ve mesajlaşamazsınız. Süren işleriniz devam eder." · [Engelle]. Engeli kaldırmak onay sormaz.
- **Boş:** "Henüz değerlendirme yok."
- **Mesajlar:** "Kişi engellendi." · "Engel kaldırıldı."

### Profili düzenle (SCR-019)

- **Yerleşim:** Üst çubuk "Profili düzenle" · CMP-AVATAR (72 × 72), yanında kamera simgeli "Fotoğraf seç" bağlantısı, altında "JPG ya da PNG, en çok 2 MB" · Ad soyad · Bölüm (seçim) · Sınıf (seçim) · Hakkında, 0/300 · ikincil metinle e-posta, üniversite ve "E-posta ve üniversite değiştirilemez." · [Kaydet].
- **Davranış:** Fotoğraf varsa ayrıca "Fotoğrafı kaldır" bağlantısı görünür. Bölümler SCR-002'deki gibi sıralanır.
- **Hatalar:** "Ad soyad 2–60 karakter olmalı." · "Fotoğraf JPG ya da PNG olmalı ve 2 MB'ı geçmemeli."
- **Mesaj:** "Profilin güncellendi."

### Kredi hareketleri (SCR-020)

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

### Şikâyet penceresi (SCR-007, SCR-014 ve SCR-018)

- **Yerleşim:** "Şikâyet et" · CMP-OPTION-LIST, başlığı "Neden?", seçenekler FR-073'teki sırayla · "Ayrıntı (isteğe bağlı)", 0/500, örnek metin "Moderatöre yardımcı olacak bilgiyi yaz." · [Gönder]. "Akademik dürüstlüğe aykırı" seçeneğinin altında "Ör. sınavda yardım istemek" yazar.
- **Davranış:** Kullanıcı, ilan, mesaj ve değerlendirme için aynıdır. Neden seçilmeden [Gönder] pasiftir. "Diğer" seçilince ayrıntı zorunlu olur; hata: "Ne olduğunu yaz."
- **Mesajlar:** "Şikâyetin alındı. Moderatör inceleyecek." · önceki şikâyeti açıksa "Bunu zaten şikâyet ettin."

### Engellenenler (SCR-021)

- **Yerleşim:** Üst çubuk "Engellenenler" · satırlar: ad, altında bölüm, sağda ikincil [Kaldır]. Kenar notu engellediğin tarihtir; en son engellenen üstte, 20'şer.
- **Davranış:** Satır o kişinin profilini (SCR-018) açar. [Kaldır] onay sormaz. Mesaj: "Engel kaldırıldı."
- **Boş:** "Engellediğin kimse yok."

### Şikâyetler ve itirazlar (SCR-023)

- **Yerleşim:** Üst çubuk "Şikâyetler ve itirazlar" · CMP-SEGMENT: "Şikâyetler (3)" / "İtirazlar (1)" (parantezde satır sayısı) · liste. Yalnız açık kayıtlar görünür, en eskisi üstte; liste sayfalara bölünmez, hepsi birden yüklenir.
- **Şikâyet satırı:** "İlan: {başlık}", "Mesaj: {yazanın adı}", "Değerlendirme: {yazanın adı}" ya da "Kullanıcı: {ad}"; ikincil satırda neden; birden çok şikâyet varsa altında "2 şikâyet"; sağda sağ ok. Kenar notu ilk şikâyetin tarihidir. Satır SCR-024'ü açar.
- **İtiraz satırı:** ilanın başlığı; ikincil satırlarda "Yardım alan: Elif Aydın" ve altında "Yardım eden: Selin Koç"; sağda emanetteki kredi (CMP-CREDIT). Kenar notu itirazın açıldığı tarihtir (`status_changed_at`). Satır SCR-024'ü açar.
- **Davranış:** Aynı içerik hakkındaki açık şikâyetler tek satırdır. Kullanıcı, kendisiyle ilgili şikâyeti ve taraf olduğu itirazı bu listede görmez.
- **Boş:** "Bekleyen şikâyet yok." · "Bekleyen itiraz yok."

### İnceleme: şikâyet (SCR-024)

- **Yerleşim:** Üst çubuk "İnceleme" · "İlan şikâyeti" (`text.title`; diğerleri "Mesaj şikâyeti", "Değerlendirme şikâyeti", "Kullanıcı şikâyeti") · içerik kartı · Neden, Şikâyet eden (ad ve tarih, her biri ayrı satırda), Ayrıntı ("Can: Sınav sorusu satıyor.") satırları · CMP-OPTION-LIST, başlığı "Karar" · altta sabit [Kararı kaydet].
- **İçerik kartı:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`. İlanda başlık, CMP-CREDIT, açıklama ve "Teklif · Onur Tekin" (SCR-007'yi açar); mesaj ve değerlendirmede yalnız o metin ve yazanın adı. Silinmiş mesajın metni de görünür. Kullanıcıda CMP-AVATAR, ad, "Fizik, 2. sınıf", üniversite, "★ 4,7 (9)" ve hakkında yazısı (varsa); SCR-018'i açar.

| Şikâyet edilen | Kararlar |
|---|---|
| ilan | İlanı kaldır · İlanı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| mesaj | Mesajı kaldır · Mesajı kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| değerlendirme | Değerlendirmeyi kaldır · Değerlendirmeyi kaldır ve kullanıcıyı askıya al · Şikâyeti reddet |
| kullanıcı | Kullanıcıyı askıya al · Şikâyeti reddet |

- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Moderatör, başka bir moderatör hakkındaki askı seçeneğini pasif görür: "Bu hesabı yalnız admin askıya alabilir." Admin hesabında bu seçenek iki rolde de pasiftir: "Admin hesabı askıya alınamaz."
- **Kaldırma onayları (UX-006):** "İlan kaldırılsın mı? Bekleyen başvurular reddedilir ve ilan yeniden açılamaz." · [İlanı kaldır]. "Mesaj kaldırılsın mı? Yerinde 'Bu mesaj kaldırıldı' yazar." · [Mesajı kaldır]. "Değerlendirme kaldırılsın mı? Puan ortalamasından da çıkar." · [Değerlendirmeyi kaldır]. Şikâyeti reddetmek onay sormaz; aynı içerik yeniden şikâyet edilebilir.
- **Askı onayı (UX-006):** "Kullanıcı askıya alınsın mı?" · "İlan kaldırılır, Onur Tekin'in erişimi kesilir. Bekleyen ve süren işleri iptal edilir, emanetteki krediler alıcılara döner." · [Askıya al]. İlk cümlecik yalnız içerik de kaldırılıyorsa, o içeriğin adıyla yazılır; bu durumda yalnız askı onayı sorulur, kaldırma onayı ayrıca sorulmaz.
- **İçerik bu arada kalktıysa:** "Bu içerik artık yok." ve yalnız [Şikâyeti kapat]. Kullanıcı şikâyetinde, kullanıcı zaten askıdaysa "Bu hesap zaten askıda." ve yalnız [Şikâyeti kapat]. Sahibinin duraklattığı ya da kapattığı ilan kalkmış sayılmaz; kararlar değişmez.
- **Mesaj:** "Karar kaydedildi."

### İnceleme: itiraz (SCR-024)

- **Yerleşim:** Üst çubuk "İnceleme" · "İtiraz" (`text.title`) · ilanın başlığı ve CMP-CREDIT · Yardım alan, Yardım eden, Kabul, Tamamlandı (teslim edildiyse), İtiraz nedeni satırları · ikincil [Sohbetin tamamını oku] (SCR-014, salt okunur) · CMP-OPTION-LIST, başlığı "Karar" · Gerekçe, 0/500, altında "İki taraf da görür." · altta sabit [Kararı kaydet].
- **Kararlar:** "Krediyi yardım alana iade et", altında "30 kredi" (`refunded`) · "Krediyi yardım edene aktar", altında "27 kredi, %10 kesinti" (`completed`).
- **Davranış:** Karar seçilmeden [Kararı kaydet] pasiftir. Hata: "Gerekçe yaz."
- **Onay (UX-006):** aktarmada "Karar kaydedilsin mi? Yardım edene {net} kredi geçer, {kesinti} kredi kesilir. Karar geri alınamaz.", iadede "Karar kaydedilsin mi? {tutar} kredi yardım alana hemen iade edilir. Karar geri alınamaz." · [Kararı kaydet]. `{net}` ve `{kesinti}` rezervasyonun sabit fiyat ve oranından hesaplanır. `{tutar}` emanetin tamamıdır.
- **Mesaj:** "Karar kaydedildi."

### Ekonomi ayarları (SCR-025)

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

- **Yerleşim:** Üst çubuk "İstatistikler", sağda yenile simgesi · iki sütunda dört sayı kutusu: "kullanıcı", "yayındaki ilan", "tamamlanan iş", "açık şikâyet" · "Krediler": Dolaşan, Emanette, Yakılan · "Denetim": Üretilen − yakılan, Dolaşan + emanette · onay simgesiyle "Krediler eşit".
- **Sayı kutusu:** `color.surface` zemin, `color.divider` çerçeve, `radius.sm`; sayı `text.title` `color.primary`, altında ad `text.secondary`.
- **Eşitlik bozuksa:** hata simgesi ve `color.error` ile "Krediler eşit değil. Fark: 12 kredi".
- **Davranış:** Sayılar ekran açılınca ve yenile simgesine basınca hesaplanır.

### Kullanıcılar (SCR-027)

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
- **Kesin ret:** `state_changed` kesin ret olarak gelirse UX-007'deki değişen kayıt mesajı çıkar ve bakiye yenilenir. Sonraki [Kaydet] yeni bir düzeltme sayılır.
- **Sonucu belirsiz düzeltme:** Sonuç sorgulanırken "Düzeltme denetleniyor." gösterilir. İşlem defterde bulunursa güncel bakiye yüklenir, düzeltme penceresi kapanır ve "Kredi düzeltildi." gösterilir. Bulunmazsa veya bağlantı kurulamazsa "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] gösterilir. [Tekrar dene] ilk hedef, tutar, gerekçe ve işlem anahtarını gönderir. [Geri dön] pencereyi kapatır, bekleyen işlemi korur. Sunucudan kesin ret alındığında ilgili hata gösterilir ve yeni düzeltmeye izin verilir.

## Açık sorular

Açık soru kalmadı.
