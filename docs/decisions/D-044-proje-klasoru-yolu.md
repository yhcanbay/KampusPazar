---
id: D-044
baslik: Proje, yolunda Türkçe karakter olmayan bir klasörde durur
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (P-01'in denenmesi)
etkilenen_idler: [ARCH-013]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 14 -> 15
yerine_gectigi: null
yerine_gecen: null
---

# D-044 — Proje, yolunda Türkçe karakter olmayan bir klasörde durur

## Bağlam

P-01'in kurulum adımları geçici bir kopyada denendi. Kopya `Yazılım` adlı bir klasördeyken `flutter build apk --release` tamamlanmadı; aynı proje Türkçe karaktersiz bir yolda derlendi.

## Önceki durum

Tanımlı değildi. Proje `C:\Yazılım\KampusPazar` klasöründedir.

## Karar

Deponun tam yolunda Türkçe ya da başka ASCII dışı karakter bulunmaz (ör. `C:\Projeler\KampusPazar`). Geliştirici bunu P-01'den önce sağlar; kök kurulum kılavuzu da aynı şartı yazar.

## Gerekçe

Android derleme eklentisi Windows'ta böyle yolları reddeder. Dart derleyicisi de bu yoldaki dosyayı okuyamaz.

## Değerlendirilen seçenekler

- **`android.overridePathCheck=true` ile denetimi kapatmak:** Denendi; eklentinin denetimi geçilir, ama Dart derleyicisi "Unable to read file" hatasıyla durur.
- **Klasörü taşımak (seçilen):** Ek ayar gerektirmez.

## Etkiler

- **Dokümanlar:** [03-technical-architecture.md](../03-technical-architecture.md) → 1 (Ortak başlangıç) ve 6 (ARCH-013 adım tablosu); [RUNBOOK.md](../RUNBOOK.md) → 1; [TODO.md](../TODO.md).
- **Promptlar:** P-00 (7 → 8), P-01 (7 → 8), P-20 (6 → 7). `03`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** Henüz kod üretilmedi; yeniden üretilecek kod yok.
