---
tur: rapor
guncelleme: 2026-12-25
---

# PDD Sağlık Raporu — 2026-12-25

> 15 onaylı doküman · 21 taslak prompt · 32 karar · Y:0 O:0 D:1. Yedi karar, ilgili kaynaklara, prompt gövdelerine ve kabul kontrollerine işlendi.

## Özet

| Kategori | Y | O | D |
|---|---:|---:|---:|
| Mekanik denetim | 0 | 0 | 0 |
| Bu turda incelenen yetki, davranış, kaynak uyumu ve kabul maddeleri | 0 | 0 | 0 |
| Tek oturumda incelenecek çıktı sayısı | 0 | 0 | 1 |
| **Toplam** | **0** | **0** | **1** |

## Doğrulama

- Mekanik denetimde kırık kimlik, revizyon uyumsuzluğu, döngü veya bayat prompt bulunmadı. İndeks güncel. 24 tablo ve 28 ekran tanımı 15'er tanımlık alt sınırı karşılıyor.
- Geçici kopyada 21 prompt etkinleştirildi ve 21'i mekanik ön kontrolden geçti. Depodaki promptlar kullanıcı incelemesi için `taslak`. P-20'nin önkoşul zincirinde P-00…P-19'un tamamı bulunuyor.
- 160 işlevsel kabul kriterinin kimliği ve cümlesi prompt gövdelerinde doğrulandı. P-20'de 39 yetki senaryosu mevcut. Bunlar şartname ve izlenebilirlik kontrolleridir. Dart, Android ve Supabase çalışma zamanı testleri kod üretiminden sonra yapılır.
- 13 bildirim türü ve payload alanı tablo promptunda mevcut. Kapsamında MOD kimliği bulunan 15 promptun gövdesinde ilgili etiketler bulunuyor.
- Görsel karşılaştırma girdileri 360 × 800 mantıksal birim, piksel oranı 1, açık tema, Türkçe yerel ayar, sabit tarih ve örnek veriyle tanımlı. %100 ölçek yerleşim ve metin karşılaştırması, %130 ölçek okunabilirlik ve taşma doğrulaması için kullanılır. Karşılaştırılan uygulamalar aynı Flutter SDK ve P-01'deki kilit dosyasını kullanır. [Görsel şartname](05-ui-ux-guidelines.md), [P-00](prompts/P-00-temel.md), [P-01](prompts/P-01-iskelet.md), [P-20](prompts/P-20-uctan-uca.md)
- Yerel Flutter 3.47.5 ve Dart 3.13.4 sürümleri saptandı. Paketlerin belirtilen sürümleri yayımlanmış, birlikte bağımlılık çözümlemesi ve Android derlemesi P-01'in kabul koşuludur. [Supabase Flutter 2.18.5](https://pub.dev/packages/supabase_flutter/versions/2.18.5), [Shared Preferences 2.5.6](https://pub.dev/packages/shared_preferences/versions/2.5.6), [Flutter Lints 6.0.0](https://pub.dev/packages/flutter_lints/versions/6.0.0)

## Önceki bulguların karşılığı

| Bulgular | Uygulanan değişiklik | Karar |
|---|---|---|
| Y1, Y2 | Kredi tablolarında doğrudan yazma engeli uygulama bağlantı rollerini kapsıyor. Kapasite düzenlemesi ile başvuru kabulü ortak ilan kilidiyle sıralanıyor ve hata metni belirli. | [D-026](decisions/D-026-defter-yetkileri-ve-kapasite.md) |
| Y3, Y6 | Şifre sıfırlama oturumu cihazda kalıcı değil. Backend askıyı derhal uygular, istemci ilk denetimde girişe döner. Sohbet ve Storage denetim yolları yazılı. | [D-027](decisions/D-027-gecici-oturum-ve-aski-denetimi.md) |
| Y5 | Bekleyen kredi düzeltmesi hedefe ve admine bağlı olarak saklanır. Yeniden açılışta aynı anahtar sorgulanır veya tekrar gönderilir. Aynı anahtarlı çağrılar sıraya alınır. | [D-028](decisions/D-028-kredi-duzeltme-sonuc-dogrulama.md) |
| Y4, O2 | İlk bulmaca başarı yanıtı aynı işlemde saklanır. Etkinlik dosya çekme, oynama ve Defter listesini belirler. `expert` yalnız Queensguard içindir. | [D-029](decisions/D-029-bulmaca-etkinligi-ve-kazanma-sonucu.md) |
| Y8 | Canlı sohbet aradaki mesajları sayfalayarak alır. Eşit tarihli kayıtlar kimlikle sıralanır. Okuma sınırı ekrana alınan son mesajdır. | [D-030](decisions/D-030-sohbet-yeniden-baglanma-ve-okundu.md) |
| O4, O5 | Aktarım onayı net tutar ve kesintiyi, iade onayı tam iade tutarını gösterir. Ortak boşluklar, Queensguard ölçüleri, sabit yazı tipi kaynağı ve görsel kabul girdileri tanımlandı. | [D-031](decisions/D-031-gorsel-kabul-ve-kredi-onaylari.md) |
| Y7, O6, O7, O8 | Tam teslim zinciri ve 39 senaryo, kök dosya sahipleri, bağımlılık aralıkları, kilit dosyası ve ayrı prompt onayı tanımlandı. | [D-032](decisions/D-032-teslim-prompt-onayi-ve-paketler.md) |
| O1, O3, D1 | Ödül değişikliğinin sonraki kazanım ve defter etkisi test ediliyor. Bildirim alanları P-03 gövdesine, modül etiketleri ilgili promptlara işlendi. | Mevcut kaynaklardan derleme |

## Bulgular

### D1 — Prompt boyutu · Üç geniş çalışma kapsamı

- P-05, P-09 ve P-14, yaklaşık on çıktı dosyası önerisinin üzerinde. Kabul incelemesinde backend, Flutter ve elle testler ayrı aşamalar olarak yazıldı. Bu aşamalar tek prompttan üretilecek değişikliklerin gözden geçirilmesini kolaylaştırır. [P-05](prompts/P-05-kimlik-dogrulama.md), [P-09](prompts/P-09-ilanlar.md), [P-14](prompts/P-14-moderasyon.md)

## Çalıştırma sırası

1. Kullanıcı önce P-00'ı, sonra katalog sırasıyla ilgili promptları okur ve uygulamaya alınacak revizyonları onaylar.
2. `pdd-run P-01` ile iskelet ve bağımlılık çözümlemesi yapılır. Sonraki promptlar [önkoşul sırasını](00-index.md#promptlar) izler.
3. P-20, tamamlanan modüller üzerinde 39 yetki senaryosunu, kredi denetimini, görsel kabulü ve teslim çıktılarını doğrular. Farklı modellerin ürettiği uygulamaların eşdeğerliği bu kontrollerin sonuçlarıyla ölçülür.
