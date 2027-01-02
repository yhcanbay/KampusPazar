---
id: D-130
baslik: Teslimdeki ekran karşılaştırması P-20'nin çalıştırma günlüğüne yazılır
tarih: 2027-01-02
durum: yerine-gecti
karar_veren: proje sahibi
kaynak: sohbet 2027-01-02, P-20'nin okunması
etkilenen_idler: [NFR-002, ARCH-013]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 25 -> 26
yerine_gectigi: null
yerine_gecen: D-131
---

# D-130 — Teslimdeki ekran karşılaştırması P-20'nin çalıştırma günlüğüne yazılır

## Bağlam

P-20'nin 46. kabul maddesi, %100 ve %130 yazı ölçeğindeki ekran karşılaştırmasının kaydedilmesini istiyor; kaydın yeri yazmıyordu.

## Önceki durum

Tanımlı değildi. P-20'nin çıktı listesinde ekran görüntüsü için bir dosya ya da klasör yoktu.

## Karar

Karşılaştırmanın sonucu, ekran kimliği (SCR-###), yazı ölçeği ve sonuçla P-20'nin çalıştırma günlüğüne yazılır. Ekran görüntüleri depoya eklenmez.

## Gerekçe

Çalıştırma günlüğü zaten her promptun doğrulama kaydıdır; çıktı listesi ve depo büyümez.

## Değerlendirilen seçenekler

- **Görüntüleri `docs/` altında bir klasöre koymak:** Kanıt daha görünür olur; çıktı listesi değişir, depo büyür.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 6, geliştiricinin yapacakları tablosunun P-20 satırı.
- **Promptlar:** P-20 (8 → 9, D-129 ile aynı revizyon).
- **Kod:** P-20 ile yazılır.
