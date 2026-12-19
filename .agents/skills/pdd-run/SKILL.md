---
name: pdd-run
description: Bir PDD promptunu (docs/prompts/P-##) çalıştırıp kodu üretmek, doğrulamak ve sonucu promptun çalıştırma günlüğüne kaydetmek için kullanılır. Beğenilmeyen çıktıyı sınıflandırıp doğru yola (pdd-decide, düzeltme ya da elle düzeltme) yönlendirir.
---

# Prompt → kod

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

**Uygulama sırasında `docs/` altındaki dokümanları (numaralı dokümanlar, modules, decisions) okumayın.** Bu, promptun kendine yeterliliğinin testidir. Uygulamak için gereken bir bilgi promptta yoksa tahmin etmeyin; o noktada durun ve eksikliği raporlayın. Bu bir `pdd-decide` / `pdd-compile` konusudur.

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
| Gereksinim eksik / yanlış / belirsiz | `pdd-decide P-##` → doküman → `pdd-compile` → yeniden `pdd-run` |
| Prompt netti, ajan uymadı | `pdd-run P-## düzeltme <ne>` (doküman ve prompt değişmez) |
| Küçük uygulama ayrıntısı | Elle ya da kısa düzeltme; günlüğe not |
| Aynı hata birden fazla modülde | `pdd-decide` ile `ARCH-###` kuralı |

## 6. Günlüğe yaz

Promptun `Çalıştırma günlüğü` bölümünün **sonuna** ekleyin. Önceki girişlere dokunmayın.

```markdown
### YYYY-MM-DD — rev N — <ajan / model>

- **Mod:** ilk çalıştırma | yeniden üretim | düzeltme | elle (günlük)
- **Değişen dosyalar:** `<yol>`, `<yol>`
- **Doğrulama:** analiz: temiz / N uyarı · test: X/Y geçti
- **Kabul kontrolü:** 5/6 (eksik: …)
- **Sonuç:** kabul | kısmen | ret
- **Sapmalar ve düzeltmeler:** <ajan neye uymadı / ne eksikti; sınıfı (ne / nasıl / uymadı); yönlendirme (D-###, düzeltme, elle)>
```

Frontmatter:

- Sonuç **kabul** ya da **kısmen** ise `kod_rev: N` (çalıştırılan rev). **Ret** ise ve değişiklikler geri alındıysa `kod_rev` aynı kalır.
- `cikti_dosyalari`: değişen dosyaları ekleyin (birleşim).

Sonra:

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index
```

Commit yalnız kullanıcı isterse yapılır. Önerilen mesaj: `P-## rev N: <başlık>`.
