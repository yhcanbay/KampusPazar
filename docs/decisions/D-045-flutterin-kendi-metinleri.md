---
id: D-045
baslik: Flutter'ın kendi metinleri Türkçe yazılır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (P-01'in denenmesi)
etkilenen_idler: [UX-011]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 27 -> 28
yerine_gectigi: null
yerine_gecen: null
---

# D-045 — Flutter'ın kendi metinleri Türkçe yazılır

## Bağlam

P-01'deki yerelleştirme adımı denendiğinde metin menüsünde "Share" İngilizce kaldı ve Flutter, `tr_TR` dilinin bütün yerelleştirme sınıflarınca desteklenmediğini hata olarak bildirdi.

## Önceki durum

Metinlerin listesi yalnız P-01'deydi; dokümanlarda tanımlı değildi. Listede "Paylaş" ile alttan açılan pencerenin ve yenileme göstergesinin ekran okuyucu metinleri yoktu.

## Karar

Flutter'ın kendiliğinden gösterdiği ya da ekran okuyucuya söylediği metinler UX-011'deki listeyle Türkçe yazılır. Cupertino yerelleştirmesi de `tr_TR` dilini destekler.

## Gerekçe

Uygulama yalnız Türkçedir (NFR-001). İkinci yerelleştirme sınıfı olmadan widget testleri geçmez.

## Değerlendirilen seçenekler

- **`flutter_localizations` paketini eklemek:** Bütün metinler hazır gelir; paket listesinde yoktur.
- **Metinleri uygulamanın kendi sınıfında yazmak (seçilen):** Yalnız uygulamanın kullandığı bileşenlerin metinleri yazılır.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 3: UX-011 eklendi.
- **Promptlar:** P-01 (7 → 8). `05`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** Henüz kod üretilmedi; yeniden üretilecek kod yok.
