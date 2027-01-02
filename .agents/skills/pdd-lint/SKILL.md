---
name: pdd-lint
description: PDD dokümanları, kararlar, promptlar ve kod arasındaki tutarlılığın periyodik kontrolü için kullanılır — bayat promptlar, bayat kod, kendine yetmeyen promptlar, kapsanmayan gereksinimler, kırık kimlikler, doküman içi ve dokümanlar arası çelişkiler, proje sayım şartları. Bulguları docs/lint-report.md'ye yazar; içeriği kendiliğinden düzeltmez.
---

# PDD LINT

Önce [`docs/PDD.md`](../../../docs/PDD.md)'yi okuyun. Önerilen sıklık: haftalık, her `pdd-decide` serisinden sonra ve teslimden önce.

**Mod** (Claude Code'da `$ARGUMENTS`): varsayılan **yalnız rapor** · `düzelt` → yalnız mekanik bulgular düzeltilir (indeks, `kaynak-ilerledi` için `kaynaklar` rev'leri, frontmatter biçimi). İçerik, çelişki ve bayat prompt hiçbir modda kendiliğinden düzeltilmez; öneri yazılır, kararı kullanıcı verir.

## 1. Mekanik denetim

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index
```

Betik şunları raporlar: çift kimlik, kırık kimlik ve bağlantı, eksik / geçersiz frontmatter, karar–doküman rev tutarsızlığı, tek yönlü geçersiz kılma, **bayat prompt** (kapsadığı kimlikleri değiştiren karar ya da kararsız rev artışı), **bayat kod** (`kod_rev` < `rev`), **kendine yetmeyen prompt** (gövdede başka bir belgeye referans), aktif promptta şablon yer tutucusu, onaylanmamış kaynaktan derlenmiş aktif prompt (bu üçü **Y**'dir ve `--prompt` denetiminde kod yazmayı engeller), önkoşul döngüsü, kapsanmayan FR / SEC / DM / SCR, `PDD.md` sayım şartları, git'te rev artırılmadan değişmiş onaylı doküman. `00-index.md` bloklarını yeniden üretir. `--json` makine çıktısı verir.

Node yoksa aynı kontrolleri `grep` ile yapın; en azından bayat prompt, kendine yeterlilik ve kapsama kontrollerini atlamayın.

## 2. Anlamsal kontroller (ajan)

1. **İçerik kayması:** Betik, promptun bayat olduğunu rev ve kararlardan anlar; prompt ile dokümanın **içerik olarak** ayrılıp ayrılmadığını bilemez. Her aktif prompt için `kapsar`'daki kimliklerden örnekleyin: promptta yazan değer (alan türü, sınır, rol izni, hata mesajı) dokümandakiyle aynı mı?
2. **Kendine yeterlilik:** Betik yalnız açık referansı yakalar. Gövdeyi okuyun: `kapsar`'daki bir kimliğin içeriği eksik mi? "İlgili kurallara uy" gibi içi boş ifade var mı? (`pdd-compile` → 4'teki kontrol listesi.)
3. **Dokümanlar arası çelişki:** Özellikle `02` FR "Yetki" satırları ↔ `06` matris ↔ modül yetki tabloları; `04` alanlar ↔ `05` form alanları ↔ modül veri tabloları; `01` kapsam dışı ↔ `02` gereksinimler. Çelişkiyi raporlayın; hangisinin doğru olduğuna kullanıcı karar verir (`pdd-decide`).
4. **Kod ↔ prompt (örnekleme):** `kod_rev == rev` olan promptlardan birkaçını seçin; kabul kontrolündeki kritik maddeleri kodda arayın. **Backend yetki zorlaması** (`SEC-…`) her zaman kontrol edilir: güvenlik kuralları / sunucu kontrolleri matristeki rolleri gerçekten uyguluyor mu?
5. **Kararsız değişiklik:** Kodda, dokümanda karşılığı olmayan davranış var mı (`git log` son değişiklikler)? Varsa `pdd-decide kod` önerin.
6. **Açık uçlar:** Onaylı dokümanlarda "TBD", "sonra", "belki" gibi ifadeler.
7. **Öneriler:** Bölünmesi gereken büyük promptlar, birleştirilebilecek küçük promptlar, ARCH kuralına dönüşmesi gereken tekrarlayan sapmalar (`docs/calisma-gunlugu.md`'deki "Sapmalar").

## 3. Rapor: `docs/lint-report.md`

Dosyayı her çalıştırmada baştan yazın:

```markdown
---
tur: rapor
guncelleme: YYYY-MM-DD
---

# PDD Sağlık Raporu — YYYY-MM-DD

> N doküman · N prompt · N karar · Y:x O:y D:z · en kritik üç bulgu tek cümlede.

## Özet
| Kategori | Y | O | D |
|---|---|---|---|

## Bulgular
### Y1 — <kategori>: <kısa başlık>
- Etkilenen: `docs/…`, `<kod dosyası>`
- Bulgu: …
- Öneri: <hangi skill, hangi girdiyle> (ör. `pdd-compile P-05`, `pdd-decide`, `pdd-run P-03`)

## Çalıştırma sırası önerisi
Bayat promptlar ve kodlar için önkoşul sırasına göre komut listesi.
```

Öncelik: yanlış kod üretilmesine ya da güvenlik açığına yol açabilecek bulgu **Y**, izlenebilirliği bozan **O**, kozmetik **D**.

## 4. Kapanış

Kullanıcıya: kategori başına bulgu sayısı, en kritik üç bulgu ve önerilen sonraki adım. `düzelt` modunda yapılan her düzeltmeyi rapora yazın ve betiği tekrar çalıştırın.
