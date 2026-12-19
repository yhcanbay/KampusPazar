---
name: pdd-init
description: Bir projede Prompt Driven Development (PDD) yapısını kurmak, doküman taslaklarını doldurmaya rehberlik etmek ve dokümanları onaylayıp (baseline) değişiklik kontrolüne almak için kullanılır. Yeni projenin başında, "PDD'yi kur", "dokümanları onayla" gibi isteklerde çalışır.
---

# PDD kurulum, taslak ve onay

Önce [`docs/PDD.md`](../../../docs/PDD.md)'yi okuyun. Kurallar oradadır, burada tekrar edilmez.

**Girdi** (Claude Code'da `$ARGUMENTS`): boş → kurulum ve durum özeti · `taslak [doküman]` → doldurma rehberliği · `onayla [doküman | hepsi]` → onay.

## 1. Kurulum

1. `docs/PDD.md` varsa **hiçbir dosyanın üzerine yazmayın.** Eksik olan şablon dosyalarını listeleyin ve yalnız onları, kullanıcı onaylarsa ekleyin.
2. Kit dosyaları yoksa kullanıcıdan PDD kitini proje köküne kopyalamasını isteyin (`docs/`, `.agents/skills/pdd-*`, `.claude/commands/pdd-*`, `AGENTS.pdd.md`). Şablonları kendiniz uydurmayın.
3. `docs/PDD.md` → frontmatter `proje` / `dil` alanlarını ve **7. Projeye özel ayarlar** bölümünü kullanıcıyla doldurun. Proje hakkında varsayım yapmayın; bilmediğinizi sorun:
   - Projenin adı ve tek cümlelik amacı
   - Proje türü: kullanıcı arayüzü var mı, kullanıcı girişi / rol var mı, kalıcı veri var mı? (Yanıt "yok" ise bkz. 4)
   - Dışarıdan gelen şartlar (ödev, müşteri, kurum): zorunlu ya da yasak teknoloji, teslim tarihi. Varsa metnini isteyin
   - Teknoloji yığını ve hedef platformlar
   - Kod klasörleri (`pdd-run` yalnız bunlara yazar)
   - Analiz ve test komutları
   - Wiki var mı?
   - Projenin sayı şartı var mı ("en az şu kadar ekran, tablo, rol…")? Varsa frontmatter `kontroller` altına `min_<ÖN EK>: <sayı>`; yoksa boş bırakın
   - Şablonların karşılamadığı bir alan var mı (ör. API sözleşmesi, komut satırı komutları, dış entegrasyonlar)? Varsa `docs/07-<ad>.md` olarak yeni doküman ve gerekiyorsa yeni kimlik ön eki (ör. `API-###`) önerin; onay gelirse **3. Kimlikler** tablosuna ve **4. Klasör yapısı**'na işleyin
4. **Projede karşılığı olmayan doküman** (ör. arayüzü olmayan projede `05`, girişi olmayan projede `06`) silinmez: frontmatter kalır, gövdesi başlık ve tek cümleye indirilir ("Bu projede kullanıcı arayüzü yoktur."). Diğerleri gibi onaylanır. Sonradan gerekirse `pdd-decide` ile doldurulur.
5. Kök `AGENTS.md` dosyasında PDD bölümü yoksa `AGENTS.pdd.md` içeriğini eklemeyi önerin (dosya yoksa oluşturun); `CLAUDE.md` yoksa içinde yalnız `@AGENTS.md` yazan bir dosya açın, varsa ve `AGENTS.md`'yi içe aktarmıyorsa bu satırı eklemeyi önerin. Var olan içeriği değiştirmeyin. README'ye dokunmayın.
6. `node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index` çalıştırın ve durumu raporlayın.

## 2. Taslak dönemi

`durum: taslak` dokümanlar kararsız ve serbestçe değişir; karar kaydı gerekmez, `rev` 0 kalır.

Önerilen sıra: `01` → `06` (roller ve yetki erkenden netleşmeli) → `04` → `02` → `05` → `03` → `modules/`.

Her doküman için:

1. Kullanıcıyla konuşun. Şablondaki bölümleri soru listesi gibi kullanın; boş bırakılan bölümleri tek tek sorun.
2. **Karar kullanıcınındır.** Önerinizi "öneri" diye sunun; kullanıcı kabul etmeden dokümana yazmayın.
3. Her atomik maddeye `PDD.md` → 3'teki biçimde kimlik verin. Sıradaki numarayı mevcut tanımlardan bulun; numara atlamak serbesttir, yeniden kullanmak yasaktır.
4. Ölçülemeyen ifadeleri ("hızlı", "kullanıcı dostu", "güvenli") somut davranışa ya da ölçüte çevirin; çeviremiyorsanız kullanıcıya sorun.
5. Kapsam dışı maddelerini özellikle sorun. Ajanların kendiliğinden eklediği özellikleri en çok bu bölüm engeller.
6. Şablon yer tutucularını (`<…>`, `…`, `YYYY-MM-DD`) ve kullanılmayan örnek satırları temizleyin.
7. Her dokümandan sonra lint çalıştırın; kırık kimlik ve çift tanım bırakmayın.

**Projede kod zaten varsa:** Dokümanları sıfırdan sormak yerine önce kodu okuyun ve gördüğünüz davranışı "kodda böyle, dokümana böyle yazayım mı?" diye madde madde onaylatın; kod kendiliğinden doğru kabul edilmez. Promptlar derlendikten sonra, kodu promptla zaten uyumlu olan modüller yeniden üretilmez; `pdd-run P-## günlük` ile kaydedilir.

## 3. Onay (baseline)

Onay, dokümanı değişiklik kontrolüne alır. Bundan sonra her değişiklik `pdd-decide` ile yapılır.

1. Ön koşullar — hepsi sağlanmadan onaylamayın, eksikleri listeleyin:
   - Lint'te o dokümana ait **Y** bulgusu yok; kırık kimlik yok.
   - Şablon yer tutucusu kalmamış (`grep -n "<[^!]\|…\|YYYY" <dosya>`).
   - Dokümanda "TBD", "sonra karar verilecek" gibi açık uç yok; varsa kullanıcı ya karar verir ya da madde "Kapsam dışı"na alınır.
   - `PDD.md`'deki sayım şartları (`kontroller`) karşılanıyor (hepsi onaylanırken).
2. Kullanıcıya onaylanacak dokümanları ve tanım sayılarını gösterin; açık onay bekleyin.
3. Her doküman: `durum: onayli`, `rev: 1`, `guncelleme: <bugün>`.
4. `--index` ile lint çalıştırın.
5. Rapor ve sonraki adım: "Promptları derlemek için `pdd-compile ilk`."

Onaylı bir dokümanı tekrar taslağa almak bir karardır: `pdd-decide` ile kaydedilir.
