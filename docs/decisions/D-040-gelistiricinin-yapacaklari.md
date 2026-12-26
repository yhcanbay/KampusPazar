---
id: D-040
baslik: Geliştiricinin elle yapacağı adımlar promptlarda yazılır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26
etkilenen_idler: [ARCH-013]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 12 -> 13
yerine_gectigi: null
yerine_gecen: null
---

# D-040 — Geliştiricinin elle yapacağı adımlar promptlarda yazılır

## Bağlam

Bulut projesini açma, migration'ları gönderme, panel ayarları ve gizli değerler gibi işleri yapay zekâ değil, promptu çalıştıran kişi yapar. Promptları okuyan biri bu işlerin hangisini ne zaman yapacağını tek yerde göremiyordu.

## Önceki durum

Dokümanlarda tanımlı değildi. P-05 ve P-12 kendi adımlarını raporlama maddesinin içinde sayıyordu. Depoyu bulut projesine bağlama adımı hiçbir promptta yoktu; `db push` için yalnız "kullanıcı isteyince" yazıyordu.

## Karar

Elle adımı olan her promptun "Çıktı" bölümünde **Geliştiricinin yapacakları** başlığı bulunur; adımlar "Başlamadan önce" ve "Bitince" diye ikiye ayrılır. Ajan bu adımları kendisi yapmaz: başlangıç adımları eksikse durup sorar, iş bitince kalan adımları hatırlatır.

## Gerekçe

Prompt eksiksiz ve kendine yeterlidir; projeyi yalnız promptlardan uygulayan kişi elle yapacağı işleri de orada görmelidir. `db push` atlanırsa telefondaki uygulama eski veritabanına bağlanır.

## Değerlendirilen seçenekler

- **Ayrı bir çalıştırma kılavuzu (runbook):** Sıra, kurallar ve günlük zaten promptlarda ve `TODO.md`'dedir; ikinci kopya eskir.
- **Yalnız `TODO.md`'ye yazmak:** Promptları okuyan kişi adımları göremez.
- **Promptlarda ayrı başlık (seçilen):** Adım, ait olduğu işin yanında durur.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 6: ARCH-013 ve adım tablosu.
- **Promptlar:** P-00 (6 → 7), P-01 (6 → 7), P-03 (6 → 7), P-04 (5 → 6), P-05 (5 → 6), P-06 (5 → 6), P-07 (7 → 8), P-08 (7 → 8), P-09 (8 → 9), P-11 (6 → 7), P-12 (7 → 8), P-14 (7 → 8), P-15 (6 → 7), P-17 (3 → 4), P-19 (5 → 6), P-20 (5 → 6). P-02 ve P-13'ün gövdesi değişmedi; yalnız kaynak sürümleri güncellendi. Prompt şablonuna başlık eklendi.
- **Kod:** Henüz kod üretilmedi; yeniden üretilecek kod yok.
