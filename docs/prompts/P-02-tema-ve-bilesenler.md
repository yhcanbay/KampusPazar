---
id: P-02
baslik: Tema ve ortak bileşenler
durum: aktif
rev: 9
kod_rev: 9
son_karar: D-106
kaynaklar:
  - docs/03-technical-architecture.md@22
  - docs/05-ui-ux-guidelines.md@64
kapsar: [CMP-PAPER, CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-CREDIT, CMP-BUTTON-PRIMARY, CMP-BUTTON-SECONDARY, CMP-BOTTOM-NAV, CMP-BADGE, CMP-TOP-BAR, CMP-INPUT, CMP-SELECT, CMP-SEGMENT, CMP-OPTION-LIST, CMP-AVATAR, CMP-SHEET, CMP-MESSAGE, UX-001, UX-002, UX-003, UX-004, UX-005, UX-006, UX-007, UX-008, UX-009, UX-010, NFR-002, CMP-PAGE-SCAFFOLD]
onkosul: [P-01]
cikti_dosyalari:
  - frontend/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml
  - frontend/android/app/src/main/res/mipmap-hdpi/ic_launcher.png
  - frontend/android/app/src/main/res/mipmap-hdpi/ic_launcher_background.png
  - frontend/android/app/src/main/res/mipmap-hdpi/ic_launcher_foreground.png
  - frontend/android/app/src/main/res/mipmap-mdpi/ic_launcher.png
  - frontend/android/app/src/main/res/mipmap-mdpi/ic_launcher_background.png
  - frontend/android/app/src/main/res/mipmap-mdpi/ic_launcher_foreground.png
  - frontend/android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
  - frontend/android/app/src/main/res/mipmap-xhdpi/ic_launcher_background.png
  - frontend/android/app/src/main/res/mipmap-xhdpi/ic_launcher_foreground.png
  - frontend/android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
  - frontend/android/app/src/main/res/mipmap-xxhdpi/ic_launcher_background.png
  - frontend/android/app/src/main/res/mipmap-xxhdpi/ic_launcher_foreground.png
  - frontend/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
  - frontend/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_background.png
  - frontend/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png
  - frontend/android/app/src/main/res/values-night/styles.xml
  - frontend/android/app/src/main/res/values/colors.xml
  - frontend/android/app/src/main/res/values/styles.xml
  - frontend/assets/fonts/AtkinsonHyperlegibleNext-Bold.ttf
  - frontend/assets/fonts/AtkinsonHyperlegibleNext-Regular.ttf
  - frontend/assets/fonts/OFL.txt
  - frontend/lib/app.dart
  - frontend/lib/screens/home/home_shell.dart
  - frontend/lib/theme/app_colors.dart
  - frontend/lib/theme/app_sizes.dart
  - frontend/lib/theme/app_text.dart
  - frontend/lib/theme/app_theme.dart
  - frontend/lib/widgets/app_avatar.dart
  - frontend/lib/widgets/app_bottom_nav.dart
  - frontend/lib/widgets/app_input.dart
  - frontend/lib/widgets/app_message.dart
  - frontend/lib/widgets/app_segment.dart
  - frontend/lib/widgets/app_select.dart
  - frontend/lib/widgets/app_sheet.dart
  - frontend/lib/widgets/count_badge.dart
  - frontend/lib/widgets/credit_circle.dart
  - frontend/lib/widgets/empty_view.dart
  - frontend/lib/widgets/error_view.dart
  - frontend/lib/widgets/format.dart
  - frontend/lib/widgets/list_item.dart
  - frontend/lib/widgets/loading_view.dart
  - frontend/lib/widgets/margin_row.dart
  - frontend/lib/widgets/option_list.dart
  - frontend/lib/widgets/page_scaffold.dart
  - frontend/lib/widgets/paged_list.dart
  - frontend/lib/widgets/paper_background.dart
  - frontend/lib/widgets/primary_button.dart
  - frontend/lib/widgets/reload_on_return.dart
  - frontend/lib/widgets/secondary_button.dart
  - frontend/lib/widgets/text_validation.dart
  - frontend/lib/widgets/top_bar.dart
  - frontend/pubspec.yaml
  - frontend/test/flutter_test_config.dart
  - frontend/test/widgets/app_components_test.dart
  - frontend/test/widgets/format_test.dart
  - frontend/test/widgets/text_validation_test.dart
  - frontend/tool/render_launcher_icon.dart
---

# P-02 — Tema ve ortak bileşenler

<!-- PROMPT:BASLANGIC -->

## 1. Görev

P-00'daki tasarım tokenlarını, yazı tipini ve bütün `CMP-` bileşenlerini uygula. `HomeShell` ortak tema ve bileşenleri kullanır. Uygulama simgesini üret. Ekranlarda tanımlı ortak bileşenler kullanılır.

## 2. Bağlam

Görünüş bir okul defteridir: kareli kâğıt, mavi mürekkep, solda kırmızı kenar çizgisi. Renk, ölçü ve davranışların tanımı P-00'dadır; burada sınıf adları ve P-00'da yazmayan uygulama ayrıntıları vardır.

## 3. Veri modeli

Bu promptta tablo yok.

## 4. İş kuralları

**Renk eşlemesi.** Material 3 `ColorScheme.light`: `primary`, `secondary`, `tertiary` = `color.primary`; karşılık gelen `on*` = `color.on-primary`. Bu renklerin `*Container` ve `*Fixed` = `color.grid`; `*FixedDim` = `color.nav-border`; `on*Container` ve `on*Fixed` = `color.primary`; `on*FixedVariant` = `color.text-secondary`. `surface`, `surfaceContainer*`, `surfaceBright`, `surfaceDim` = `color.surface`; `onSurface` = `color.text`; `onSurfaceVariant` = `color.text-secondary`. `outline` = `color.divider`, `outlineVariant` = `color.nav-border`. `error` ve `onErrorContainer` = `color.error`; `onError` = `color.on-primary`; `errorContainer` = `color.surface`. `inverseSurface`, `shadow` ve `scrim` = `color.text`; `onInverseSurface` = `color.surface`; `inversePrimary` = `color.grid`. Renkleri sistem temasından veya tohumdan üretme.

`turkeyNow()`, `turkeyToday()` ve göreli tarih biçimleyicileri ortak saat girdisini kullanır. Üretimde varsayılan `DateTime.now`; widget testinde verilen `DateTime Function() now` üzerinden P-00’daki an. Aynı gösterim içinde saat tek kez okunur.

1. **Tokenlar:** `theme/app_colors.dart` (`AppColors.primary`…), `theme/app_text.dart` (`AppText.item`…), `theme/app_sizes.dart` (`AppSpace.lg`, `AppRadius.sm`, `AppSize.grid`…). Token adındaki nokta sınıfa, tire büyük harfe dönüşür: `color.text-secondary` → `AppColors.textSecondary`.
2. **Tema:** `theme/app_theme.dart`, `buildTheme()`. Material 3; `ColorScheme`'in bütün renkleri tokenlardan gelir, `ColorScheme.fromSeed` kullanılmaz. Dokunma dalgası `color.grid`, imleç ve metin seçimi `color.primary` tonundadır. Bileşenlerde gölge ve yükseklik tonu (`surfaceTint`) yoktur.
3. **Yazı tipi:** `AtkinsonHyperlegibleNext-Regular.ttf` (400) ve `AtkinsonHyperlegibleNext-Bold.ttf` (700), googlefonts/atkinson-hyperlegible-next deposunun `7925f50f649b3813257faf2f4c0b381011f434f1` revizyonundaki `fonts/ttf` klasöründen indirilir ve `frontend/assets/fonts/` altına, lisans metni `OFL.txt` ile birlikte konur. Aile adı `AtkinsonHyperlegibleNext`.
4. **Tarih yazımı** (`theme` değil, `widgets/format.dart`): aylar "Oca, Şub, Mar, Nis, May, Haz, Tem, Ağu, Eyl, Eki, Kas, Ara"; saat "14.30".

| Fonksiyon | Örnek sonuç |
|---|---|
| `marginDate(DateTime)` | bugün: "Bugün" ve ikinci satırda "14.30" · dün: "Dün" · daha eski: "18 Ara" · önceki yıllar: "18 Ara 2025" |
| `inlineDate(DateTime)` | aynı kural, tek satırda: "Bugün 14.30", "Dün", "18 Ara" |
| `dayText(DateTime)` | aynı kural, saatsiz: "Bugün", "Dün", "18 Ara", "18 Ara 2025" |
| `dateTimeText(DateTime)` | "22 Ara 16.20" |
| `ratingText(double)` | "4,8"; tam sayıda "5,0" |
| `creditText(int)` | "30 kredi" (basamak ayırıcı yoktur) |
| `turkeyNow()` · `turkeyToday()` | Türkiye saatiyle (UTC+3) şu an (`DateTime`) ve bugünün tarihi (`String`, "2026-12-20") |

5. **[NFR-002]** Yalnız simgeden oluşan düğmenin `tooltip` değeri doludur ve ekran okuyucu onu okur. Yazı boyutu %130 iken hiçbir bileşende metin kesilmez ve taşma uyarısı çıkmaz.
6. **[UX-003]** Token dışında renk kullanılmaz.

## 5. Ekranlar

`PageScaffold` üst barı ve sabit alt alanı güvenli alanla birlikte kurar; güvenli alanın yüksekliği çubuk ölçülerinin içine alınmaz. `AppBottomNav` 64 dp ve `TopBar` %100 ölçekte 56 dp taban ölçüsünü, `showAppSheet` pencere çizgisi, perdesi ve boşluklarını P-00’daki sayılarla uygular.

Yeni ekran yok. `HomeShell` CMP-BOTTOM-NAV'ı ve CMP-PAPER zeminini kullanır.

**Bileşen sınıfları** (`lib/widgets/`):

| Bileşen | Sınıf ve başlıca değerleri | Not |
|---|---|---|
| CMP-PAPER | `PaperBackground(child)` | `CustomPainter`; kaydırınca sabit kalır |
| CMP-PAGE-SCAFFOLD | `PageScaffold(title, actions, body, bottom, floatingButton, onRefresh)`; `PageScaffold.list(title, actions, body, bottom, floatingButton)` | CMP-TOP-BAR, CMP-PAPER ve altta sabit düğme alanı. P-00'daki ölçüler uygulanır. `title` boşsa üst çubuk yoktur. `bottom` düğme listesidir, alt alta dizilir. `PageScaffold` içeriği kendisi kaydırır; içerik aşağı çekilince `onRefresh` çağrılır. `.list` kendi kayan içerik içindir, boşlukları içerik verir. |
| CMP-MARGIN-ROW | `MarginRow(date, child, now)`; `MarginRow.icon(icon, color, child)`; `MarginRow.empty(child)` | Kenar çizgisi satırlar arasında kesilmez; liste kısa olsa da ekranın altına kadar iner |
| CMP-LIST-ITEM | `ListItem(title, lines, trailing, onTap, titleStyle, divider)` | `lines`: ikincil satırlar; satırlar arası 2 birim. `divider`: önceki öğeyle arasındaki çizgi, ilk öğede `false` |
| CMP-CREDIT | `CreditCircle(amount)`; `CreditCircle.text("+2")` | |
| CMP-BUTTON-PRIMARY · SECONDARY | `PrimaryButton(label, onPressed, loading)` · `SecondaryButton(...)` | `onPressed` boşsa pasif; pasif görünüş %40 opaklık |
| CMP-BOTTOM-NAV | `AppBottomNav(index, onSelected, unreadMessages)` | `NavigationBar` üzerine kurulur; seçim göstergesi (hap) yoktur |
| CMP-BADGE | `CountBadge(count)`; `CountBadge.over(count, child)` | |
| CMP-TOP-BAR | `TopBar(title, actions)`; geri simgesi kendiliğinden gelir | sekme ekranlarında geri simgesi yoktur |
| CMP-INPUT | `AppInput(label, controller, hint, helper, maxLength, error, obscure, enabled, keyboardType, textInputAction, inputFormatters, maxLines, onChanged, onSubmitted)` | `maxLength` verilince sayaç görünür ve fazlası yazılamaz; `obscure` verilince göz simgesi |
| CMP-SELECT | `AppSelect<T>(label, options, value, onChanged, enabled, error, sheetTitle)` | seçenek: `SelectOption(value, label, indent)`; `indent` alt kategori girintisi (`space.xl`) |
| CMP-SEGMENT | `AppSegment<T>(options, value, onChanged, enabled)` | dar ekranda metin sığmazsa küçülür, kesilmez; pasif görünüş %40 opaklık |
| CMP-OPTION-LIST | `OptionList<T>(title, options, value, onChanged)` | seçenek: `ListOption(value, label, description, enabled)`; pasif seçenek `color.text-secondary` |
| CMP-AVATAR | `AppAvatar(name, photo, size)` | `photo`: `Future<Uint8List?>?`; yüklenirken ve hata olursa baş harfler. Baş harfler ad ve soyadın ilk harfleridir (en çok iki) |
| CMP-SHEET | `showAppSheet<T>(context, builder, scrollable)`; `confirmAction(context, question, confirmLabel, detail)` → `Future<bool>` | `confirmAction` UX-006 onayıdır; klavye açılınca pencere yukarı kayar; en çok ekranın %90'ı kadar yükselir. Kendi listesini kaydıran içerik `scrollable: false` verir |
| CMP-MESSAGE | `showMessage(context, text)`; `showError(context, AppException)` | `showError` UX-007 metinlerini kullanır |
| UX-001 | `LoadingView()`, `EmptyView(icon, text, actionLabel, onAction)`, `ErrorView(error, onRetry)` | `ErrorView` metni UX-007'den, simgesi `error_outline` |
| UX-008 | `PagedList<T>(load, idOf, itemBuilder, empty, header, pageSize)`; `ReloadOnReturn` | `load(int offset)` sayfa döner; sayfa boyutundan az satır gelince son sayfadır; sona 300 birim kala sonraki sayfa yüklenir; `idOf(T)` satırın kimliğini verir ve aynı kimlik iki kez gösterilmez. `pageSize` verilmezse 20'dir. `header` her durumda görünür. Ekran listeyi `GlobalKey<PagedListState<T>>` üzerinden `reload()` ile yeniler. `ReloadOnReturn` ekran geçişlerini `app.dart`'a eklenen `screenObserver` ile izler; alttan açılan pencere ekran sayılmaz |

**Uygulama simgesi:** `color.surface` zemin üzerinde `color.grid` kareli çizgiler, ortada `color.primary` 700 "K". Uyarlanabilir simge (`mipmap-anydpi-v26`): arka plan kareli kâğıt, ön plan "K" (108 birimlik alanın ortadaki 66 birimine sığar). Android 7 için beş yoğunlukta (48, 72, 96, 144, 192 piksel) kare PNG. PNG'ler, uygulamanın yazı tipiyle çizen `frontend/tool/render_launcher_icon.dart` dosyasıyla üretilir (`flutter test tool/render_launcher_icon.dart`); üretilen dosyalar depoya girer, resim paketi eklenmez.

**Açılış görüntüsü** beyaz (`color.surface`) zemindir; karanlık kip ayarı olan telefonda da beyaz kalır (`values-night` aynı renkleri kullanır). Durum ve gezinme çubuklarının simgeleri koyudur.

## 6. Yetkilendirme

Bu promptta yetki kuralı yok.

## 7. Backend iletişimi

Bu promptta backend çağrısı yok. `AppAvatar` fotoğrafı kendisi indirmez; baytları çağıran ekran verir.

## 8. Kısıtlar

Uzunluk, kırpma ve yapıştırma P-00 Unicode kod noktası sözleşmesini kullanır. İstemcide `String.length` veya Flutter’ın grafem sayan hazır üst sınırı kullanılmaz.

- **Kullanılacak paketler:** P-01'dekiler; yeni paket yok. Yazı tipi ve simge için paket eklenmez.
- Bileşenler Supabase'i, servisleri ve `AppState`'i bilmez (ARCH-007); değerlerini kurucudan alır.
- Ekrandaki sabit metinler bu promptta ve P-00'da yazanlardır.

## 9. Kapsam dışı

- Ekranlar; onları ilgili promptlar yazar.
- Queensguard'ın tacı (P-19).
- Bildirim zili: düğme ve sayısı P-13'te eklenir.
- Koyu tema, tablet düzeni.

## 10. Çıktı

Ortak dosyalar `frontend/lib/widgets/` altında `paper_background.dart`, `page_scaffold.dart`, `margin_row.dart`, `list_item.dart`, `credit_circle.dart`, `primary_button.dart`, `secondary_button.dart`, `app_bottom_nav.dart`, `count_badge.dart`, `top_bar.dart`, `app_input.dart`, `app_select.dart`, `app_segment.dart`, `option_list.dart`, `app_avatar.dart`, `app_sheet.dart`, `app_message.dart`, `loading_view.dart`, `empty_view.dart`, `error_view.dart`, `paged_list.dart`, `reload_on_return.dart`, `format.dart`, `text_validation.dart` bulunur. Bileşen testleri `frontend/test/widgets/app_components_test.dart`, Unicode testleri `frontend/test/widgets/text_validation_test.dart` ve tarih testleri `frontend/test/widgets/format_test.dart`. `frontend/test/flutter_test_config.dart` bütün testlerde uygulamanın yazı tipini yükler.

- `lib/theme/` (4 dosya), `lib/widgets/` (bileşen başına bir dosya), `assets/fonts/`, `tool/render_launcher_icon.dart`, `android/app/src/main/res/` altında simge ve açılış renkleri
- `lib/app.dart`, `lib/screens/home/home_shell.dart` ve `pubspec.yaml` güncellenir

- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | `marginDate`: bugün 14.30 → "Bugün" ve "14.30"; dün → "Dün"; bu yılın 18 Aralık'ı → "18 Ara"; geçen yılın 18 Aralık'ı → "18 Ara 2025" | birim testi |
| 2 | Bugünün kenar notu `color.note`, diğerleri `color.text-secondary` rengindedir | widget testi |
| 3 | 1250 kredilik dairede sayı sığar; daire yana uzar, yüksekliği 38 kalır | widget testi |
| 4 | Yükleniyor durumundaki düğmeye ikinci dokunuş işlemi yeniden çağırmaz | widget testi |
| 5 | Rozet 0'da görünmez, 99'da "99", 100'de "99+" yazar | widget testi |
| 6 | 11 seçenekli seçim penceresinde "Ara" alanı vardır ve liste yazdıkça süzülür; uyan yoksa "Sonuç yok." yazar; 10 seçenekte alan yoktur | widget testi |
| 7 | 45 kayıtlı listede sona yaklaşınca 20, 20 ve 5 kayıt yüklenir; ikinci sayfa hata verirse ilk 20 satır kalır ve altta "Tekrar dene" çıkar | widget testi |
| 8 | [NFR-002] Yazı boyutu %130 iken bütün bileşenler 360 birim genişlikte taşmadan çizilir | widget testi |
| 9 | [NFR-002] Yalnız simgeden oluşan her düğmenin ekran okuyucu adı vardır | widget testi |
| 10 | "İĞÜŞÖÇ ığüşöç" metni uygulamanın yazı tipiyle doğru görünür; simge telefonda kareli zeminde mavi "K"dir | elle |
| 11 | 360 × 800 örnek ekranda standart içerik ve sabit düğme alanı P-00'daki `space.lg` boşluklarını, iki düğme arası `space.sm` boşluğu kullanır. İçerik kaydırılırken alttaki düğmeler aynı konumdadır. | widget testi |
| 12 | [NFR-002] 360 birim genişlikte yazı boyutu %130 iken alt menüdeki beş ad tek satırdır ve 64 birimlik çubuğun içinde kalır. | widget testi |
| 13 | Yenileme hata verirse listedeki satırlar kalır ve hata kısa mesajla gösterilir | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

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

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->

### 2026-12-26 — rev 7 (geri yazmadan sonra rev 8) — Claude Code / Claude Opus 5.6

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `frontend/lib/theme/`, `frontend/lib/widgets/`, `frontend/lib/app.dart`, `frontend/lib/screens/home/home_shell.dart`, `frontend/assets/fonts/`, `frontend/pubspec.yaml`, `frontend/tool/render_launcher_icon.dart`, `frontend/test/`, Android simge ve açılış kaynakları. Kullanılmayan iki `launch_background.xml` silindi; açılış zemini doğrudan renkten gelir.
- **Doğrulama:** analiz: temiz · test: 106/106 geçti · `flutter build apk --release` tamamlandı (45,6 MB) · paket kilidinin özeti değişmedi
- **Kabul kontrolü:** 13/13. Bileşenler, geçici bir deneme ekranıyla Android 15 öykünücüsünde 360 × 800 birimde ve %130 yazı boyutunda görüldü; deneme ekranı silindi. Uygulama Android 13 telefonda (Redmi, 360 birim genişlik) açıldı: alt menü adları %100 ve %130'da tek satır, geri tuşu ve dikey kilit doğru. Simgeyi telefonda proje sahibi onayladı.
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** Promptta olmayan görünüm ayrıntıları onaylı çizimlerden alındı (ne) → D-050. Listede yenileme hatasının sonucu yazmıyordu (ne) → D-049. Giriş alanında Flutter'ın eklediği 4 birimlik gizli pay ve klavye boşluğunun içeriğe ikinci kez bildirilmesi çalıştırma sırasında düzeltildi (nasıl). Satır yüksekliği yazı tipinin doğal değeri olan 1,3'tür (nasıl). Uygulama, alt ajan yerine ana oturumda yapıldı. Karanlık kipteki Android 15 öykünücüsünde sistemin gezinme düğmeleri, uygulama koyu simge istediği hâlde soluk görünüyor; neden Android tarafındadır.

### 2026-12-30 — rev 9 — elle değişiklik

- **Mod:** elle (günlük): P-09 çalıştırılırken yapılan değişiklik
- **Değişen dosyalar:** `frontend/lib/widgets/app_segment.dart`, `frontend/lib/theme/app_theme.dart`
- **Doğrulama:** `flutter analyze` temiz, `flutter test` 416/416. Pasif düğmelerin opaklığı ve seçilmemesi `app_components_test.dart`, menüdeki pasif seçeneğin rengi `listing_detail_screen_test.dart` ile denetlenir (D-085).
- **Kabul kontrolü:** etkilenmedi
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** yok
