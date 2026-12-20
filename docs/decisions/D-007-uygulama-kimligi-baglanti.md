---
id: D-007
baslik: Uygulama kimliği ve Supabase bağlantı bilgisi
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [ARCH-012, SEC-102]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-007 — Uygulama kimliği ve Supabase bağlantı bilgisi

## Bağlam

Proje iskeleti için Android uygulama kimliği ve Supabase adresinin nerede duracağı gerekiyordu.

## Önceki durum

Tanımlı değildi.

## Karar

Uygulama kimliği `com.kampusmentor.app`tır. Supabase adresi ve herkese açık anahtar depodaki `frontend/lib/config.dart` dosyasında durur.

## Gerekçe

Herkese açık anahtar gizli değildir; erişimi yetki kuralları sınırlar. Depoyu indiren herkes uygulamayı ek ayar yapmadan derleyebilir.

## Değerlendirilen seçenekler

- **Derlerken parametreyle vermek —** depoda adres bulunmaz; projeyi derleyen herkes ayrıca ayar yapar.
- **Depodaki ayar dosyası —** seçildi.

## Etkiler

- **Dokümanlar:** `03` → 2 klasörler, yeni ARCH-012, 6 komutlar.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
