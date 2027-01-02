# PDD Kiti

Prompt Driven Development (PDD) için yeniden kullanılabilir doküman şablonları, beş skill ve bir denetim betiği. Herhangi bir projenin köküne kopyalanır ve `/pdd-init` ile başlatılır. Teknolojiden ve proje türünden bağımsızdır; projeye özel her bilgi kurulumda sorulur, kitte hazır gelmez.

## Fikir

Yazılım, yapay zekâya verilen rastgele komutlarla değil, önceden yazılmış ve onaylanmış gereksinimler üzerinden geliştirilir.

| Katman | Yer | Soru |
|---|---|---|
| Dokümanlar | `docs/01…06`, `docs/modules/` | Ne yapılacak? |
| Kararlar | `docs/decisions/` | Ne değişti, neden, kim karar verdi? |
| Promptlar | `docs/prompts/` | Yapay zekâya tam olarak ne verildi, ne çıktı? |
| Kod | Projenin kod klasörleri | Promptlardan üretilir, incelenir, test edilir |

Üç ilke sistemi ayakta tutar:

1. **Karar kullanıcınındır.** Ajan önerir; onaylanmamış öneri dokümana girmez.
2. **Gövde güncel, tarihçe ayrı.** Doküman ve prompt her zaman güncel hâli anlatır. Tarihçe karar kayıtlarında ve `docs/calisma-gunlugu.md`'dedir; prompt dosyasında tarihçe bölümü yoktur. Kodlarken öğrenilen uygulama ayrıntısı promptun gövdesine yazılır.
3. **Prompt nihai şartnamedir.** Dokümanlar kararların alındığı çalışma katmanıdır; prompt ise yapay zekâya verilen, sistemi en ince ayrıntısına kadar anlatan metindir: alanların geçerli değerleri, enum'lar, ekranların bileşen bileşen yerleşimi, renk / ölçü tokenları, bütün durumlar ve kullanıcıya gösterilen birebir metinler. Detay testi: iki farklı ajan aynı promptla aynı ekranı ve aynı davranışı üretmelidir. Dokümanlara referans yalnız izlenebilirlik için frontmatter'dadır.

Hedeflenen detay seviyesini görmek için: [`ornekler/P-04-gorev-listesi.md`](../ornekler/P-04-gorev-listesi.md).

## Kurulum

1. Proje köküne kopyalayın: `docs/`, `.agents/skills/pdd-*`, `.claude/commands/pdd-*`, `AGENTS.pdd.md`. (`ornekler/` yalnız referans içindir.)
   Projenin kendi `README.md`, `AGENTS.md` ve `CLAUDE.md` dosyalarının üzerine yazmayın; gerekeni `/pdd-init` ekler.
   Projede zaten `docs/` varsa önce çakışan dosya adlarına bakın.
2. Claude Code'da `/pdd-init` çalıştırın (başka ajanlarda: "`.agents/skills/pdd-init/SKILL.md` dosyasını oku ve uygula"). Projenin türünü, şartlarını ve teknolojisini soracak; `AGENTS.pdd.md` içeriğini kök `AGENTS.md` dosyanıza eklemeyi önerecek (yoksa `AGENTS.md` ve `CLAUDE.md` oluşturur).
3. Node 18+ gerekir (yalnız denetim betiği için; bağımlılık yok).

## Akış

```
/pdd-init                    kurulum + PDD.md ayarları
   │
   ▼
sohbet + /pdd-init taslak    dokümanları doldur (taslak: serbest değişir)
   │
   ▼
/pdd-init onayla hepsi       baseline: durum onayli, rev 1
   │
   ▼
/pdd-compile ilk             prompt planı → onay → kendine yeten promptlar
   │
   ▼
/pdd-run P-01, P-02 …        kod → doğrulama → ayrıntıları gövdeye yaz → çalışma günlüğü
   │
   │   beğenmediğin bir şey var ya da fikrin değişti
   ▼
/pdd-decide                  kararları çıkar → onayla → D-### kaydı → doküman rev+1
   └─► (otomatik) pdd-compile etkilenen → prompt rev+1, kod "bayat" işaretlenir
   │
   ▼
/pdd-run P-##                bayat kodu yeniden üret

/pdd-lint                    her zaman: tutarlılık, kapsama, bayatlık raporu
```

### Beğenilmeyen çıktı

| Sorun | Yol |
|---|---|
| Gereksinim eksik, yanlış ya da belirsiz ("ne") | `/pdd-decide` → (otomatik derleme) → `/pdd-run P-##` |
| Prompt netti, ajan uymadı | `/pdd-run P-## düzeltme <ne>` |
| Küçük uygulama ayrıntısı ("nasıl") | Kodu düzelt; davranışı etkiliyorsa promptun gövdesine yaz |
| Aynı hata birden fazla modülde | `/pdd-decide` ile `ARCH-###` kuralı |
| Kodu önce değiştirdim | `/pdd-decide kod` → karar + doküman + prompt; kod zaten uyumluysa bayat sayılmaz |

## Komutlar

| Komut | Girdi |
|---|---|
| `/pdd-init` | boş · `taslak <doküman>` · `onayla <doküman \| hepsi>` |
| `/pdd-decide` | boş (bu sohbet) · `<karar metni>` · `kod` · `git <aralık>` · `P-##` |
| `/pdd-compile` | `bayat` (varsayılan) · `ilk` · `etkilenen D-###…` · `P-##` |
| `/pdd-run` | `P-##` · `P-## düzeltme <ne>` · `P-## günlük` |
| `/pdd-lint` | boş (yalnız rapor) · `düzelt` |

Komutlar `.agents/skills/` altındaki skill'leri okutan ince sarmalayıcılardır; içerik yalnız skill'lerde tutulur. Codex, Gemini CLI, Cursor gibi ajanlarda: "`.agents/skills/pdd-<ad>/SKILL.md` dosyasını oku ve uygula. Girdi: …".

Denetim betiği tek başına da çalışır:

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs            # rapor
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index    # + 00-index.md
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --prompt P-03
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --siradaki karar
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --kati     # Y bulgusu varsa çıkış 1 (CI için)
```

## Dosyalar

```
docs/
├── PDD.md                               şema: kurallar, kimlikler, frontmatter, ayarlar
├── 00-index.md                          katalog (betik üretir)
├── 01-project-overview.md               neden, kim, kapsam, kapsam dışı
├── 02-functional-requirements.md        FR-### + kabul kriterleri
├── 03-technical-architecture.md         yığın, ARCH-### kuralları, NFR-###
├── 04-database-design.md                DM-<AD> varlıklar, alanlar, ilişkiler
├── 05-ui-ux-guidelines.md               UX-### kurallar, SCR-### ekranlar, navigasyon
├── 06-authentication-authorization.md   ROLE-<AD>, SEC-### yetki matrisi, backend zorlaması
├── modules/_SABLON-modul.md
├── decisions/_SABLON-karar.md
├── calisma-gunlugu.md                   revizyon satırları ve çalıştırma kayıtları (ilk derlemede açılır)
└── prompts/
    ├── _SABLON-prompt.md
    └── P-00-temel.md                    bütün promptların önkoşulu
.agents/skills/
├── pdd-init/  pdd-decide/  pdd-compile/  pdd-run/
└── pdd-lint/scripts/pdd-kontrol.mjs
.claude/commands/pdd-*.md
AGENTS.pdd.md                            pdd-init'in kök AGENTS.md'ye eklediği bölüm
ornekler/P-04-gorev-listesi.md           dolu örnek prompt (projeye kopyalanmaz)
ornekler/calisma-gunlugu-ornegi.md       çalışma günlüğü örneği (projeye kopyalanmaz)
```

## Projeye uyarlama

- **Sayı şartları:** Projenin "en az şu kadar" türünde bir şartı varsa `docs/PDD.md` frontmatter'ı → `kontroller` altına `min_<ÖN EK>: <sayı>` yazılır; denetim betiği sayar. Şart yoksa boş kalır.
- **Proje türü:** Arayüzü, girişi ya da veri tabanı olmayan projede ilgili doküman silinmez; gövdesi "Bu projede … yoktur." cümlesine indirilir ve onaylanır.
- **Ek doküman:** API sözleşmesi, komut satırı komutları gibi alanlar için `docs/07-<ad>.md` eklenir.
- **Kodu olan proje:** Dokümanlar koddan öneri olarak çıkarılır ve onaylatılır; promptla uyumlu modüller `/pdd-run P-## günlük` ile kaydedilir, yeniden üretilmez.
- **Yeni kimlik türü:** `PDD.md` → 3'teki tabloya satır ekleyin (`` `API-###` `` ya da `` `EVT-<AD>` ``). Betik ön ekleri bu tablodan okur.
- **Doküman adları:** `01…06` adları değiştirilebilir; betik `NN-*.md` biçimindeki her dosyayı doküman sayar.
- **Wiki ile birlikte:** `PDD.md` → 7'de "Wiki: var" yazın. `pdd-decide` sonunda `wiki-ingest` önerir. Referans yönü yalnız wiki → docs'tur; dokümanlar wiki'ye dayanmaz.
- **İzinler:** Komutlar betiğe ve `git log/diff/status`'a önceden izin verir. `pdd-run`'ın çalıştırdığı analiz / test komutları ve dosya yazma için Claude Code ayrıca izin sorar.
