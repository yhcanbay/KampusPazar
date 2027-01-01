---
id: D-123
baslik: İstatistik sayılarına bütün kayıtlar girer
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-17'nin okunması
etkilenen_idler: [FR-081]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 32 -> 33
yerine_gectigi: null
yerine_gecen: null
---

# D-123 — İstatistik sayılarına bütün kayıtlar girer

## Bağlam

İstatistikler ekranındaki üç sayının kapsamı başka ekranlarda görünenden farklı olabilir:

- Moderasyon ekranı aynı içerik hakkındaki şikâyetleri tek satırda toplar.
- E-posta kodunu hiç girmemiş kişinin de profili vardır.
- Askıdaki kişinin ilanı kimseye listelenmez, ama durumu `active` kalır.

## Önceki durum

Sayılar yalnız durum adlarıyla yazıyordu (`active` ilan, `open` şikâyet); bu üç durumun sayılıp sayılmadığı açıkça yazılı değildi.

## Karar

- Her açık şikâyet ayrı sayılır; aynı içerik hakkındakiler birleştirilmez.
- Kullanıcı sayısına doğrulanmamış ve askıdaki hesaplar da girer.
- İlan sayısına askıdaki kişinin `active` ilanı da girer.

## Gerekçe

Ekran sistemdeki bütün kayıtları gösterir; her sayı, tablodaki satır sayısıyla doğrudan karşılaştırılabilir.

## Değerlendirilen seçenekler

- **Şikâyeti Moderasyon ekranındaki gibi içerik başına saymak:** İki ekran aynı sayıyı gösterirdi, ama kaç kişinin şikâyet ettiği görünmezdi.
- **Doğrulanmamış hesapları ve askıdakilerin ilanlarını saymamak:** Yalnız kullanılan hesaplar ve görünen ilanlar sayılırdı.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-081.
- **Promptlar:** P-17 (5 → 6).
- **Kod:** `20261231000300_stats.sql`, `130_stats.sql`.
