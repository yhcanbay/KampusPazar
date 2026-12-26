---
id: D-043
baslik: Kodlarken öğrenilen dokümana ve prompta geri yazılır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26
etkilenen_idler: []
etkilenen_dokumanlar: []
yerine_gectigi: null
yerine_gecen: null
---

# D-043 — Kodlarken öğrenilen dokümana ve prompta geri yazılır

## Bağlam

P-01 çalıştırılmadan denendiğinde promptta eksikler çıktı. Benzer eksikler ve fikir değişiklikleri her promptta çıkacaktır; hepsini kod yazmadan bulmak mümkün değildir.

## Önceki durum

`pdd-run` eksik bilgide duruyor, sonucu kullanıcıya raporlayıp `pdd-decide` çalıştırmasını öneriyordu. Gövdesi değişen prompt her seferinde `taslak` oluyor, kodu bayat sayılıyordu. Kodlarken alınan kararın prompta ne zaman işleneceği yazılı değildi.

## Karar

Çalıştırma sırasında çıkan eksik ya da yanlış bilgi ve değişen karar, sonraki prompta geçilmeden dokümana ve prompta işlenir. Gövde, baştan beri öyle planlanmış gibi yazılır.

- Kararı kullanıcı verir. Küçük uygulama ayrıntısı dokümana girmez, günlüğe not düşülür.
- Kod aynı çalıştırmada düzeltilir; yeni gövdeye uyuyorsa bayat sayılmaz.
- `aktif` promptta değişen satırlar kullanıcıya gösterilir; onaylarsa prompt `aktif` kalır.
- Neyin ne zaman ve neden değiştiği karar kaydında, revizyon tablosunda ve çalıştırma günlüğünde kalır.

## Gerekçe

Promptlar kod yazıldıkça olgunlaşır ve sonunda projeyi baştan üretebilecek hâle gelir. Geri yazma sona bırakılırsa kararlar unutulur ve sonraki promptlar eski bilgiyle çalıştırılır.

## Değerlendirilen seçenekler

- **Yeni bir skill:** `pdd-decide` ve `pdd-compile` bu işi zaten yapıyor; ikinci bir skill aynı kuralı iki yerde tutardı.
- **Yalnız `CLAUDE.md`'ye yazmak:** Kural hatırlanır, ama adımları ve `kod_rev` ile `durum` değerlerinin ne olacağı belirsiz kalır.
- **Kuralı `PDD.md`'ye, adımları `pdd-run`'a yazmak (seçilen):** `AGENTS.md`'de tek maddelik hatırlatma bulunur.

## Etkiler

- **Dokümanlar:** [PDD.md](../PDD.md) → 2 (kural 8 ve 10) ve 6; [RUNBOOK.md](../RUNBOOK.md) → 5 ve 6; [TODO.md](../TODO.md); kök `AGENTS.md`. `pdd-run`, `pdd-decide` ve `pdd-compile` skill'leri.
- **Promptlar:** Değişmedi.
- **Kod:** Etkilenmez.
