---
id: P-04
baslik: Görev listesi ve görev oluşturma
durum: aktif
rev: 2
kod_rev: 2
son_karar: D-007
kaynaklar:
  - docs/02-functional-requirements.md@4
  - docs/04-database-design.md@3
  - docs/05-ui-ux-guidelines.md@3
  - docs/06-authentication-authorization.md@2
  - docs/modules/tasks.md@2
kapsar: [FR-010, FR-011, FR-012, DM-TASKS, SCR-005, SCR-006, SEC-010, SEC-011]
onkosul: [P-00, P-03]
cikti_dosyalari: [client/models/task, client/data/task_repository, client/state/task_list, client/screens/tasks/task_list, client/screens/tasks/task_create, client/widgets/task_card, backend/tasks/, test/tasks/]
---

# P-04 — Görev listesi ve görev oluşturma

<!--
ÖRNEK DOSYA. Hayali bir "ekip görev takibi" uygulamasından alınmıştır; amaç detay seviyesini göstermektir.
Bu dosya dokümanları hiç okumamış bir ajana verildiğinde ekranı, veriyi, metinleri ve yetkileri
tahmin etmeden üretebilmelidir. Dosya ve paket adları hayalidir; kendi promptunuzda projenizin
teknolojisini, gerçek dosya yollarını ve gerçek paket adlarını yazın. Tasarım tokenları ve CMP- bileşenleri P-00'da değerleriyle tanımlıdır.
-->

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Ekip üyelerinin kendilerine atanan görevleri listelediği ekranı (SCR-005) ve yöneticilerin yeni görev oluşturduğu ekranı (SCR-006) üret. Veri modeli, veri erişimi, liste durumu, iki ekran, backend yetki kontrolleri ve testler bu promptun işidir. P-00 kuralları ve P-03'teki oturum bilgisi `currentUser` (id, role, teamId) hazırdır.

## 2. Bağlam

Görevler bir ekibe aittir. Yönetici (`manager`) ekibine görev açar ve bir üyeye atar; üye (`member`) yalnız kendisine atanan görevleri görür. Görüntüleyici (`viewer`) ekibin bütün görevlerini görür ama değiştiremez. Liste, alt menüdeki "Görevler" sekmesinden açılır; görev detayı (SCR-007) P-05'in işidir, bu promptta yalnız oraya yönlendirme yapılır.

## 3. Veri modeli

### DM-TASKS — `tasks`

| Alan | Tür | Zorunlu | Geçerli değerler / validasyon | Varsayılan | Örnek |
|---|---|---|---|---|---|
| `id` | string | ✓ | Backend'in ürettiği otomatik kimlik | — | |
| `teamId` | string | ✓ | Oluşturan yöneticinin ekibi; istemci başka değer yazamaz | — | |
| `title` | string | ✓ | Kırpıldıktan sonra 3–80 karakter | — | `Fatura raporunu hazırla` |
| `description` | string | — | En çok 1000 karakter; boşsa alan yazılmaz | — | |
| `assigneeId` | string | ✓ | Aynı ekipte, `active` durumda bir kullanıcının kimliği | — | |
| `priority` | enum | ✓ | `low` \| `normal` \| `high` | `normal` | |
| `status` | enum | ✓ | `open` \| `in_progress` \| `done` | `open` | |
| `dueDate` | timestamp | — | Bugün ya da sonrası (cihazın yerel günü, 00:00) | — | |
| `createdBy` | string | ✓ | Oluşturan kullanıcının kimliği; istemci başka değer yazamaz | — | |
| `createdAt` | timestamp | ✓ | Sunucu zamanı; istemci yazamaz | sunucu | |
| `updatedAt` | timestamp | ✓ | Her yazımda sunucu zamanı | sunucu | |

- **Enum anlamları:** `priority` → listede renkli etiket (bkz. 5). `status` geçişleri: `open → in_progress → done`; geri dönüş yok. Bu promptta yalnız `open` ile oluşturma yapılır; geçişler P-05'in işidir.
- **İlişkiler:** `assigneeId` → `users.id` (çok-bir). Kullanıcı pasife alınırsa görevleri silinmez.
- **İndeks:** `teamId` + `assigneeId` + `dueDate` artan (bileşik).

## 4. İş kuralları

1. **[FR-010]** Üye yalnız `assigneeId` değeri kendi kimliği olan görevleri görür; yönetici ve görüntüleyici ekibin bütün görevlerini görür. Örnek: üye Ali, 12 görevlik ekipte kendisine atanan 3 görevi görür.
2. **[FR-011]** Liste sıralaması: önce `status != done` olanlar, kendi içinde `dueDate` artan (tarihi olmayanlar en sonda); sonra `done` olanlar `updatedAt` azalan. Sayfalama 20'şer, listenin sonuna gelince sıradaki 20 yüklenir.
3. **[FR-011]** Filtre çipleri: "Tümü", "Açık", "Devam ediyor", "Tamamlandı". Varsayılan "Tümü". Seçim ekrandan çıkınca sıfırlanır.
4. **[FR-012]** Yalnız yönetici görev oluşturabilir. Oluşturulan görev `status: open`, `createdBy: kendi kimliği`.
5. **[FR-012]** `dueDate` geçmiş bir gün olamaz. Örnek: bugün 10.03 ise 09.03 seçilemez, 10.03 seçilebilir.

## 5. Ekranlar

### SCR-005 — Görev listesi

- **Rota:** `/tasks` · **Erişim:** `manager`, `member`, `viewer` · **Giriş:** alt menü "Görevler" sekmesi (2. sekme)

**Yerleşim:**

| # | Bölge | Bileşen | İçerik / veri | Stil | Davranış |
|---|---|---|---|---|---|
| 1 | Üst çubuk | CMP-APPBAR | "Görevler" | `color.surface`, `text.title` | — |
| 2 | Filtre satırı | 4 × CMP-CHIP | "Tümü" · "Açık" · "Devam ediyor" · "Tamamlandı" | yatay kaydırılabilir, sol/sağ `space.md`, çipler arası `space.sm`; seçili çip `color.primary` zemin + `color.on-primary` metin | dokununca liste o duruma göre filtrelenir, liste başa kayar |
| 3 | Liste | CMP-TASK-CARD (her görev için) | Sol: öncelik şeridi (4 dp genişlik, tam yükseklik). Üst satır: `title` (`text.body-strong`, tek satır, sonu "…"). Alt satır: son tarih `GG.AA.YYYY` (`text.caption`, `color.on-surface-muted`) + sağda durum etiketi | kart yüksekliği 72, kartlar arası `space.sm`, kenar `space.md`, köşe `radius.md` | dokununca `/tasks/{id}` (SCR-007); aşağı çekince yenile |
| 4 | Sağ alt | CMP-FAB | `+` ikonu | `color.primary`, alttan ve sağdan `space.lg` | **yalnız `manager` görür**; dokununca `/tasks/new` |

- Öncelik şeridi rengi: `high` → `color.error`, `normal` → `color.primary`, `low` → `color.outline`.
- Durum etiketi metni: `open` → "Açık", `in_progress` → "Devam ediyor", `done` → "Tamamlandı". `done` olan kartta başlık üstü çizili ve `color.on-surface-muted`.
- Son tarih geçmiş ve `status != done` ise tarih metni `color.error` ve önüne "Gecikti · " eklenir.

**Durumlar:**

| Durum | Görünüm | Metin |
|---|---|---|
| Yükleniyor (ilk) | 6 adet iskelet kart, aynı ölçülerde, yanıp sönen | — |
| Yükleniyor (sonraki sayfa) | Liste sonunda 24 dp spinner | — |
| Boş (hiç görev yok) | Ortada `task_alt` ikonu (64 dp, `color.outline`) + metin; `manager` için altında CMP-BUTTON-PRIMARY "Görev oluştur" | "Henüz görev yok." |
| Boş (filtre sonucu) | Aynı ikon + metin, buton yok | "Bu filtrede görev yok." |
| Hata | Ortada `error_outline` ikonu + metin + CMP-BUTTON-SECONDARY "Tekrar dene" | "Görevler yüklenemedi. Bağlantını kontrol edip tekrar dene." |

### SCR-006 — Görev oluştur

- **Rota:** `/tasks/new` · **Erişim:** yalnız `manager`; diğer roller bu rotaya gelirse SCR-005'e yönlendirilir ve snackbar "Bu işlem için yetkin yok." gösterilir.

**Yerleşim:**

| # | Bölge | Bileşen | İçerik / veri | Stil | Davranış |
|---|---|---|---|---|---|
| 1 | Üst çubuk | CMP-APPBAR | Solda geri oku, "Yeni görev" | | geri: form doluysa onay diyaloğu (aşağıda) |
| 2 | Form | CMP-TEXT-FIELD | Etiket "Başlık", sayaç "x/80" | dikey aralık `space.md` | |
| 3 | | CMP-TEXT-FIELD (çok satırlı, 4 satır) | Etiket "Açıklama (isteğe bağlı)", sayaç "x/1000" | | |
| 4 | | CMP-DROPDOWN | Etiket "Atanan kişi"; seçenekler: ekipteki `active` kullanıcılar, `fullName` alfabetik | | |
| 5 | | CMP-SEGMENTED (3 parça) | "Düşük" · "Normal" · "Yüksek"; varsayılan "Normal" | | |
| 6 | | CMP-DATE-FIELD | Etiket "Son tarih (isteğe bağlı)"; biçim `GG.AA.YYYY`; sağda temizle ikonu | | tarih seçicide bugünden önceki günler pasif |
| 7 | Alt | CMP-BUTTON-PRIMARY | "Oluştur" | tam genişlik, alttan `space.lg`, klavye açılınca klavyenin üstünde | form geçersizken pasif |

**Etkileşimler:**

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| "Oluştur" | form geçerli | buton yükleniyor durumuna geçer; görev backend'e kaydedilir | SCR-005'e dön, snackbar "Görev oluşturuldu." | snackbar "Görev oluşturulamadı. Tekrar dene."; form korunur, buton normale döner |
| Geri | formda en az bir alan dolu | diyalog: başlık "Vazgeçilsin mi?", metin "Girdiğin bilgiler kaybolacak.", butonlar "Devam et" · "Vazgeç" | "Vazgeç" → SCR-005 | — |

**Form validasyonu:**

| Alan | Kural | Mesaj | Ne zaman |
|---|---|---|---|
| Başlık | boş | "Başlık gerekli." | odak kaybında ve gönderimde |
| Başlık | 3 karakterden kısa | "Başlık en az 3 karakter olmalı." | odak kaybında |
| Açıklama | 1000 karakteri aşamaz | — (sayaç 1000'de durur) | yazarken |
| Atanan kişi | seçilmedi | "Bir kişi seç." | gönderimde |

**Duyarlılık:** 600 dp ve üstünde form en çok 560 dp genişlikte ve ortalı.

## 6. Yetkilendirme

| İşlem | `manager` | `member` | `viewer` |
|---|---|---|---|
| Listele | ekibin tümü | yalnız kendine atanan | ekibin tümü |
| Oluştur | ✓ | ✗ | ✗ |

- **İstemci:** FAB ve boş durumdaki "Görev oluştur" butonu yalnız `manager` için çizilir. `/tasks/new` rotası yetki kontrolü yapar (SCR-006 erişim kuralı).
- **Backend, zorunlu [SEC-010, SEC-011]:**
  - Listeleme: istek sahibinin `teamId` değeri görevin `teamId` değeriyle aynı olmalı **ve** (`role` `manager` ya da `viewer` olmalı **veya** görevin `assigneeId` değeri istek sahibinin kimliği olmalı). Üye başka birinin görevini isterse istek reddedilir.
  - Oluşturma: `role` `manager` olmalı, görev aynı ekipte olmalı, `createdBy` istek sahibinin kimliği, `status` `open`, `title` 3–80 karakter, `priority` `low` / `normal` / `high` olmalı; `createdAt` sunucuda atanır.
  - Güncelleme ve silme: bu promptta yazılmaz (P-05); varsayılan red.
- **Yetkisiz deneme:** backend "yetkisiz" hatası döndürürse snackbar "Bu işlem için yetkin yok."

## 7. Backend iletişimi

| İşlem | Sorgu | Sıralama · sayfalama | Hata eşlemesi |
|---|---|---|---|
| Liste (member) | `tasks`: `teamId` kendi ekibi, `assigneeId` kendi kimliği [+ `status` filtresi] | FR-011 sırası, 20'şer; sonraki sayfa son görevden sonrasını ister | ağ yok / zaman aşımı → hata durumu · yetkisiz → snackbar |
| Liste (manager, viewer) | `tasks`: `teamId` kendi ekibi [+ `status` filtresi] | aynı | aynı |
| Oluştur | `tasks`'a tek kayıt ekleme | — | herhangi bir hata → "Görev oluşturulamadı. Tekrar dene." |

Liste gerçek zamanlı dinlenmez; ekrana girişte, filtre değişiminde ve aşağı çekince yeniden yüklenir.

## 8. Kısıtlar

- P-00'daki katman kuralına uy: ekranlar veri erişimini (`task_repository`) doğrudan çağırmaz, liste durumu (`task_list`) üzerinden çalışır (ARCH-001).
- **Kullanılacak paketler:** `tarih-bicimi` (P-01'de eklendi) — son tarihi `GG.AA.YYYY` biçiminde göstermek için. Burada ya da P-00'da yazmayan paket eklenmez; gerekiyorsa durulup sorulur.
- `client/core/` ve P-03 dosyalarını değiştirme.

## 9. Kapsam dışı

- Görev detayı, durum değiştirme, düzenleme, silme → P-05
- Görev bildirimleri → P-08
- Arama → P-09

## 10. Çıktı

- `client/models/task` (alanlar, enum'lar, backend verisine dönüşüm)
- `client/data/task_repository`
- `client/state/task_list` (filtre + sayfalama durumu)
- `client/screens/tasks/task_list`, `client/screens/tasks/task_create`, `client/widgets/task_card`
- `backend/tasks/` (listeleme, oluşturma, yetki kontrolleri, indeks)
- `test/tasks/` altında birim, ekran ve backend yetki testleri
- Bitince: statik analiz ve test sonuçlarını, varsayımlarını ve uygulayamadığın maddeleri raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | `member` girişli, ekipte 12 görev, 3'ü ona atanmış → listede 3 kart | ekran testi |
| 2 | `member` ekipteki bütün görevleri backend'den doğrudan ister → reddedilir | backend yetki testi |
| 3 | `viewer` görev oluşturmaya çalışır (istemciyi atlayarak) → reddedilir | backend yetki testi |
| 4 | Son tarihi dün olan açık görev → tarih kırmızı, "Gecikti · " önekli | ekran testi |
| 5 | Başlık "ab" iken odak kaybı → "Başlık en az 3 karakter olmalı." | ekran testi |
| 6 | Ağ yokken liste açılır → hata durumu metni ve "Tekrar dene" | ekran testi (sahte repository) |
| 7 | 45 görev → ilk açılışta 20, kaydırdıkça 40, 45 | birim testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2027-01-12 | — | İlk derleme |
| 2 | 2027-01-15 | D-007 | Geciken görevler için kırmızı tarih ve "Gecikti · " öneki eklendi (Ekranlar, Kabul kontrolü #4) |

## Çalıştırma günlüğü

### 2027-01-13 — rev 1 — Claude Code

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `client/models/task`, `client/data/task_repository`, `client/state/task_list`, `client/screens/tasks/*`, `client/widgets/task_card`, `backend/tasks/*`, `test/tasks/*`
- **Doğrulama:** analiz temiz · test 14/14 · yetki testleri 6/6
- **Kabul kontrolü:** 6/6
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** Geciken görevler listede fark edilmiyordu. Sınıf: "ne" (gereksinim eksikti) → D-007 ile FR-011'e eklendi, prompt rev 2'ye derlendi.

### 2027-01-15 — rev 2 — Claude Code

- **Mod:** yeniden üretim
- **Değişen dosyalar:** `client/widgets/task_card`, `test/tasks/task_card_test`
- **Doğrulama:** analiz temiz · test 16/16
- **Kabul kontrolü:** 7/7
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** —
