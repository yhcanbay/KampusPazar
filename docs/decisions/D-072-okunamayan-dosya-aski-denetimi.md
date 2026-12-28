---
id: D-072
baslik: Okunamayan dosya da askı denetimini başlatır
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28
etkilenen_idler: [ARCH-009, SEC-101]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 19 -> 20
yerine_gectigi: null
yerine_gecen: null
---

# D-072 — Okunamayan dosya da askı denetimini başlatır

## Bağlam

SEC-101, Storage yetki hatasından sonra hesabın denetlenmesini ister. Yerel Storage'da ölçüldü: izinsiz yükleme `403`, okuma izni olmayan dosya ise `404` ("Object not found") döndürüyor. Askıdaki kullanıcı fotoğraf görüntülerken denetim hiç başlamıyordu.

## Önceki durum

Denetim yalnız `401` ve `403` yanıtından sonra yapılıyordu.

## Karar

Storage'ın `404` yanıtı da oturum denetimini başlatır. Hesap etkinse sonuç değişmez: fotoğrafın yerinde baş harfler görünür.

## Gerekçe

Storage, izin verilmeyen dosyanın varlığını gizlemek için `404` döner; istemci bunu silinmiş dosyadan ayıramaz. Gerçekten silinmiş dosyada bedeli tek bir ek istektir.

## Değerlendirilen seçenekler

- **Olduğu gibi bırakmak:** Askı, ekranın sonraki veri isteğinde yine anlaşılır; SEC-101 dosyalar için tam karşılanmaz.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 4: ARCH-009.
- **Promptlar:** P-00 (13 → 14), P-01 (10 → 11), P-07 (9 → 10).
- **Kod:** `guard()` güncellenir; P-07 ile yazılır.
