---
id: D-###
baslik: <Kısa, eylem bildiren başlık>
tarih: YYYY-MM-DD
durum: kabul               # kabul | yerine-gecti | reddedildi
karar_veren: <kişi / rol>  # ajan önerisi kullanıcı onaylamadan karar olmaz
kaynak: <sohbet YYYY-MM-DD | git diff <sha> | toplantı notu | prompt çalıştırması P-##>
etkilenen_idler: [FR-###, SEC-###]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 3 -> 4
yerine_gectigi: null       # bu karar eski bir kararı geçersiz kılıyorsa: D-###
yerine_gecen: null         # bu kararı sonradan geçersiz kılan: D-###
---

# D-### — <Başlık>

## Bağlam

Neden bu konu açıldı? Hangi sorun, hangi çıktı, hangi ihtiyaç?

## Önceki durum

Dokümanlarda daha önce ne yazıyordu? (Yeni bir konuysa: "Tanımlı değildi.")

## Karar

Tek, net cümle. Ardından gerekli ayrıntılar.

## Gerekçe

Neden bu seçenek?

## Değerlendirilen seçenekler

- **A —** … (artı / eksi)
- **B —** … (artı / eksi)

## Etkiler

- **Dokümanlar:** hangi bölüm nasıl değişti
- **Promptlar:** pdd-compile tarafından güncellenenler (P-##: rev x → y)
- **Kod:** yeniden üretilmesi gereken / elle değiştirilmiş kısımlar
