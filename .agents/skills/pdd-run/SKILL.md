---
name: pdd-run
description: Bir PDD promptunu (docs/prompts/P-##) çalıştırıp kodu üretmek, doğrulamak, kodlarken çıkan eksikleri ve uygulama ayrıntılarını dokümana ve prompta geri yazmak ve sonucu çalışma günlüğüne (docs/calisma-gunlugu.md) kaydetmek için kullanılır. Beğenilmeyen çıktıyı sınıflandırıp doğru yola (pdd-decide, düzeltme ya da elle düzeltme) yönlendirir.
---

# Prompt → kod → prompt

Önce [`docs/PDD.md`](../../../docs/PDD.md)'yi okuyun.

**Girdi** (Claude Code'da `$ARGUMENTS`): `P-##` → çalıştır · `P-## düzeltme <ne>` → aynı rev'in uymadığı noktaları düzelt · `P-## günlük` → elle yapılmış bir çalıştırmayı (başka bir araçta) yalnız kaydet.

## 1. Ön kontrol

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --prompt P-##
```

- Çıktı "ENGEL" diyorsa durun ve **kod yazmayın.** Nedenine göre yol önerin:
  - Bayat, başka bir belgeye referans veriyor ya da içinde şablon yer tutucusu kalmış → `pdd-compile P-##` (bilgi dokümanda da yoksa önce `pdd-decide`)
  - Onaylanmamış dokümandan derlenmiş → `pdd-init onayla <doküman>`, sonra `pdd-compile P-##`
  - Önkoşul prompt yok, aktif değil ya da hatalı → önce o prompt
- Önkoşul zincirini çıkarın (`onkosul`, özyinelemeli). Kod üreten bir önkoşul hiç çalıştırılmamışsa (`kod_rev: 0`) ya da kodu bayatsa kullanıcıyı uyarın ve önce onu çalıştırmayı önerin.

## 2. Bağlam kuralı

Uygulama yalnız şu bağlamla yapılır:

1. `P-00` ve önkoşul promptların `PROMPT:BASLANGIC … PROMPT:BITIS` blokları (sırasıyla)
2. Hedef promptun aynı bloğu
3. Depodaki mevcut kod

**Uygulama sırasında `docs/` altındaki dokümanları (numaralı dokümanlar, modules, decisions) okumayın.** Bu, promptun kendine yeterliliğinin testidir. Uygulamak için gereken bir bilgi promptta yoksa tahmin etmeyin; bulgu listesine yazın ve önerinizle birlikte kullanıcıya sorun. Yanıta bağlı olmayan işe devam edin.

**Bulgu listesi:** Çalıştırma boyunca promptun eksik, yanlış ya da belirsiz çıktığı ve kullanıcının fikrini değiştirdiği her noktayı tutun: ne eksikti, kullanıcı ne karar verdi, kodda ne yapıldı. Liste 6. adımda dokümana ve prompta işlenir.

**Ayrıntı listesi:** Kodda uygulanan ve davranışı etkileyen uygulama ayrıntısını ("nasıl" düzeyi: sınır, sıra, zaman aşımı, ölçü, ekran okuyucu metni, yardımcı fonksiyon, sorgu biçimi, test tekniği) ayrı tutun. Karar gerektirmez, ama 6. adımda ait olduğu promptun gövdesine yazılır; kod yeniden üretilince kaybolmamalıdır. Davranışı değiştirmeyen kod ayrıntısı (değişken adı gibi) yazılmaz.

Mümkünse (alt ajan aracı varsa) uygulamayı yalnız bu bağlamla başlatılan bir alt ajana yaptırın; ana oturum doğrulama ve kayıtla ilgilensin.

## 3. Uygula

- Yalnız `PDD.md` → 7'deki kod klasörlerine ve promptun **Çıktı** bölümünde sayılan dosyalara yazın. Başka bir dosyayı değiştirmek gerekiyorsa nedenini raporlayın.
- Promptta olmayan özellik eklemeyin. Gerekli gördüğünüzü öneri olarak raporlayın.
- Varsayım yaptıysanız açıkça yazın.

## 4. Doğrula

- `PDD.md` → 7'deki analiz ve test komutlarını çalıştırın.
- Promptun **Kabul kontrolü** listesini tek tek işaretleyin: test ile doğrulanan · elle doğrulanması gereken · karşılanmayan.
- Yetki kurallarında backend zorlamasının (güvenlik kuralı / sunucu kontrolü) gerçekten yazıldığını kontrol edin; yalnız UI'da gizleme yeterli değildir.

## 5. Kullanıcıyla değerlendir

Özet: değişen dosyalar, doğrulama sonuçları, kabul listesi, varsayımlar, eksik bilgiler. Kullanıcıdan sonucu isteyin: **kabul · kısmen · ret**.

Beğenilmeyen her nokta için `PDD.md` → 6'daki karar ağacını uygulayın ve kullanıcıya hangi yolu önerdiğinizi söyleyin:

| Sorun | Yol |
|---|---|
| Gereksinim eksik / yanlış / belirsiz | Kullanıcı karar verir → kodu bu çalıştırmada düzeltin → bulgu listesine ekleyin (6. adım) |
| Değişiklik bu çalıştırmaya sığmayacak kadar büyük | `pdd-decide P-##` → doküman → `pdd-compile` → yeniden `pdd-run` |
| Prompt netti, ajan uymadı | `pdd-run P-## düzeltme <ne>` (doküman ve prompt değişmez) |
| Küçük uygulama ayrıntısı | Elle ya da kısa düzeltme; davranışı etkiliyorsa ayrıntı listesine |
| Aynı hata birden fazla modülde | `pdd-decide` ile `ARCH-###` kuralı |

## 6. Bulguları geri yaz

Bulgu listesi ve ayrıntı listesi boşsa bu adımı atlayın. Doluysa sonraki prompta geçmeden tamamlayın:

1. Düzeltilen kodda 4. adımın analiz ve testlerini yeniden çalıştırın.
2. `.agents/skills/pdd-decide/SKILL.md` dosyasını okuyun ve `P-##` girdisiyle, bulgu listesini vererek uygulayın. Kullanıcının çalıştırma sırasında karar verdiği maddeyi yeniden sormayın; yalnız henüz sorulmamış olanı onaylatın. `pdd-decide` dokümanı günceller ve etkilenen promptlar için `pdd-compile`'ı çalıştırır.
   Ayrıntı listesindeki her maddeyi ait olduğu promptun gövdesinde ilgili bölüme yazın (başka bir promptun bileşeni ya da fonksiyonuysa o promptun gövdesine). Karar kaydı açılmaz; gövdesi değişen promptun `rev`'i +1.
3. Gövdeyi okuyun: metin, bilgi baştan beri oradaymış gibi mi? Sona eklenmiş not, "artık", "sonradan" gibi ifade kalmamalı.
4. Promptlarda değişen satırları kullanıcıya gösterin ve onaylatın (`PDD.md` → 2, kural 8). Onaylanan `aktif` prompt `aktif` kalır.
5. Kod yeni gövdeye uyuyorsa çalıştırılan promptun `kod_rev`'i yeni rev olur. Değişiklik daha önce çalıştırılmış başka bir promptu etkilediyse onun kodunu da denetleyin; uymuyorsa bayat kalır ve raporda listelenir.

Bu adımda `docs/` altını okumak serbesttir; 2. adımdaki kısıt yalnız uygulama içindir.

## 7. Günlüğe yaz

`docs/calisma-gunlugu.md`'de promptun bölümüne (`## P-## — <başlık>`; yoksa prompt sırasındaki yerine açın) yazın. Prompt dosyasına kayıt ya da tarihçe yazılmaz. Önceki girişlere dokunmayın.

- Rev değiştiyse `### Revizyonlar` tablosuna satır: rev, tarih, karar (yoksa —), tek cümlelik değişiklik.
- `### Çalıştırmalar` bölümünün **sonuna** giriş:

```markdown
#### YYYY-MM-DD — rev N (geri yazmadan sonra rev M) — <ajan / model>

- **Mod:** ilk çalıştırma | yeniden üretim | düzeltme | elle (günlük)
- **Değişen dosyalar:** `<yol>`, `<yol>`
- **Doğrulama:** analiz: temiz / N uyarı · test: X/Y geçti
- **Kabul kontrolü:** 5/6 (eksik: …)
- **Sonuç:** kabul | kısmen | ret
- **Sapmalar ve düzeltmeler:** <ajan neye uymadı / ne eksikti; sınıfı (ne / nasıl / uymadı); yönlendirme (D-###, düzeltme, elle)>
```

Geri yazma yapılmadıysa başlıktaki parantez yazılmaz.

Frontmatter:

- Sonuç **kabul** ya da **kısmen** ise `kod_rev: N` (çalıştırılan rev; geri yazma yapıldıysa ve kod yeni gövdeye uyuyorsa yeni rev). **Ret** ise ve değişiklikler geri alındıysa `kod_rev` aynı kalır.
- `cikti_dosyalari`: değişen dosyaları ekleyin (birleşim).

Sonra:

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index
```

Commit yalnız kullanıcı isterse yapılır. Önerilen mesaj: `P-## rev N: <başlık>`.
