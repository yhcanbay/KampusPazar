---
id: D-042
baslik: Promptları pdd-run olmadan çalıştırmak için kılavuz
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26
etkilenen_idler: []
etkilenen_dokumanlar: []
yerine_gectigi: null
yerine_gecen: null
---

# D-042 — Promptları pdd-run olmadan çalıştırmak için kılavuz

## Bağlam

Promptların hangi sırayla, hangi öteki promptlarla birlikte ve hangi kurallarla verileceği yalnız `pdd-run` skill'inde yazıyordu. Skill'i kullanmayan bir araçla ya da kişiyle proje üretilemiyordu.

## Önceki durum

Tanımlı değildi. D-040'ta ayrı bir runbook, adımları iki yerde tutacağı için seçilmemişti; orada konu yalnız geliştiricinin elle yaptığı adımlardı.

## Karar

`docs/RUNBOOK.md`, promptların `pdd-run` olmadan bir yapay zekâ aracına nasıl verileceğini anlatır: çalıştırma sırası, gönderilecek mesajlar, birlikte okunacak promptlar, yapay zekânın uyacağı kurallar ve günlük kaydı.

## Gerekçe

Proje, kullanılan araçtan bağımsız olarak promptlardan üretilebilmelidir. Kılavuz elle yapılan adımları ve teknik kuralları tekrar etmez; promptlardaki yerlerini gösterir. Böylece D-040'taki eskime sorunu oluşmaz.

## Değerlendirilen seçenekler

- **`docs/prompts/` içine koymak:** Denetim betiği o klasördeki her dosyayı prompt sayar.
- **`docs/RUNBOOK.md` (seçilen):** `PDD.md` ve `TODO.md` ile aynı yerdedir.

## Etkiler

- **Dokümanlar:** yeni [RUNBOOK.md](../RUNBOOK.md); [PDD.md](../PDD.md) → 4 klasör yapısı; [00-index.md](../00-index.md) ve [TODO.md](../TODO.md) içinde bağlantı.
- **Promptlar:** Değişmedi. Bir promptun önkoşulu değişirse kılavuzun 4. bölümündeki tablo da güncellenir.
- **Kod:** Etkilenmez.
