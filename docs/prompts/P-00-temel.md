---
id: P-00
baslik: Temel bağlam ve kodlama kuralları
durum: taslak
rev: 0
kod_uretir: hayir         # temel prompt kod üretmez; kod_rev kullanılmaz
kod_rev: 0
son_karar: null
kaynaklar:
  - docs/01-project-overview.md@0
  - docs/03-technical-architecture.md@0
  - docs/05-ui-ux-guidelines.md@0
kapsar: []                # derlerken ARCH-###, UX-### ve ilgili NFR-### kimlikleriyle doldurulur
onkosul: []
cikti_dosyalari: []
---

# P-00 — Temel bağlam ve kodlama kuralları

<!--
Bütün promptların önkoşulu. Her çalıştırmada modül promptundan ÖNCE verilir.
Proje genel bakışının özeti, teknoloji yığını, klasör yapısı ve ARCH kurallarını içerir.
Modül promptları bu bilgileri tekrar etmez, "P-00'a uy" der.
Bu prompt kod üretmez; kod_rev alanı kullanılmaz. Kurulum için ayrı bir P-01 yazılır.
-->

<!-- PROMPT:BASLANGIC -->

## Proje

<01'den derlenmiş 5–10 satırlık özet: ne, kim için, ana modüller, kapsam dışı.>

## Teknoloji yığını

<Sürümleriyle birlikte. Her paket için: adı, sürümü, ne için kullanıldığı.>

## Klasör yapısı ve katmanlar

<Ağaç + bağımlılık yönü + hangi katman neyi çağırabilir.>

## Mimari ve kodlama kuralları

<ARCH-### kurallarının tam metni, kimlikleriyle.>

## Tasarım tokenları

Bütün ekranlar yalnız bu tokenları kullanır; kodda sabit renk / ölçü yazılmaz.

| Token | Değer | Kullanım |
|---|---|---|
| `color.primary` | `#______` | Birincil eylemler, seçili öğe |
| `color.error` | `#______` | Hata metni ve kenarlığı |
| `text.title` | <yazı tipi, boyut, kalınlık> | Ekran başlıkları |
| `space.md` | <ölçü> | Bileşenler arası varsayılan boşluk |
| `radius.md` | <ölçü> | Kart ve giriş alanı köşeleri |

## Ortak bileşenler

| Bileşen | Görünüm | Durumlar | Davranış |
|---|---|---|---|
| `CMP-BUTTON-PRIMARY` | <yükseklik, köşe, renk tokenları, yazı tokenı> | normal · basılı · pasif · yükleniyor (metin yerine spinner) | <çift tıklama engeli vb.> |
| `CMP-TEXT-FIELD` | <etiket konumu, kenarlık, hata metni yeri> | normal · odak · hata · pasif | <hata ne zaman gösterilir> |

## Ortak arayüz kuralları

<UX-### kurallarının tam metni: yükleniyor / boş / hata durumları, duyarlılık kırılma noktaları, form davranışı, ortak metinler ("Tekrar dene", ağ hatası mesajı).>

## Çalışma kuralları

- Bu belgede ya da görev promptunda yazmayan bir özelliği ekleme; gerekli görüyorsan öner, uygulama.
- Belirsiz bir noktada varsayım yapman gerekirse varsayımı raporunda açıkça yaz.
- Görev promptunun "Çıktı" bölümünde sayılmayan dosyaları değiştirme; değiştirmen gerekiyorsa nedenini raporla.
- Bitince analiz ve test komutlarını çalıştır, sonuçlarını raporla.

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|

## Çalıştırma günlüğü

Bu prompt tek başına çalıştırılmaz.
