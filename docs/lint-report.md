---
tur: rapor
guncelleme: 2026-12-26
---

# PDD Sağlık Raporu — 2026-12-26

> 15 onaylı doküman · 39 karar · 21 taslak prompt · 185 kimlik. Mekanik denetim Y:0 O:0 D:0.

## Kapsam

İki bağımsız uygulama 360 × 800 Flutter dp ve aynı örnek veride ekran, görünür metin, veri, hata, iş kuralı ve yetki sonuçlarıyla karşılaştırılır. Onaylı klasör düzeni, ortak dosya yolları, arayüz imzaları, teknoloji ve paketler bağlayıcıdır.

Üç HTML’de 41 görünüm 28 ekranı kapsar. Hesap akışı KampüsMentör adı ve 6 haneli kodla uygulanır. Görsel panoların 360 px genişliğindeki uyumlu ölçüleri ve yerleşimleri ekran tanımlarına taşınır. Çalışma gövdelerinde geçerli kurallar, revizyon tablolarında tarihçe vardır.

[Ana ekran, hesap, ilanlar](<../KampüsPazar ekranları - 1. Ana ekran, hesap, ilanlar.html>), [Rezervasyon, sohbet, oyunlar](<../KampüsPazar ekranları - 2. Rezervasyon, sohbet, oyunlar.html>), [Profil, kredi, moderasyon, yönetim](<../KampüsPazar ekranları - 3. Profil, kredi, moderasyon, yönetim.html>)

## Onaylı kararlar ve derleme

| Karar | Doküman ve prompt kapsamı |
|---|---|
| [D-033](decisions/D-033-gorsel-ekran-olculeri.md) | 28 ekranın geometrisi, güvenli alan, ortak çubuklar ve pencereler. P-00, P-02 ve ilgili ekran promptları. |
| [D-034](decisions/D-034-ortak-arac-zinciri-ve-paket-kilidi.md) | Ortak [paket kilidi](prompts/P-01-pubspec.lock), sabit Flutter/Dart, Android şablonu, Java, Node ve Supabase CLI tabanı. P-00, P-01 ve P-20. |
| [D-035](decisions/D-035-veritabani-kurali-zorlama-yerleri.md) | Satır içi CHECK, emanet fonksiyonları, değerlendirme RLS ve bulmaca dosyası denetimi. P-03, P-04, P-08, P-12. |
| [D-036](decisions/D-036-kredi-sinirlari-ve-tasma.md) | Kredi sınırları, bigint ara işlem, atomik ret ve kullanıcı metni. Ortak ve krediye dokunan promptlar. |
| [D-037](decisions/D-037-unicode-metin-olcumu.md) | Unicode kod noktası sayacı, boşluk/parola politikası ve sabit giriş örnekleri. P-00, P-02, P-03 ve form promptları. |
| [D-038](decisions/D-038-sdk-hata-esleme-sirasi.md) | Auth, Storage ve PostgREST tür ve kod eşlemesi, oturum kontrolü ve öncelik sırası. P-00, P-01, P-05 ve P-07. |
| [D-039](decisions/D-039-ortak-kabul-verisi-ve-sozlesmeler.md) | Aynı örnek saat, görsel kayıtlar, 39 somut yetki senaryosu, ortak DTO türleri ve çıktı yolları. P-00, ekran sahipleri ve P-20. |

## Doğrulama

- `pdd-kontrol.mjs --json --kati` ve `git diff --check` temiz.
- Kopyada 21 prompt ayrı ayrı `--prompt` ön denetiminden geçti. Depodaki 21 prompt `taslak` ve `kod_rev: 0`.
- 160 işlevsel kabul kriterinin kimliği ve birebir metni promptlarda. 39 rol/yetki senaryosunda başlangıç, kesin çağrı, beklenen sonuç ve korunacak veri var. 28 ekranın yerleşimi ve görsel kabul girdileri eşleşiyor.
- Flutter 3.47.5/Dart 3.13.4 için 88 paket çözüldü. `dart pub get --offline --enforce-lockfile` ile aynı kilit kullanıldı. SHA-256 `7b66620bed915aa5434ace9f04c7aa510af747d19108c9230aca7c20643342a4`.
- Supabase CLI 2.122.1 geçici dizinde TOML yapılandırmasını üretti: Postgres 17 ve Deno 2. İki Sudoku girdisinin çözümü ve Queensguard örneğinin çözülebilirliği doğrulandı.

## Teslim doğrulaması

APK, Flutter widget ve çalışan veritabanında pgTAP sonuçları promptlar onaylandıktan ve uygulama üretildikten sonra kaydedilir. Yerel Docker daemon bu oturumda çalışmadı. Bulut projesinin Postgres ana sürümü, bağlantı yetkisiyle ayrıca doğrulanır. Bağımsız iki uygulamanın ekran ve çalışma sonuçları P-20’de ölçülür.

[Prompt kataloğu](00-index.md#promptlar), [Teslim kabulü](prompts/P-20-uctan-uca.md)
