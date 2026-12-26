# Ajan talimatları

## Proje: KampüsMentör

Üniversite öğrencilerinin birbirine yardım ederek kredi kazandığı, bu krediyle başkalarından yardım aldığı mobil uygulama. Bu bir okul projesidir ve hocaya sunulacaktır.

| Konu | Karar |
|---|---|
| İstemci | Flutter / Dart; yalnız Android. Android'e özel kod Java ile yazılır, Kotlin kullanılmaz |
| Backend | Supabase: Postgres, Auth, Realtime, Storage, Edge Functions. Ayrı bir uygulama sunucusu yoktur |
| İş kuralları | Postgres fonksiyonları |
| Yetki | RLS politikaları ve fonksiyon içi kontroller |
| Görsel tasarım | "Kareli defter". Renk, yazı ve bileşen tanımları `docs/05`'tedir; kaynak dosya `docs/design/` altındadır |
| Durum yönetimi | `setState`; ortak durum için `ChangeNotifier`. Paket yoktur (ARCH-005) |
| Paketler | Yalnız `supabase_flutter` ve `shared_preferences`. Başka paket eklemeyin, kullanıcıya sorun |
| Kod klasörleri | `frontend/`, `supabase/`, `tool/`; iç düzen `docs/03` → 2 |

Her değişiklikte korunması gereken kurallar (tam tanımları `docs/02` ve `docs/06`'dadır):

- Bakiye, defter ve emanet tablolarına istemciden yazılmaz; yalnız `SECURITY DEFINER` Postgres fonksiyonları yazar (FR-022).
- Bakiye hiçbir zaman eksiye düşmez; defter satırları silinmez ve değiştirilmez (FR-020, FR-021).
- Yetki her zaman backend'de zorlanır. İstemcide buton gizlemek güvenlik sayılmaz (SEC-100).
- İstemci bulmaca API'sini çağırmaz; bulmaca çözümü istemciye hiçbir yanıtla dönmez (FR-060, FR-061).
- Gerçek para, ödeme ve kredinin paraya çevrilmesi kapsam dışıdır.

Dokümanların sonundaki **Açık sorular** bölümünde duran bir konuda varsayım yapmayın; kullanıcıya sorun. Projenin hangi aşamada olduğu ve sıradaki iş [`docs/TODO.md`](docs/TODO.md) → "Şimdi neredeyiz?" bölümünden, dokümanların durumu [`docs/00-index.md`](docs/00-index.md)'den okunur.

`yedek/ilk-kurgu` dalı bırakılmış bir denemedir (Spring Boot, PostgreSQL, Riverpod, Dio). Oradaki teknoloji ve paket seçimleri geçerli değildir.

## Prompt Driven Development (PDD)

Bu proje PDD ile geliştirilir. Kurallar [`docs/PDD.md`](docs/PDD.md)'dedir; işe başlamadan okuyun. Katalog: [`docs/00-index.md`](docs/00-index.md).

- **Önce prompt, sonra kod.** Promptlar kullanıcıyla konuşularak en ince ayrıntısına kadar hazırlanır. Kodlama son adımdır; ilgili prompt onaylı ve hazır olmadan kod yazmayın.
- **Teknoloji ve paket kararı kullanıcınındır.** Hangi işte hangi paketin kullanılacağı promptta yazar. Promptta yazmayan bir paketi eklemeyin; gerekiyorsa durup sorun.
- **Katmanlar:** Dokümanlar (`docs/01…06`, `docs/modules/`) kararların tutulduğu çalışma katmanıdır; promptlar (`docs/prompts/`) yapay zekâya verilen nihai ve eksiksiz şartnamedir. Değişiklik yönü: karar → doküman → prompt → kod.
- **Onaylı dokümanı doğrudan değiştirmeyin.** Sohbette bir karar değişikliği sezerseniz kullanıcıya `pdd-decide` önerin; kararı kendiniz vermeyin.
- **Kod, promptlardan üretilir.** Bir modülde çalışırken ilgili `docs/prompts/P-##` dosyasını kullanın (`pdd-run`). Promptta olmayan özelliği eklemeyin; öneri olarak raporlayın.
- **Kodlarken öğrenilen geri yazılır.** Kod yazarken çıkan eksik, yanlış ya da değişen karar kullanıcıya sorulur; sonraki prompta geçilmeden dokümana ve prompta, baştan beri öyle planlanmış gibi işlenir (`docs/PDD.md` → 2, kural 10). Tarihçesi karar kaydında kalır.
- **Kod `pdd-run` dışında değiştiyse** (elle düzeltme, hızlı deneme), iş bitince `pdd-decide kod` ile dokümana ve prompta geri yansıtılmasını önerin.
- **Promptlar kendine yeter.** Prompt gövdesine doküman referansı ("bkz. 04-database-design.md") yazmayın.

| Skill | Ne zaman |
|---|---|
| `pdd-init` | Kurulum, doküman taslakları, onay |
| `pdd-decide` | Karar değişikliği (sohbet, kod ya da prompt çıktısından) |
| `pdd-compile` | Dokümanlardan prompt derleme ve güncelleme |
| `pdd-run` | Prompt → kod → doğrulama → günlük |
| `pdd-lint` | Tutarlılık denetimi |

Skill'ler `.agents/skills/pdd-*` altındadır. Claude Code'da `/pdd-init`, `/pdd-decide`, `/pdd-compile`, `/pdd-run`, `/pdd-lint` komutlarıyla çağrılır.
