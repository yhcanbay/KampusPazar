---
id: D-069
baslik: Açık pencerede işlem hatası pencerenin içinde gösterilir
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-06
etkilenen_idler: [UX-007, CMP-SHEET, CMP-MESSAGE]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 38 -> 39
yerine_gectigi: null
yerine_gecen: null
---

# D-069 — Açık pencerede işlem hatası pencerenin içinde gösterilir

## Bağlam

Ekonomi ayarları ekranında değer, alttan açılan bir pencerede kaydedilir. Sunucu reddederse pencere açık kalır. Kısa mesaj ekranın altında çıktığı için pencerenin arkasında kalıyor ve hiç görünmüyordu (360 × 800'de mesaj 730–800, pencere 565–800 arasındadır).

## Önceki durum

UX-007, düğmeyle başlatılan her işlemin hatasını CMP-MESSAGE ile gösteriyordu; açık pencere için ayrı bir kural yoktu.

## Karar

İşlem açık bir CMP-SHEET içinden başlatıldıysa ve pencere hatadan sonra açık kalıyorsa hata, kısa mesaj yerine pencerenin içinde, düğmelerin hemen üstünde gösterilir. Görünüm alan hatasıyla aynıdır: 18 birimlik hata simgesi ve `text.note` `color.error` metin. Hata yeni denemede kalkar. Pencere kapanıyorsa hata kısa mesajla gösterilir.

## Gerekçe

Kullanıcı işlemin neden olmadığını, bastığı düğmenin yanında görür. Giriş ekranı da düğmenin üstünde aynı görünümü kullanır; yeni bir bileşen gerekmez.

## Değerlendirilen seçenekler

- **Kısa mesajı pencerenin üstüne taşımak:** Kural tek kalır; mesaj yazılan alanı ya da düğmeleri kapatır ve 4 saniye sonra kaybolur.
- **Hatada pencereyi kapatmak:** Mesaj görünür; kullanıcının yazdığı kaybolur.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 3: UX-007.
- **Promptlar:** P-00 (12 → 13). `05` dokümanından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; onlar UX-007'yi P-00'dan kullanır. Kaynak sürümleri güncellendi.
- **Kod:** P-06'nın ayar penceresi bu kurala göre yazıldı; değişiklik gerekmez.
