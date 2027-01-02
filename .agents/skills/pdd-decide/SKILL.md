---
name: pdd-decide
description: Sohbette, prompt çalıştırmasında ya da kodda ortaya çıkan karar değişikliklerini PDD dokümanlarına işlemek için kullanılır. Kararları çıkarır, kullanıcıya onaylatır, docs/decisions altına karar kaydı yazar, onaylı dokümanları çelişkisiz günceller (rev +1) ve ardından etkilenen promptlar için pdd-compile'ı otomatik çalıştırır.
---

# Karar → doküman

Önce [`docs/PDD.md`](../../../docs/PDD.md)'yi okuyun.

**Girdi** (Claude Code'da `$ARGUMENTS`): boş → bu sohbet · karar metni → o karar · `kod` ya da `git <aralık>` → koddaki değişiklikler (varsayılan: commit edilmemiş değişiklikler) · `P-##` → o promptun çalıştırmasında çıkan bulgular ve sapmalar (`pdd-run` çağırır).

**Bu skill'in "sormadan" modu yoktur.** Karar kullanıcınındır; onaysız hiçbir karar yazılmaz. Kullanıcının `pdd-run` sırasında zaten karar verdiği madde yeniden sorulmaz.

## 1. Kaynakları topla

- **Sohbet:** Kullanıcının söyledikleri ve sizin önerileriniz. Kimin ne dediğini ayırın.
- **Kod (kod önce değiştiyse):** `git status`, `git diff [aralık]`. Davranış değiştiren her değişiklik için sorun: dokümanda karşılığı var mı?
- **Prompt çalıştırması:** `pdd-run`'ın bulgu listesi; ayrı oturumdaysa `docs/calisma-gunlugu.md`'de ilgili promptun son girişi → `Sapmalar ve düzeltmeler`.

## 2. Karar adaylarını çıkar ve sınıfla

Her aday için:

| Alan | İçerik |
|---|---|
| Karar | Tek cümle |
| Kim | kullanıcı · ajan önerisi (onaylanmadı) · ajan önerisi (kullanıcı kabul etti) · kodda var, kararı yok |
| Tür | yeni · mevcut tanımı değiştiriyor · önceki bir kararı geçersiz kılıyor (`D-###`) · zaten dokümanda (işlem yok) · uygulama ayrıntısı ("nasıl", doküman gerekmez) |
| Etki | Kimlikler (`grep -rn "FR-021\|<terim>" docs/`), dokümanlar ve bölümler |

Önceki kararları da tarayın (`grep -l "<kimlik>" docs/decisions/*.md`). Yeni karar eskisiyle çelişiyorsa bu bir "geçersiz kılma"dır.

**Uygulama ayrıntısı** ("nasıl" düzeyi: sınır, sıra, ölçü, küçük bug, padding) karar değildir ve dokümana yazılmaz. Davranışı etkiliyorsa ilgili promptun gövdesine yazılır (`PDD.md` → 2, kural 10); yalnız davranışı değiştirmeyen kod ayrıntısı (değişken adı gibi) yazılmaz. Ancak aynı ayrıntı birden fazla modülde tekrar ediyorsa bir `ARCH-###` kuralı adayıdır.

## 3. Kullanıcıya onaylat

En çok yedi maddelik bir liste gösterin ve bekleyin:

```
Bu sohbetten çıkardığım karar adayları:
1. [kullanıcı] Silmeden önce onay istenecek → FR-021 değişir (02 §MOD-ORDERS), SCR-014 (05)
2. [ajan önerisi, onaylanmadı] Raporlar PDF olarak dışa aktarılacak → yeni FR
3. [kodda var, kararı yok] Liste ekranı 20'şer kayıtla sayfalanıyor → yeni UX kuralı?
4. [uygulama ayrıntısı] Buton rengi düzeltildi → doküman gerekmez
Hangilerini kaydedeyim? Düzeltmek istediğin ifade var mı?
```

Kullanıcı bir maddeyi değiştirirse, kaydedilen metin kullanıcının son ifadesidir. Hedef doküman `durum: taslak` ise karar kaydı gerekmez: doğrudan düzenleyin ve bunu söyleyin (kullanıcı isterse yine de kaydedin).

## 4. Etki taraması

Onaylanan her karar için, değişen kavramın **bütün geçişlerini** arayın: kimlikler, eş anlamlılar, kod adları, tablo / alan / enum adları. Sonra her doküman için "etkileniyor mu?" sorun:

- `01` kapsam içi / kapsam dışı, iş akışları, sözlük
- `02` ilgili FR'lerin açıklaması, iş kuralları, kabul kriterleri
- `03` ARCH / NFR kuralları, teknoloji tablosu
- `04` varlıklar, alanlar, ilişkiler, bütünlük kuralları
- `05` ekran içeriği, durumlar, navigasyon, rol bazlı menü
- `06` roller, **yetki matrisi**, zorlama kuralları, test senaryoları
- varsa `07` ve sonrası ek dokümanlar
- `modules/` ilgili modülün bütün bölümleri

Tipik zincirler: rol değişikliği → `06` matrisi + `05` menüler + modül yetki tabloları + FR'lerin "Yetki" satırları. Alan değişikliği → `04` + ekran formları (`05`) + validasyon kuralları.

## 5. Yaz

Sıra önemlidir:

1. **Karar kaydı:** Numarayı `node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --siradaki karar` ile alın. `docs/decisions/D-###-<slug>.md`, şablon `docs/decisions/_SABLON-karar.md`. Bir karar = bir dosya; ayrılamayacak kadar bağlı değişiklikler tek karar olabilir.
2. **Geçersiz kılınan karar:** Eski kaydın `durum: yerine-gecti`, `yerine_gecen: D-###`; yenisinde `yerine_gectigi`. Eski kaydın gövdesine dokunmayın.
3. **Dokümanlar** — "gövde güncel, tarihçe ayrı" kuralı:
   - Metni, kararın baştan beri böyle olduğu gibi yazın. "Artık", "eskiden", "D-014 ile değişti" gibi ifadeler gövdeye girmez.
   - Mevcut üslup, tablo biçimi ve başlık yapısına uyun. Karar dışındaki satırlara dokunmayın.
   - Yeni madde → yeni kimlik. Kaldırılan madde silinmez; başlığına `(kaldırıldı: D-###)` eklenir ve gövdesi tek satıra indirilir.
   - Kimliğin anlamı tamamen değişiyorsa eskisini kaldırıp yeni kimlik verin; anlamı aynı kalıp ayrıntısı değişiyorsa kimlik korunur.
   - Frontmatter: her karar için `rev` +1 (aynı oturumdaki ikinci karar aynı dokümanı değiştiriyorsa bir daha +1), `son_karar`, `guncelleme`.
4. Karar kaydının `etkilenen_idler` ve `etkilenen_dokumanlar` (`yol: eski -> yeni`) alanlarını doldurun; `Etkiler → Dokümanlar` bölümüne bölüm bazında ne değiştiğini yazın.

## 6. Doğrula

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index
```

Dokümanlarda yeni **Y** bulgusu (çift kimlik, kırık kimlik, tutarsız rev) bırakmayın. Eski terimi tekrar arayın; kalan geçiş olmamalı ya da bilinçli olmalı.

## 7. Promptları güncelle (otomatik)

`.agents/skills/pdd-compile/SKILL.md` dosyasını okuyun ve **etkilenen** modunda, bu oturumda yazılan kararlarla uygulayın. Ayrıca onay istemeyin; kararlar zaten onaylandı.

**Kod önce değiştiyse** (girdi `kod` / `git`): Hangi promptların kodunun değişikliği zaten içerdiğini kullanıcıya sorun. "İçeriyor" denen promptlar için pdd-compile'a bunu iletin; o promptun `kod_rev`'i yeni rev'e çekilir ve `docs/calisma-gunlugu.md`'ye "elle yapılan değişiklikle uyumlu" girişi eklenir. Emin olunmayanlar bayat kalır.

**Girdi `P-##` ise:** Çalıştırılan promptun kodu düzeltilmiş ve testleri geçmiştir; bunu sormadan pdd-compile'a "kod zaten uyumlu" diye iletin. Soru yalnız daha önce çalıştırılmış öteki promptlar içindir.

## 8. Rapor

- Kararlar: kimlik, başlık, durum
- Dokümanlar: `yol: rev a → b`, değişen bölümler
- Promptlar: pdd-compile raporu (rev değişimleri, yeniden çalıştırılması gereken kod)
- Kaydedilmeyen adaylar ve nedeni; açık sorular
- Wiki varsa (`PDD.md` → 7): `wiki-ingest docs/decisions/D-###-….md` önerisi. Referans yönü yalnız wiki → docs'tur.

Commit yalnız kullanıcı isterse yapılır.
