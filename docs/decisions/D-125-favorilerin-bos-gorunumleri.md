---
id: D-125
baslik: Favoriler ekranının boş görünümleri
tarih: 2027-01-01
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-01, P-18'in okunması
etkilenen_idler: [SCR-010]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 81 -> 82
yerine_gectigi: null
yerine_gecen: null
---

# D-125 — Favoriler ekranının boş görünümleri

## Bağlam

- Favoriler ekranının tanımı boş görünümde "ortalı metin" istiyordu. Ortak boş durum kuralı (UX-001), onaylanan çizim ve öteki bütün boş ekranlar sola hizalıdır.
- Listede yalnız yayındaki ilanlar görünür. Favorilerinin hepsi duraklatılmış, kapatılmış ya da başka nedenle görünmeyen kişi de boş liste görür.

## Önceki durum

Tek boş metin vardı: "Henüz favori ilanın yok. Beğendiğin ilanda kalbe dokun, burada görünsün." İlanı favoriye eklemiş kişi de bunu görürdü.

## Karar

- Boş görünüm sola hizalıdır; UX-001'e uyar.
- Kişinin favorisi varsa ama hiçbiri listede görünmüyorsa metin "Favori ilanların şu an yayında değil. Yeniden yayınlanınca burada görünür." olur. Simge ve [İlanlara göz at] aynıdır.

## Gerekçe

Bütün boş ekranlar aynı görünür. Favorisi gizlenen kişi ilanı eklemediğini düşünmez.

## Değerlendirilen seçenekler

- **Boş görünümü ortalamak:** Yalnız bu ekran farklı görünürdü; ortak parçaya ayrı bir seçenek gerekirdi.
- **Tek metin kullanmak:** Ek sorgu gerekmezdi, ama metin favorisi olan kişiye yanlış bilgi verirdi.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-010.
- **Promptlar:** P-18 (7 → 8).
- **Kod:** `favorites_screen.dart`, `favorite_service.dart`.
