---
id: D-131
baslik: Promptlarda tarihçe bölümü yoktur; çalıştırma kaydı ayrı dosyadadır
tarih: 2027-01-02
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-02, promptların teslim öncesi incelemesi
etkilenen_idler: [ARCH-013, NFR-002]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 26 -> 27
yerine_gectigi: D-130
yerine_gecen: null
---

# D-131 — Promptlarda tarihçe bölümü yoktur; çalıştırma kaydı ayrı dosyadadır

## Bağlam

Prompt, uygulama hiç geliştirilmemiş gibi okunan ama bütün ayrıntıları hazır olan şartnamedir. Teslim öncesi incelemede her promptun sonunda iki tarihçe bölümü olduğu görüldü: `Revizyonlar` tablosu ve `Çalıştırma günlüğü`. Günlükteki 47 girişin 26'sındaki "Sapmalar ve düzeltmeler" notu, kodda uygulanmış ama prompt gövdesinde yazmayan davranışlar taşıyordu. Prompt okunduğunda bu davranışlar görünmüyor, "önce böyleydi, biz böyle yaptık" biçiminde bir tarihçe okunuyordu.

## Önceki durum

- `PDD.md` kural 3 ve 9: tarihçe promptun `Revizyonlar` bölümünde, her çalıştırmanın kaydı promptun `Çalıştırma günlüğü` bölümündedir.
- `pdd-decide`: "nasıl" düzeyindeki uygulama ayrıntısı dokümana ve prompta yazılmaz, günlüğe not düşülür.
- D-130: teslimdeki ekran karşılaştırması P-20'nin çalıştırma günlüğüne yazılır.

## Karar

Prompt dosyasında tarihçe bölümü yoktur; prompt yalnız frontmatter ve gövdeden oluşur.

- `Revizyonlar` ve `Çalıştırma günlüğü` bölümleri promptlardan ve prompt şablonundan kalkar. Frontmatter'daki `rev`, `kod_rev` ve `son_karar` kalır.
- Çalıştırma kaydı ve revizyon satırları tek dosyada, `docs/calisma-gunlugu.md`'de tutulur. Bugüne kadarki iki bölüm, prompt prompt ve değiştirilmeden oraya taşınır.
- Kodlarken öğrenilen ve davranışı etkileyen her ayrıntı ("nasıl" düzeyi dahil) promptun gövdesine, baştan beri öyleymiş gibi yazılır. Yalnız davranışı değiştirmeyen kod ayrıntısı (değişken adı gibi) yazılmaz.
- Günlüklerdeki 41 madde ilgili promptların gövdesine işlenir. Prompt gövdesinde günlüğe gönderme yapılmaz; sonuçlar çalıştırmanın raporunda verilir.
- Teslimdeki ekran karşılaştırmasının sonucu ekran kimliği, yazı ölçeği ve sonuçla P-20'nin raporunda verilir ve çalışma günlüğüne yazılır. Ekran görüntüleri depoya eklenmez (D-130'un bu kısmı sürer).
- Bilinen iki gözlemden Android 15'in karanlık kipindeki soluk gezinme düğmeleri uygulamanın dışındadır ve yazılmaz. 320 dp genişlik ve %130 yazıda puanın alt satıra geçmesi kabul edilen davranış olarak P-13'e yazılır.
- Kural değişikliği genel kit kuralıdır; projeye özel bilgi olmadan ana kit kopyasına da işlenir.

## Gerekçe

Prompt, kodu yeniden üretecek tek kaynaktır. Kodda olup promptta olmayan davranış, yeniden üretimde kaybolur. Tarihçe karar kayıtlarında ve ayrı günlük dosyasında kaldığı için hiçbir kayıt kaybolmaz; hocaya PDD sürecinin kanıtı olarak da gösterilebilir.

## Değerlendirilen seçenekler

- **Günlükleri tamamen silmek:** Git geçmişi ve commit mesajları kaydı tutar; ama süreç kanıtı tek yerde görünmez.
- **Yalnız `Çalıştırma günlüğü`nü kaldırmak:** `Revizyonlar` tablosu da tarihçedir; karar geçmişi zaten `docs/decisions/` altındadır.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → ARCH-013 tablosunun P-20 satırı.
- **Kurallar ve kit:** `PDD.md` kural 3, 9, 10 ve sınıflandırma tablosu; `pdd-run`, `pdd-compile`, `pdd-decide`, `pdd-lint` skill'leri; `_SABLON-prompt.md`; `RUNBOOK.md`; `PDD-KITI.md`; ana kit kopyası.
- **Promptlar:** P-01…P-20'nin tarihçe bölümleri kalkar. Gövdesi değişenler: P-02, P-05, P-06, P-07, P-08, P-09, P-10, P-11, P-12, P-13, P-14, P-15, P-16, P-17, P-19, P-20. Her birinde `rev` +1.
- **Kod:** Değişmez. Gövdeye yazılan ayrıntılar koddan alındığı için `kod_rev` yeni `rev` olur.
