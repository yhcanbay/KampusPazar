---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# Arayüz ve Kullanıcı Deneyimi

> Görsel dil, ekran listesi, navigasyon ve her ekranın davranışı.

**Görsel kaynak:** `design/kampuspazar_kareli_defter_v3.html` ("kareli defter" tasarımı). Uygulama bir okul defteri sayfası gibi görünür: beyaz kareli kâğıt, mavi mürekkeple yazılmış başlıklar ve solda kırmızı kenar çizgisi. Renk, yazı tipi, çizgi ve bileşen biçimleri bu dosyadan alınmıştır. Dosyadaki örnek içerik (kredi tutarları, kişi adları, dört sekmeli menü) bağlayıcı değildir.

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
| `color.note` | `#C62828` | Kırmızı kalem: öne çıkan kenar notları, günün bulmacası |
| `color.note-muted` | `#888888` | Geri plandaki kenar notları |
| `color.error` | `#C62828` | Hata metni ve simgesi |
| `color.text` | `#222222` | Gövde metni, bölüm başlığı |
| `color.text-secondary` | `#666666` | İkincil metin |
| `color.divider` | `#C9D6EE` | Liste öğeleri arasındaki çizgi |
| `color.nav-border` | `#E3EBF7` | Alt menünün üst çizgisi |
| `color.nav-inactive` | `#7A7A7A` | Seçili olmayan sekme |

**Yazı**

Yazı tipi Atkinson Hyperlegible Next'tir (SIL Open Font License; dosyası uygulamaya gömülür, paket gerekmez). Tasarım dosyasındaki Atkinson Hyperlegible'ın yeni sürümüdür. Eski sürümde "İ" harfi bulunmadığı için kullanılmaz.

Tasarım 290 birim genişliğinde bir telefona çizilmiştir. Ölçüler, oranlar korunsun diye 360 birimlik gerçek telefon genişliğine büyütülmüştür (× 1,24, yuvarlanmış).

| Token | Tasarımda | Uygulamada | Kalınlık | Kullanım |
|---|---|---|---|---|
| `text.display` | 28 | 34 | 700 | Bakiye |
| `text.item` | 14 | 17 | 700 | Liste öğesi başlığı |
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
| `radius.sm` | 5 | Düğme köşesi |
| `size.grid` | 20 | Kareli kâğıdın kare kenarı; çizgi kalınlığı 1 |
| `size.margin-column` | 72 | Kenar notu sütununun genişliği; kenar çizgisi sütunun sağında, kalınlığı 2 |
| `size.credit` | 38 | Kredi dairesinin çapı; çizgi kalınlığı 2 |
| `size.nav-icon` | 24 | Alt menü simgesi |

## 2. Ortak bileşenler

Flutter'ın hazır Material 3 bileşenleri kullanılır ve yukarıdaki tokenlarla temalanır.

### CMP-PAPER — Kareli zemin

- **Görünüm:** `color.surface` üzerine yatay ve dikey `color.grid` çizgileri, aralık `size.grid`.
- **Kullanım:** Bütün ekranların zemini. Kaydırınca zemin sabit kalır.

### CMP-MARGIN-ROW — Kenar notlu satır

- **Görünüm:** Solda `size.margin-column` genişliğinde not sütunu (`text.note`), kenar çizgisi (`color.margin`), sağda içerik. İçerik solundan `space.lg`, sağından `space.xl` boşluk bırakır.
- **Not rengi:** öne çıkan not `color.note`, diğerleri `color.note-muted`.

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

- **Görünüm:** Zemin `color.surface`, üstte 1 birimlik `color.nav-border` çizgi. Her sekmede simge ve altında `text.nav` ad. Seçili sekme `color.primary`, diğerleri `color.nav-inactive`.

Giriş alanı, üst çubuk ve alttan açılan pencere tasarım dosyasında yoktur; görünümleri karara bağlanmadı (Açık sorular).

## 3. Arayüz kuralları

### UX-001 — Yükleniyor, boş ve hata durumları

- **Yükleniyor:** Ekranın ortasında dönen gösterge.
- **Boş:** Simge, kısa açıklama ve ilgili eylem düğmesi.
- **Hata:** Hata mesajı ve "Tekrar dene" düğmesi.

### UX-002 — Form hataları

Form hatası, gönderme düğmesine basılınca ilgili alanın altında gösterilir. Girilen bilgiler silinmez.

### UX-003 — Yalnız tasarımın renkleri

Yukarıdaki renk tokenları dışında renk kullanılmaz. Hata rengi kenar notlarıyla aynı kırmızı olduğu için hata her zaman bir simgeyle birlikte gösterilir.

### UX-004 — Platform

Hedef yalnız Android telefondur. Düzen 360 birim ve üzeri genişlik için yapılır. Uygulama adı, logo yerine "KampüsPazar" yazısıyla gösterilir (`color.primary`, 700).

## 4. Navigasyon

Alt menüde beş sekme vardır: İlanlar (SCR-006), Rezervasyonlar (SCR-011), Oyunlar (SCR-015), Sohbet (SCR-013), Profil (SCR-018).

- Bildirimler (SCR-022) üstteki zil simgesinden açılır; zilde okunmamış sayısı görünür.
- Moderasyon ve yönetim ekranları Profil'den açılır. Moderatör yalnız moderasyon girişini, admin ikisini de görür; öğrenci hiçbirini görmez.

```mermaid
flowchart LR
    SCR-001[Giriş] --> SCR-006[İlanlar]
    SCR-001 --> SCR-002[Kayıt] --> SCR-003[E-postanı doğrula] --> SCR-001
    SCR-001 --> SCR-004[Şifremi unuttum] -- e-postadaki bağlantı --> SCR-005[Yeni şifre] --> SCR-001
    SCR-006 --> SCR-007[İlan detayı] --> SCR-012[Rezervasyon detayı]
    SCR-006 --> SCR-008[İlan oluştur]
    SCR-011[Rezervasyonlarım] --> SCR-012 --> SCR-014[Sohbet]
    SCR-013[Sohbetler] --> SCR-014
    SCR-015[Oyunlar] --> SCR-016[Sudoku]
    SCR-015 --> SCR-017[Queensguard]
    SCR-018[Profil] --> SCR-019[Profili düzenle]
    SCR-018 --> SCR-009[İlanlarım] --> SCR-008
    SCR-018 --> SCR-010[Favoriler]
    SCR-018 --> SCR-020[Kredi hareketleri]
    SCR-018 --> SCR-021[Engellenenler]
    SCR-018 --> SCR-023[Şikâyetler ve itirazlar] --> SCR-024[İnceleme]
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
| SCR-007 | İlan detayı | MOD-LISTINGS | oturum açmış herkes | FR-033, FR-040, FR-071, FR-073 |
| SCR-008 | İlan oluştur / düzenle | MOD-LISTINGS | oturum açmış herkes | FR-030, FR-031, FR-032 |
| SCR-009 | İlanlarım | MOD-LISTINGS | oturum açmış herkes | FR-034 |
| SCR-010 | Favoriler | MOD-LISTINGS | oturum açmış herkes | FR-071 |
| SCR-011 | Rezervasyonlarım | MOD-BOOKINGS | oturum açmış herkes | FR-040 |
| SCR-012 | Rezervasyon detayı | MOD-BOOKINGS | rezervasyonun tarafları | FR-040, FR-041, FR-042, FR-044, FR-046 |
| SCR-013 | Sohbetler | MOD-CHAT | oturum açmış herkes | FR-050, FR-054 |
| SCR-014 | Sohbet | MOD-CHAT | sohbetin katılımcıları | FR-051, FR-052, FR-053, FR-055, FR-073 |
| SCR-015 | Oyunlar ve seri | MOD-GAMES | oturum açmış herkes | FR-060, FR-063, FR-064 |
| SCR-016 | Sudoku (9×9 ve 6×6) | MOD-GAMES | oturum açmış herkes | FR-062, FR-063 |
| SCR-017 | Queensguard | MOD-GAMES | oturum açmış herkes | FR-062, FR-063 |
| SCR-018 | Profil (kendi ve başkasının) | MOD-AUTH | oturum açmış herkes | FR-004, FR-007, FR-046, FR-072, FR-073 |
| SCR-019 | Profili düzenle | MOD-AUTH | oturum açmış herkes | FR-007 |
| SCR-020 | Kredi hareketleri | MOD-ECONOMY | oturum açmış herkes | FR-021 |
| SCR-021 | Engellenenler | MOD-MODERATION | oturum açmış herkes | FR-072 |
| SCR-022 | Bildirimler | MOD-NOTIFICATIONS | oturum açmış herkes | FR-070 |
| SCR-023 | Şikâyetler ve itirazlar | MOD-MODERATION | ROLE-MODERATOR, ROLE-ADMIN | FR-044, FR-073 |
| SCR-024 | İnceleme | MOD-MODERATION | ROLE-MODERATOR, ROLE-ADMIN | FR-044, FR-073, FR-074 |
| SCR-025 | Ekonomi ayarları | MOD-ECONOMY | ROLE-ADMIN | FR-023 |
| SCR-026 | İstatistikler | MOD-ADMIN | ROLE-ADMIN | FR-024, FR-081 |
| SCR-027 | Kullanıcılar (rol, kredi, askı) | MOD-ADMIN | ROLE-ADMIN | FR-025, FR-074, FR-080 |

Ayrı ekran olmayan, alttan açılan pencereler:

| Pencere | Açıldığı ekran | Gereksinim |
|---|---|---|
| Başvuru | SCR-007 | FR-040 |
| Değerlendirme | SCR-012 | FR-046 |
| İtiraz açma | SCR-012 | FR-044 |
| Şikâyet etme | SCR-007, SCR-014, SCR-018 | FR-073 |

Ekranların yerleşimi, metinleri ve durumları henüz yazılmadı (Açık sorular).

Kesinleşen metinler: "E-postanı doğrula", "Tekrar gönder", "Tekrar dene", "Bu mesaj silindi", "Bu mesaj kaldırıldı".

## Açık sorular

1. Tasarım dosyasındaki ana ekran ("Defter": bakiye, "Yardım iste" düğmesi, bölümünden istekler, günün bulmacası) ekran listesine eklenecek mi? Eklenirse menü nasıl değişir? "Rezervasyonlar" adı beş sekmeli menüye sığmıyor; kısa adı ne olacak?
2. Tasarımda ilanların kenar notunda "Bugün 18.00", "Yarın" gibi bir zaman yazıyor, ama ilanda böyle bir alan yok. Kenar notunda ne gösterilecek?
3. Kırmızı kenar çizgisi ve not sütunu hangi ekranlarda olacak?
4. Giriş alanı, üst çubuk ve alttan açılan pencere nasıl görünecek?
5. Tasarım Tabler simgelerini kullanıyor. Flutter'ın hazır simgeleri mi kullanılacak, yoksa Tabler için paket mi eklenecek?
6. Moderatör askıyı hangi ekrandan kaldıracak? Kullanıcılar ekranı yalnız admine açık.
7. Gri kenar notlarının (`#888888`) ve seçili olmayan sekmelerin (`#7A7A7A`) zeminle kontrastı 3,5:1 ve 4,3:1'dir; erişilebilirlik için önerilen en az değer 4,5:1'dir. `#666666` yapılsın mı?
8. Her ekranın yerleşimi, metinleri ve durumları nedir?
