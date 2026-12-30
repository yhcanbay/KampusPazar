---
id: D-078
baslik: Üniversite ve bölüm süzgeci liste fonksiyonunun parametresidir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-09'un okunması
etkilenen_idler: [MOD-LISTINGS, FR-075, FR-035, DM-LISTINGS]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 23 -> 24
  - docs/03-technical-architecture.md: 21 -> 22
  - docs/04-database-design.md: 27 -> 28
  - docs/modules/listings.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-078 — Üniversite ve bölüm süzgeci liste fonksiyonunun parametresidir

## Bağlam

İlan listesi `get_listed_listings` fonksiyonundan gelir. Üniversite süzgeci, fonksiyonun sonucuna ilan sahibinin alanı üzerinden eklenecekti. Yerel denemede bu sorgu her yazımda `42703` hatası verdi. Defter ekranının "Bölümünden istekler" listesi de aynı yolu kullanıyordu. İlan sahibini getiren `owner:profiles` yazımı da iki tablo arasında favoriler üzerinden ikinci bir yol olduğu için reddedildi (`PGRST201`).

## Önceki durum

Fonksiyonun tek parametresi arama metniydi; üniversite, öteki süzgeçler gibi sorguya ekleniyordu. Üniversite süzgecinin kabul maddesi yoktu.

## Karar

`get_listed_listings`, isteğe bağlı üniversite ve bölüm kimliği alır ve yalnız sahibi orada olan ilanları döner. İlan sorgularında sahip `owner:profiles!owner_id` diye istenir. FR-075'e üniversite süzgecinin kabul maddesi eklenir.

## Gerekçe

Süzgeç sayfalamadan önce, veritabanında uygulanır; 20'şer sayfalar doğru kalır. Denemede İlanlar, Defter ve Favoriler sorgularının üçü de bu biçimle çalıştı.

## Değerlendirilen seçenekler

- **İlanları istemcide süzmek:** Sayfalar eksik satırla gelir ve "sonuç yok" yanlış görünebilir.
- **Fonksiyonun ilanla birlikte sahibin alanlarını da dönmesi:** Dönüş türü tablodan ayrılır; favori ve sahip birleştirmeleri yeniden yazılır.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-075 (AC6). [03-technical-architecture.md](../03-technical-architecture.md) → 4: P-09'un paylaşılan çağrısı. [04-database-design.md](../04-database-design.md) → 4: fonksiyon tablosu. [modules/listings.md](../modules/listings.md) → 6.
- **Promptlar:** P-09 (11 → 12), P-13 (6 → 7). Öteki promptların gövdesi değişmedi; kaynak sürümleri güncellendi.
- **Kod:** P-09 ile yazılır.
