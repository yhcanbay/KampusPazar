# Promptları yapay zekâya verme kılavuzu

KampüsMentör, bu kılavuzla `pdd-run` komutu olmadan da promptlardan üretilebilir. Depodaki dosyaları okuyan ve komut çalıştıran herhangi bir yapay zekâ aracı yeterlidir.

5. bölüm yapay zekâ için, öteki bölümler geliştirici içindir. Geliştirici, promptu çalıştıran kişidir.

## 1. İlk hazırlık

- Depoyu, yolunda Türkçe karakter olmayan bir klasöre alın (ör. `C:\Projeler\KampusPazar`). Promptlar `docs/prompts/` klasöründedir.
- Araçları [P-00](prompts/P-00-temel.md) içindeki "Ortak başlangıç" paragrafında yazan sürümlerle kurun.
- P-00'ın ve çalıştıracağınız promptun başında `durum: aktif` yazmalıdır. `taslak` promptu önce proje sahibi okur; uygun bulursa bu satırı `aktif` yapar.

## 2. Bir promptu çalıştırma

Promptlar P-01'den P-20'ye numara sırasıyla ve birer birer çalıştırılır. P-00 tek başına çalıştırılmaz; ortak kuralları içerir ve her promptla birlikte okunur.

Her prompt için:

1. Promptun "Geliştiricinin yapacakları" başlığındaki **Başlamadan önce** adımlarını yapın. Başlık yoksa adım da yoktur.
2. Depoda commit edilmemiş değişiklik kalmadığına bakın.
3. Yapay zekâda yeni bir oturum açın ve 3. bölümdeki ilk mesajı gönderin.
4. Raporu okuyun. Testler geçtiyse promptun **Bitince** adımlarını yapın.
5. "Kabul kontrolü" tablosunda "elle" yazan maddeleri çalışan uygulamada deneyin.
6. Sonucu yapay zekâya yazın: kabul, kısmen ya da ret. Çalışma günlüğünü (`docs/calisma-gunlugu.md`) o yazar.
7. Değişiklikleri commit edin. Örnek mesaj: `P-01 rev 7: Proje iskeleti ve Supabase bağlantısı`.

Bütün promptları tek mesajda vermeyin. Aralarda sizin yapacağınız adımlar vardır; örneğin `db push` atlanırsa telefondaki uygulama eski veritabanına bağlanır.

## 3. Gönderilecek mesajlar

`P-01` yerine çalıştırdığınız promptun numarasını yazın.

İlk çalıştırma:

```text
docs/RUNBOOK.md dosyasını oku. P-01 promptunu 5. bölümdeki kurallara göre uygula.
```

Prompta uymayan bir noktayı düzeltme:

```text
docs/RUNBOOK.md dosyasını oku. P-01 promptunun kodunda şu nokta prompta uymuyor: (noktayı yazın). Yalnız bunu 5. bölümdeki kurallara göre düzelt.
```

Sonucu bildirme:

```text
Sonuç: kabul. Çalışma günlüğünü yaz.
```

## 4. Sıra ve birlikte okunacak promptlar

| Prompt | Konu | Birlikte okunacaklar |
|---|---|---|
| [P-01](prompts/P-01-iskelet.md) | Proje iskeleti ve Supabase bağlantısı | P-00 ve [P-01-pubspec.lock](prompts/P-01-pubspec.lock) |
| [P-02](prompts/P-02-tema-ve-bilesenler.md) | Tema ve ortak bileşenler | P-00, P-01 |
| [P-03](prompts/P-03-tablolar.md) | Tablolar ve ilk veriler | P-00, P-01 |
| [P-04](prompts/P-04-yetki-kurallari.md) | Yetki kuralları ve askı kontrolü | P-00, P-01, P-03 |
| [P-05](prompts/P-05-kimlik-dogrulama.md) | Kayıt, giriş, şifre ve test hesapları | P-00…P-04 |
| [P-06](prompts/P-06-kredi-ekonomisi.md) | Kredi ekonomisi | P-00…P-05 |
| [P-07](prompts/P-07-profil.md) | Profil | P-00…P-06 |
| [P-08](prompts/P-08-rezervasyon-fonksiyonlari.md) | Rezervasyon ve emanet fonksiyonları | P-00…P-06 |
| [P-09](prompts/P-09-ilanlar.md) | İlanlar ve başvuru | P-00…P-08 |
| [P-10](prompts/P-10-rezervasyon-ekranlari.md) | Rezervasyon ekranları | P-00…P-09 |
| [P-11](prompts/P-11-sohbet.md) | Sohbet | P-00…P-10 |
| [P-12](prompts/P-12-gunluk-oyunlar.md) | Günlük oyunlar ve Sudoku | P-00…P-06 |
| [P-13](prompts/P-13-defter-ve-bildirimler.md) | Defter ekranı ve bildirimler | P-00…P-12 |
| [P-14](prompts/P-14-moderasyon.md) | Şikâyet, itiraz ve askıya alma | P-00…P-11 |
| [P-15](prompts/P-15-kullanici-yonetimi.md) | Kullanıcı yönetimi | P-00…P-11, P-14 |
| [P-16](prompts/P-16-engelleme.md) | Engelleme | P-00…P-11 |
| [P-17](prompts/P-17-istatistikler.md) | İstatistikler | P-00…P-11, P-14, P-15 |
| [P-18](prompts/P-18-favoriler.md) | Favoriler | P-00…P-09 |
| [P-19](prompts/P-19-queensguard.md) | Queensguard ekranı | P-00…P-06, P-12 |
| [P-20](prompts/P-20-uctan-uca.md) | Uçtan uca senaryolar ve yetki testleri | P-00…P-19 |

Tablo, promptların başındaki `onkosul` alanlarından çıkarılmıştır. Bir önkoşul değişirse ya da prompt eklenirse tablo da güncellenir.

## 5. Yapay zekânın uyacağı kurallar

**Başlamadan**

1. Çalıştırılacak promptun ve P-00'ın `durum` alanı `aktif` değilse dur ve geliştiriciye söyle.
2. 4. bölümdeki tabloda bu promptla birlikte okunacak promptlara bak. P-00 dışında birinin `kod_rev` değeri `rev` değerinden küçükse kodu eksik ya da eskidir; dur ve önce onun çalıştırılmasını iste.
3. "Birlikte okunacaklar"ı numara sırasıyla, sonra çalıştırılacak promptu oku. Her dosyada `PROMPT:BASLANGIC` ile `PROMPT:BITIS` işaretleri arasındaki bölüm geçerlidir.
4. "Geliştiricinin yapacakları" başlığındaki "Başlamadan önce" adımlarının yapıldığını geliştiriciye sor. Adımları kendin yapma.

**Uygularken**

5. Yalnız bu promptları ve depodaki mevcut kodu kullan. `docs/` altındaki numaralı dokümanları, `docs/modules/` ve `docs/decisions/` klasörlerini okuma. Gereken bir bilgi promptlarda yoksa tahmin etme; önerinle birlikte geliştiriciye sor ve verdiği kararı not et.
6. Birlikte okunan promptların işini yeniden yapma; onların kodu depoda hazırdır. Yalnız çalıştırılan promptu uygula.
7. P-00'ın "Çalışma kuralları" bölümüne uy. Promptta yazmayan özellik ya da paket ekleme; "Çıktı" bölümünde sayılmayan dosyayı değiştirme.

**Bitince**

8. P-00'ın istediği analiz ve test komutlarını çalıştır. Başarısız olanı çıktısıyla birlikte yaz.
9. "Kabul kontrolü" tablosundaki her madde için şunlardan birini yaz: testle doğrulandı, elle denenecek, karşılanmadı. Yetki kurallarının yalnız ekranda değil, veritabanında zorlandığını kontrol et.
10. Raporla: değişen dosyalar, test sonuçları, kabul tablosu, varsayımlar, eksik bilgiler ve geliştiricinin "Bitince" adımları. Commit ve `db push` komutlarını yalnız geliştirici isterse çalıştır.
11. Kodlarken uyguladığın ve davranışı etkileyen ayrıntıları (sınır, sıra, zaman aşımı, ölçü, ekran okuyucu metni, yardımcı fonksiyon) promptun gövdesinde ilgili bölüme, baştan beri öyleymiş gibi yaz; değişen satırları göster ve `rev` değerini bir artır. Davranışı değiştirmeyen kod ayrıntısını yazma. Promptta eksik, yanlış ya da değişen karar varsa gövde yalnız 6. bölümdeki yolla değişir.
12. Geliştirici sonucu bildirince `docs/calisma-gunlugu.md`'de promptun bölümüne yaz: `rev` değiştiyse "Revizyonlar" tablosuna satır, "Çalıştırmalar" bölümünün sonuna aşağıdaki kayıt. Önceki kayıtları değiştirme. Prompt dosyasına kayıt ya da tarihçe bölümü yazma.

```markdown
#### YYYY-AA-GG — rev N — (araç ve model adı)

- **Mod:** ilk çalıştırma | yeniden üretim | düzeltme
- **Değişen dosyalar:** `yol`, `yol`
- **Doğrulama:** analiz: temiz / N uyarı · test: X/Y geçti
- **Kabul kontrolü:** X/Y (eksik: …)
- **Sonuç:** kabul | kısmen | ret
- **Sapmalar ve düzeltmeler:** …
```

13. Promptun başındaki alanları güncelle. Sonuç kabul ya da kısmen ise `kod_rev` değerini çalıştırılan `rev` yap; ret ise değiştirme. Değişen dosyaları `cikti_dosyalari` listesine ekle.

## 6. Sonuç beğenilmezse

| Durum | Yapılacak |
|---|---|
| Prompt açık, yapay zekâ uymamış | 3. bölümdeki düzeltme mesajını gönderin. |
| Küçük bir uygulama ayrıntısı | Kodu düzeltin; davranışı etkiliyorsa yapay zekâ onu promptun gövdesine yazar. |
| Promptta bilgi eksik, yanlış ya da belirsiz; ya da kararınız değişti | Kararı siz verirsiniz, yapay zekâ kodu düzeltir. Sonraki prompta geçmeden aşağıdaki mesajı gönderin. |

```text
docs/PDD.md ve .agents/skills/pdd-decide/SKILL.md dosyalarını oku. P-01 çalıştırmasında verdiğimiz kararları kaydet; dokümanlara ve promptlara baştan beri öyle planlanmış gibi işle. Promptlarda değişen satırları bana göster.
```

Değişen satırları uygun bulursanız prompt `aktif` kalır.

Bulut projesine gönderilmiş bir migration dosyası değiştirilmez; düzeltme yeni bir migration dosyasıyla yapılır.

## 7. Depoya erişemeyen sohbet araçları

Depoyu okuyabilen bir araç kullanın; bu yol daha yavaştır ve hataya açıktır. Başka seçenek yoksa:

1. Yeni sohbete şu dosyaları ekleyin: bu kılavuz, 4. bölümdeki tabloda yazan promptlar, çalıştırılacak prompt ve onun değiştireceği mevcut kod dosyaları.
2. Mesaj olarak şunu gönderin: `Ekteki RUNBOOK.md dosyasını oku. P-01 promptunu 5. bölümdeki kurallara göre uygula. Her dosyayı yoluyla birlikte tam olarak yaz; komutları ben çalıştıracağım.`
3. Dosyaları depoya siz kaydedin, komutları siz çalıştırın ve çıktılarını sohbete yapıştırın.
4. Şifre, gizli anahtar ve `tool/.env` içeriğini sohbete yapıştırmayın.

Son promptlarda birlikte okunacak metin uzundur: P-20 için yaklaşık 380 bin karakter. Araç bu uzunluğu kabul etmiyorsa promptu kısaltmayın, daha uzun metin alan bir araç kullanın.
