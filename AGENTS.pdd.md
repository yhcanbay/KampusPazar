<!--
Bu bölümü pdd-init projenin kök AGENTS.md dosyasına ekler; dosya yoksa oluşturur.
CLAUDE.md yoksa içinde yalnız "@AGENTS.md" yazan bir dosya açar.
-->

## Prompt Driven Development (PDD)

Bu proje PDD ile geliştirilir. Kurallar [`docs/PDD.md`](docs/PDD.md)'dedir; işe başlamadan okuyun. Katalog: [`docs/00-index.md`](docs/00-index.md).

- **Önce prompt, sonra kod.** Promptlar kullanıcıyla konuşularak en ince ayrıntısına kadar hazırlanır. Kodlama son adımdır; ilgili prompt onaylı ve hazır olmadan kod yazmayın.
- **Teknoloji ve paket kararı kullanıcınındır.** Hangi işte hangi paketin kullanılacağı promptta yazar. Promptta yazmayan bir paketi eklemeyin; gerekiyorsa durup sorun.
- **Katmanlar:** Dokümanlar (`docs/01…06`, `docs/modules/`) kararların tutulduğu çalışma katmanıdır; promptlar (`docs/prompts/`) yapay zekâya verilen nihai ve eksiksiz şartnamedir. Değişiklik yönü: karar → doküman → prompt → kod.
- **Onaylı dokümanı doğrudan değiştirmeyin.** Sohbette bir karar değişikliği sezerseniz kullanıcıya `pdd-decide` önerin; kararı kendiniz vermeyin.
- **Kod, promptlardan üretilir.** Bir modülde çalışırken ilgili `docs/prompts/P-##` dosyasını kullanın (`pdd-run`). Promptta olmayan özelliği eklemeyin; öneri olarak raporlayın.
- **Kod önce değiştiyse** (elle düzeltme, hızlı deneme), iş bitince `pdd-decide kod` ile dokümana ve prompta geri yansıtılmasını önerin.
- **Promptlar kendine yeter.** Prompt gövdesine doküman referansı ("bkz. 04-database-design.md") yazmayın.

| Skill | Ne zaman |
|---|---|
| `pdd-init` | Kurulum, doküman taslakları, onay |
| `pdd-decide` | Karar değişikliği (sohbet, kod ya da prompt çıktısından) |
| `pdd-compile` | Dokümanlardan prompt derleme ve güncelleme |
| `pdd-run` | Prompt → kod → doğrulama → günlük |
| `pdd-lint` | Tutarlılık denetimi |

Skill'ler `.agents/skills/pdd-*` altındadır. Claude Code'da `/pdd-init`, `/pdd-decide`, `/pdd-compile`, `/pdd-run`, `/pdd-lint` komutlarıyla çağrılır.
