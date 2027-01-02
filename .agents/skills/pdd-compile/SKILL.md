---
name: pdd-compile
description: Onaylı PDD dokümanlarından kendine yeten promptları derlemek ya da değişen dokümanlara göre mevcut promptları bütünlüklerini bozmadan güncellemek için kullanılır. İlk prompt setinin planlanması, pdd-decide sonrası etkilenen promptların güncellenmesi ve lint'in bayat bulduğu promptların yenilenmesi bu skill'le yapılır. Kod üretmez.
---

# Doküman → prompt

Önce [`docs/PDD.md`](../../../docs/PDD.md)'yi okuyun. Bu skill **kod üretmez ve kodu değiştirmez.**

**Girdi** (Claude Code'da `$ARGUMENTS`): `ilk` → prompt planı + bütün promptlar · `etkilenen D-### [D-###…]` → bu kararlardan etkilenenler (pdd-decide çağırır) · `P-##` → tek prompt · `bayat` (varsayılan) → lint'in bayat bulduğu bütün promptlar.

## 1. Hedef promptları belirle

- **ilk:** Önce bir **prompt planı** çıkarın ve onay bekleyin (bkz. 2).
- **etkilenen:** Kararların `etkilenen_idler` ∩ promptların `kapsar` kümesi. Ayrıca:
  - Karar yeni bir kimlik getirdiyse ve hiçbir prompt onu kapsamıyorsa: modülüne göre mevcut bir prompta ekleyin ya da yeni prompt önerin (yeni prompt için onay alın).
  - Karar ARCH / UX / NFR ya da teknoloji yığını değiştirdiyse `P-00` de hedeftir.
- **bayat:** `node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs` çıktısındaki `bayat-prompt` bulguları.

Kaynak dokümanlardan biri `durum: taslak` ise prompt `durum: taslak` kalır; `aktif` yapılmaz.

## 2. Prompt planı (yalnız ilk)

Önerilen iskelet; projeye göre uyarlayın. Projede karşılığı olmayan satırı atlayın (giriş yoksa P-03, backend yoksa backend kısımları):

| Prompt | İçerik | Önkoşul |
|---|---|---|
| P-00 | Temel bağlam ve kodlama kuralları (kod üretmez) | — |
| P-01 | Proje iskeleti, bağımlılıklar, backend bağlantısı, ortamlar | P-00 |
| P-02 | Veri katmanı: modeller, veri erişimi, backend yetki kontrolü iskeleti | P-01 |
| P-03 | Kimlik doğrulama, oturum, rol ve yetki altyapısı (istemci + backend) | P-02 |
| P-04… | Her modül için bir prompt (`MOD-…`) | P-03 (+ bağımlı modüller) |
| P-son | Uçtan uca senaryolar ve rol bazlı yetki testleri | modüller |

Boyut kuralı: bir prompt tek oturumda uygulanabilir ve tek seferde incelenebilir olmalıdır (kabaca bir modül, en çok on civarında dosya). Büyük modülü bölün (`P-06a`, `P-06b` değil; yeni numara).

Plan tablosunda her prompt için `kapsar` kimliklerini gösterin. Her `FR` ve `SEC` en az bir promptta olmalı; `DM`, `SCR` için de hedef budur. Planı onaylatın.

## 3. Derle

Her hedef prompt için:

1. **Topla:** İlgili modül dokümanı + `kapsar`'daki her kimliğin **tam tanımı** (02 ve sonraki numaralı dokümanlar) + modüle özgü ARCH kuralları (P-00'da olmayanlar) + önkoşul promptların ürettiği yapılar.
2. **Yaz:** Şablon `docs/prompts/_SABLON-prompt.md`. Değişmez kurallar:
   - **Kendine yeter.** Tanımların içeriği gövdeye yazılır: alanlar, türler, kurallar, rol × işlem tablosu, ekran durumları, hata mesajları. Gövdede doküman yolu ya da "bkz." geçmez. Kimlikler köşeli parantez içinde izlenebilirlik için kalır: `**[FR-021]**`.
   - **Uydurma yok.** Dokümanda olmayan davranış prompta yazılmaz. Gereken bir bilgi dokümanda yoksa (hata mesajı, sınır değeri, sıralama, bileşen yerleşimi, renk) boşluğu kendiniz doldurmayın; **açık soru** olarak raporlayın. Bu bir `pdd-decide` konusudur. Detay eksikliği promptun değil dokümanın sorunudur; prompt dokümandan daha ayrıntılı olamaz, ama dokümandaki hiçbir ayrıntıyı da atlamaz. Tek istisna, `pdd-run`'ın kodlarken öğrenip gövdeye yazdığı uygulama ayrıntılarıdır (`PDD.md` → 2, kural 10).
   - **Ölçü ve stil:** Tasarım tokenları ve `CMP-` bileşenleri P-00'da tam değerleriyle yazılıdır; modül promptları onları adlarıyla kullanır. Modüle özgü ölçü ve stil (ör. "kart yüksekliği 72") doğrudan yazılır.
   - **Karşılığı olmayan bölüm** silinmez; altına tek cümle yazılır ("Bu promptta ekran yok."). Böylece eksik mi, bilinçli mi belli olur.
   - **Kapsam dışı** bölümü doludur: modül dokümanı ve `01`'den ilgili maddeler, ayrıca komşu promptların işi.
   - Önkoşul promptlarda yazanı tekrar etmeyin; "P-00 kurallarına uy", "P-03'teki `AuthService`'i kullan" deyin.
3. **Güncellerken bütünlüğü koru** (mevcut prompt):
   - Gövde, kararın baştan beri böyle olduğu gibi okunmalıdır. Sona "ayrıca şunu da yap", "NOT: değişti" eklemesi yapılmaz; değişiklik ait olduğu bölümün içine işlenir.
   - "Artık", "eskiden", "yeni olarak", "D-014 gereği" gibi zaman / tarih bildiren ifadeler gövdeye girmez.
   - Kodlarken öğrenilip gövdeye yazılmış uygulama ayrıntıları dokümanda yoktur; yeniden derlerken korunur, silinmez. Karar onlarla çelişiyorsa kararın gerektirdiği kadar değiştirilir.
   - Değişmeyen bölümlerin metnine dokunmayın. Fark (diff) yalnız kararın gerektirdiği satırları göstermelidir; böylece inceleyen kişi neyin değiştiğini görür.
   - Kaldırılan gereksinim gövdeden çıkarılır ve gerekiyorsa "Kapsam dışı"na eklenir; `kapsar`'dan da çıkar.
4. **Frontmatter:**
   - Gövde değiştiyse `rev` +1. Değişmediyse (`kaynak-ilerledi` durumu) `rev` aynı kalır; yalnız `kaynaklar` ve `son_karar` güncellenir.
   - `kaynaklar`: başvurulan her dokümanın **şu anki** rev'i (`docs/…md@N`).
   - `son_karar`: derlemeye dahil edilen en son karar.
   - `kapsar`, `onkosul` güncel. `durum`, `PDD.md` → 2, kural 8'e göre belirlenir: yeni derlenen prompt `taslak`tır; gövdesi değişen `aktif` prompt, kullanıcı değişen satırları onaylarsa `aktif` kalır, onaylamazsa `taslak` olur.
   - `kod_rev`'e **dokunmayın** (tek istisna: pdd-decide "kod zaten uyumlu" dediyse yeni rev'e çekin. Çağrı `pdd-run`'dan geliyorsa günlüğü o yazar; değilse `docs/calisma-gunlugu.md`'de promptun `### Çalıştırmalar` bölümüne `#### <tarih> — rev N — elle değişiklik` girişi ekleyin: "Kod, D-### ile kaydedilen elle değişikliği zaten içeriyor.").
5. **Revizyon satırı:** `rev` arttıysa `docs/calisma-gunlugu.md`'de promptun `### Revizyonlar` tablosuna satır: rev, tarih, karar(lar), tek cümlelik değişiklik. Yeni promptta bölümü (`## P-## — <başlık>`, `### Revizyonlar`, `### Çalıştırmalar`) prompt sırasındaki yerine açın. Prompt dosyasına tarihçe bölümü yazılmaz; `### Çalıştırmalar`'a (istisna dışında) dokunmayın.

**P-00 değiştiğinde:** P-00 kod üretmez, ama ona bağlı bütün promptların kodu yeni kurala uymayabilir. Bu promptların rev'ini artırmayın; raporda "P-00 kuralı değişti: <kural>. Şu promptların kodu gözden geçirilmeli: …" diye listeleyin.

## 4. Kendine yeterlilik testi

Her derlenen prompt için kendinize sorun: **Dokümanları hiç görmemiş bir ajan, yalnız P-00 + önkoşul promptlar + bu prompt ile modülü doğru uygulayabilir mi?** Şunları kontrol edin:

(Projede karşılığı olmayan maddeler, ör. arayüzsüz projede ekran maddeleri, geçerli sayılır.)

- [ ] `kapsar`'daki her kimliğin içeriği gövdede var
- [ ] Her alanın türü, zorunluluğu, **geçerli değerleri** (uzunluk, biçim, aralık), varsayılanı var; enum'ların bütün değerleri ve geçişleri yazılı
- [ ] Her ekranın yerleşimi bölge bölge, bileşen bileşen yazılı; stil yalnız P-00 token / `CMP-` adlarıyla
- [ ] Kullanıcıya gösterilen her metin (başlık, buton, boş / hata durumu, validasyon mesajı) **birebir** yazılı
- [ ] Her ekran için loading / error / empty durumu yazılı
- [ ] **Detay testi:** iki farklı ajan bu promptla görsel ve davranış olarak aynı sonucu üretir mi?
- [ ] Rol × işlem tablosu var ve backend'de nerede zorlanacağı yazılı
- [ ] Kabul kontrolü maddeleri test edilebilir
- [ ] Gövdede doküman yolu, "bkz.", şablon yer tutucusu yok

## 5. Doğrula ve raporla

```bash
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --index
node .agents/skills/pdd-lint/scripts/pdd-kontrol.mjs --prompt P-##   # her derlenen prompt için
```

Rapor:

| Prompt | Rev | Değişen bölümler | Kod durumu |
|---|---|---|---|
| P-05 | 2 → 3 | Gereksinimler, Ekranlar | ⚠ yeniden çalıştırılmalı (kod_rev 2) |

- Açık sorular (dokümanda eksik bilgi) → `pdd-decide` önerisi
- Yeniden çalıştırılması gereken promptlar (önkoşul sırasıyla) → `pdd-run P-##`
- P-00 değiştiyse gözden geçirilecek kod listesi
