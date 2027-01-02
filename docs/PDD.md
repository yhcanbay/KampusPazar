---
tur: sema
proje: "KampüsMentör"
dil: Türkçe
# İsteğe bağlı. Projenin "en az şu kadar" türünde bir şartı varsa altına
# min_<ÖN EK>: <sayı> satırı eklenir (ön ekler: 3. bölüm); lint sayımı denetler.
kontroller:
  min_DM: 15
  min_SCR: 15
---

# PDD Şeması

Bu dosya projenin Prompt Driven Development (PDD) kurallarıdır. Bütün `pdd-*` skill'leri işe bu dosyayı okuyarak başlar. Kurallar burada bir kez yazılır; skill'ler ve promptlar onları tekrar etmez.

Projeye özel ayarlar (ön ek listesi, sayım kontrolleri, teknoloji yığını) bu dosyada değiştirilir. Bölüm başlıkları değiştirilmez; skill'ler onlara güvenir.

## 1. Temel fikir

Yazılım, yapay zekâya verilen rastgele komutlarla değil, önceden yazılmış ve onaylanmış gereksinimler üzerinden geliştirilir. Üç katman vardır:

| Katman | Yer | Soru | Kim yazar |
|---|---|---|---|
| **Dokümanlar** | `docs/01…06`, `docs/modules/` | Ne yapılacak? | Kullanıcı karar verir, ajan yazar |
| **Kararlar** | `docs/decisions/` | Ne değişti, neden? | Kullanıcı karar verir, ajan kaydeder |
| **Promptlar** | `docs/prompts/` | Yapay zekâya tam olarak ne verildi, ne çıktı? | Ajan dokümanlardan derler |
| **Çalışma günlüğü** | `docs/calisma-gunlugu.md` | Hangi prompt ne zaman, hangi revizyonla çalıştırıldı? | Ajan yazar |

Kod promptlardan üretilir ve her zaman incelenir, test edilir.

**Dokümanlar ile promptların rolü farklıdır, değeri değil.** Dokümanlar kararların alındığı, tartışıldığı ve tek bir yerde tutulduğu çalışma katmanıdır. Promptlar ise yapay zekâya verilen, sistemi en ince ayrıntısına kadar anlatan **nihai ve eksiksiz şartnamedir.** Projeyi dışarıdan inceleyen biri (değerlendirici, yeni ekip üyesi) `docs/prompts/` klasörünü okuyarak sistemi tam olarak anlar; dokümanları ise "neden böyle" sorusu için okur.

## 2. Değişmez kurallar

1. **Karar kullanıcınındır.** Ajan karar önerebilir; kararı kullanıcı verir. Onaylanmamış öneri dokümana "kesin" olarak yazılmaz.
2. **Değişiklik yönü:** Bir karar önce dokümana, sonra prompta, en son koda yansır: `PDD.md` → onaylı dokümanlar → kararlar → promptlar → kod. Prompt ile doküman çelişirse prompt bayattır ve yeniden derlenir; ajan kendisi seçmez, çelişkiyi raporlar.
3. **Gövde güncel, tarihçe ayrı.** Doküman ve prompt gövdesi her zaman güncel hâli, sanki baştan beri biliniyormuş gibi anlatır. "Eskiden şöyleydi" notu gövdeye yazılmaz; tarihçe `docs/decisions/` ve `docs/calisma-gunlugu.md`'dedir. Prompt dosyasında tarihçe bölümü yoktur: prompt, uygulama hiç yazılmamış gibi okunan ama bütün ayrıntıları hazır olan şartnamedir ve yalnız frontmatter ile gövdeden oluşur.
4. **Prompt eksiksizdir ve kendine yeter.** Detay testi: iki farklı ajan aynı promptu ayrı ayrı uygulasa ekranlar görsel olarak, veriler alan alan, hatalar mesaj mesaj aynı çıkmalıdır. Bunun için prompt; alanların geçerli değerlerini ve enum'ları, ekranların bileşen bileşen yerleşimini, stil tokenlarını, bütün durumları ve kullanıcıya gösterilen **birebir metinleri** içerir. Dokümanda olmayan bir ayrıntı prompta uydurularak yazılmaz; önce dokümana karar olarak girer. Tek istisna, kodlarken öğrenilen uygulama ayrıntısıdır (kural 10).
   Prompt gövdesi uygulamak için gereken her bilgiyi **içerir**. "Bkz. 04-database-design.md" ya da "wiki/… kurallarına uy" gibi içerik yerine geçen dış referans yasaktır. Dokümanlara referans yalnız frontmatter'daki izlenebilirlik alanlarında bulunur. Promptlar arası referans (`onkosul`) serbesttir.
5. **Onaylı doküman yalnız kararla değişir.** `durum: onayli` bir doküman `pdd-decide` olmadan değiştirilmez. Her değişiklik bir karar kaydı açar ve dokümanın `rev`'ini bir artırır.
6. **Kod kendiliğinden yeniden üretilmez.** Prompt değişince ilgili kod "bayat" işaretlenir; ne zaman yeniden üretileceğine kullanıcı karar verir.
7. **Hiçbir şey silinmez.** Geçersiz karar `durum: yerine-gecti`, kullanılmayan prompt `durum: arsiv` olur.
8. **Hazır olmayan prompttan kod yazılmaz.** Onaylanmamış dokümandan derlenmiş, içinde şablon yer tutucusu kalmış, başka bir belgeye referans veren ya da önkoşulu hazır olmayan prompt için `pdd-kontrol.mjs --prompt P-##` "ENGEL" der; ajan durur. Derlenen veya gövdesi değişen prompt kullanıcı o revizyonu ayrıca okuyup onaylayıncaya kadar `taslak` kalır. Kaynak doküman onayı, prompt revizyonunun onayı yerine geçmez. `aktif` bir promptun gövdesi değiştiğinde değişen satırlar kullanıcıya gösterilir; kullanıcı onları onaylarsa revizyon onaylanmış sayılır ve prompt `aktif` kalır.
9. **Her prompt çalıştırması kaydedilir.** Hangi rev, hangi tarih, hangi ajan, hangi dosyalar, sonuç ne oldu: `docs/calisma-gunlugu.md`'de promptun bölümüne. Promptun revizyon satırları da oradadır; prompt dosyasına kayıt yazılmaz.
10. **Kodlarken öğrenilen geri yazılır.** Promptlar kod yazıldıkça olgunlaşır. Çalıştırma sırasında çıkan eksik ya da yanlış bilgi ve değişen karar, sonraki prompta geçilmeden dokümana ve prompta işlenir. Kodda uygulanan ve davranışı etkileyen uygulama ayrıntısı ("nasıl" düzeyi: sınır, sıra, zaman aşımı, ölçü, ekran okuyucu metni, yardımcı fonksiyon) karar gerektirmez, ama promptun gövdesine yazılır; yalnız davranışı değiştirmeyen kod ayrıntısı (değişken adı gibi) yazılmaz. Kararı kullanıcı verir (kural 1), gövde baştan beri öyleymiş gibi yazılır (kural 3); neyin ne zaman ve neden değiştiği karar kaydında ve çalışma günlüğünde kalır.

## 3. Kimlikler (ID)

Her atomik gereksinim bir kimlik taşır. Kimlik, gereksinim → karar → prompt → kod → test zincirinin bağlantı noktasıdır.

| Ön ek | Anlam | Tanımlandığı yer | Örnek |
|---|---|---|---|
| `FR-###` | İşlevsel gereksinim | `02-functional-requirements.md` | `FR-021` |
| `NFR-###` | İşlevsel olmayan gereksinim | `03-technical-architecture.md` | `NFR-004` |
| `ARCH-###` | Mimari kural, kodlama standardı | `03-technical-architecture.md` | `ARCH-007` |
| `DM-<AD>` | Veri varlığı (tablo / koleksiyon) | `04-database-design.md` | `DM-USERS` |
| `SCR-###` | Ekran | `05-ui-ux-guidelines.md` | `SCR-012` |
| `UX-###` | Arayüz kuralı | `05-ui-ux-guidelines.md` | `UX-003` |
| `CMP-<AD>` | Ortak arayüz bileşeni | `05-ui-ux-guidelines.md` | `CMP-BUTTON-PRIMARY` |
| `ROLE-<AD>` | Rol | `06-authentication-authorization.md` | `ROLE-ADMIN` |
| `SEC-###` | Güvenlik / yetki kuralı | `06-authentication-authorization.md` | `SEC-005` |
| `MOD-<AD>` | Modül | `docs/modules/<ad>.md` | `MOD-USER-MGMT` |
| `D-###` | Karar | `docs/decisions/` | `D-014` |
| `P-##` | Prompt | `docs/prompts/` | `P-03` |

**Tanım biçimi** (lint betiği bunları tanır):

- Başlık olarak: `### FR-021 — Kayıt silmeden önce onay`
- Ya da tablo satırının ilk hücresi olarak: `| SEC-005 | ... |`

Kimlik bir kez verilir, başka bir şeye yeniden verilmez. Kaldırılan gereksinim silinmez; başlığına `(kaldırıldı: D-###)` eklenir.

Projeye yeni ön ek gerekiyorsa (`API-###`, `TC-###` gibi) bu tabloya eklenir.

## 4. Klasör yapısı

```
docs/
├── PDD.md                          ← bu dosya
├── 00-index.md                     ← katalog (lint tarafından güncellenir)
├── RUNBOOK.md                      ← promptları pdd-run olmadan çalıştırma kılavuzu
├── 01-project-overview.md
├── 02-functional-requirements.md
├── 03-technical-architecture.md
├── 04-database-design.md
├── 05-ui-ux-guidelines.md
├── 06-authentication-authorization.md
├── modules/<modul-adi>.md
├── design/                         ← görsel tasarım kaynağı (05 buradan beslenir)
├── decisions/D-###-<slug>.md
├── prompts/P-##-<slug>.md
├── calisma-gunlugu.md              ← promptların revizyon satırları ve çalıştırma kayıtları
└── lint-report.md                  ← pdd-lint çıktısı
```

`_SABLON-` ile başlayan dosyalar şablondur; lint ve skill'ler onları yok sayar.

Şablonların karşılamadığı bir alan için `07-<ad>.md`, `08-<ad>.md` eklenebilir; betik numaralı her dosyayı doküman sayar. Projede karşılığı olmayan doküman silinmez, gövdesi bunu söyleyen tek cümleye indirilir.

## 5. Frontmatter

**Doküman** (`01…06`, `modules/`):

```yaml
tur: dokuman            # modül dokümanında: modul
durum: taslak           # taslak | onayli
rev: 0                  # onaydan sonra her kararla +1
son_karar: null         # bu dokümanı değiştiren en son karar (D-###)
guncelleme: YYYY-MM-DD
```

**Karar** (`decisions/`): `id, baslik, tarih, durum (kabul | yerine-gecti | reddedildi), karar_veren, kaynak, etkilenen_idler, etkilenen_dokumanlar, yerine_gectigi, yerine_gecen`.

**Prompt** (`prompts/`):

```yaml
id: P-03
baslik: Kullanıcı yönetimi
durum: aktif            # taslak | aktif | arsiv
rev: 1                  # gövde her değiştiğinde +1
kod_rev: 0              # kodun en son üretildiği rev; hiç üretilmediyse 0
son_karar: D-014        # derlemeye dahil edilen en son karar
kaynaklar:              # derlendiği dokümanlar ve o andaki rev'leri
  - docs/04-database-design.md@3
kapsar: [FR-021, SEC-005, DM-USERS, SCR-007]
onkosul: [P-00]
```

## 6. Yaşam döngüsü

```
1. KURULUM      pdd-init      yapı + PDD.md ayarları
2. TASLAK       sohbet        dokümanlar serbestçe yazılır (durum: taslak)
3. ONAY         pdd-init onayla   durum: onayli, rev: 1 (baseline)
4. DERLEME      pdd-compile   onaylı dokümanlardan kendine yeten promptlar
5. UYGULAMA     pdd-run       prompt → kod → test → bulguları geri yaz → günlük
6. DEĞİŞİKLİK   pdd-decide    karar → onay → karar kaydı → doküman (rev+1)
                   └─ otomatik → pdd-compile (etkilenen promptlar, rev+1, kod bayat)
7. KONTROL      pdd-lint      tutarlılık, kapsama, bayatlık raporu
```

**Beğenilmeyen çıktı** (5. adımda) için karar ağacı:

| Sorun | Yol |
|---|---|
| Çalıştırma sırasında çıkan eksik, yanlış ya da değişen karar | Kullanıcı karar verir → kod aynı çalıştırmada düzeltilir → `pdd-decide P-##` → `pdd-compile` (kod zaten uyumlu) |
| Gereksinim eksik ya da yanlış ("ne" sorunu) | `pdd-decide` → doküman → `pdd-compile` → `pdd-run` |
| Gereksinim vardı ama belirsiz yazılmıştı | `pdd-decide` (ifadeyi netleştir) → aynı yol |
| Gereksinim netti, ajan uymadı | Doküman doğru. Düzeltme çalıştırması ya da elle düzeltme; çalışma günlüğüne "sapma" olarak yaz |
| Küçük uygulama ayrıntısı ("nasıl" sorunu) | Kodu düzelt; davranışı etkiliyorsa promptun gövdesine yaz (kural 10) |
| Aynı hata birden fazla modülde | `ARCH-###` kuralı olarak `pdd-decide` → tüm promptlara yayılır |

## 7. Projeye özel ayarlar

- **Teknoloji yığını:** Flutter / Dart istemci, Android'e özel kod Java; Supabase (Postgres, Auth, Realtime, Storage, Edge Functions). Durum yönetimi `setState` ve `ChangeNotifier` ile, paketsizdir. Paketler: `supabase_flutter`, `shared_preferences`.
- **Hedef platformlar:** yalnız Android
- **Kod klasörleri:** `frontend/` (Flutter), `supabase/` (migration, Edge Function, veritabanı testleri), `tool/` (kurulum betiği). İç düzen `03` → 2'dedir. `pdd-run` bu klasörlere ve iki açık kök çıktıya yazar: P-01 için `.gitignore`, P-20 için `README.md`.
- **Test / analiz komutları:** `flutter analyze`, `flutter test`; veritabanı için `npx --yes supabase@2.122.1 test db` (pgTAP, yerel Supabase; Docker açık olmalı).
- **Wiki:** yok
- **Ek kurallar:**
  - Taslak dokümanların sonunda **Açık sorular** bölümü bulunur. Bir soru yanıtlanınca ilgili bölüme işlenir ve listeden çıkarılır. Listesi boşalmayan doküman onaylanmaz.
  - Sayı şartı: en az 15 tablo (`min_DM`) ve en az 15 ekran (`min_SCR`).
