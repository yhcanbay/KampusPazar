---
id: D-048
baslik: Ortak bileşenlerin yazı biçimleri onaylı çizimlerden alınır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (P-02'nin incelenmesi)
etkilenen_idler: [CMP-BUTTON-PRIMARY, CMP-INPUT, CMP-SEGMENT, CMP-MESSAGE, UX-001, UX-006]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 30 -> 31
yerine_gectigi: null
yerine_gecen: null
---

# D-048 — Ortak bileşenlerin yazı biçimleri onaylı çizimlerden alınır

## Bağlam

P-02 kodlanmadan önce incelendi. Hata metni, yardım metni, sayaç, seçim düğmeleri, onay penceresi, boş durum ve kısa mesajın yazı biçimi promptta yoktu. Pasif düğme için yazan "%40 saydamlık" iki türlü okunuyordu.

## Önceki durum

Bu yerlerde yalnız renk ya da yerleşim yazıyordu.

## Karar

- **Giriş alanı:** yatay iç boşluk `space.md`; yardım metni ve sayaç `text.note`; hatada 2 birimlik çerçeve, 18 birimlik simge ve `text.note` hata metni. Göz simgesinin ekran okuyucu adı "Şifreyi göster" ya da "Şifreyi gizle"dir.
- **Yan yana seçim düğmeleri:** `text.secondary`.
- **Onay penceresi:** soru `text.item` `color.primary`, açıklama `text.body`, yan yana iki eşit düğme.
- **Boş durum:** `text.body`, sola hizalı, araları `space.md`, ikincil düğme.
- **Yükleme hatası:** "Tekrar dene" düğmesi ikincildir.
- **Kısa mesaj:** `text.body`.
- **Pasif düğme:** %40 opaklık.

## Gerekçe

Onaylı ekran çizimleri bu biçimleri gösterir; kısa mesajın ve yükleme hatasının çizimi yoktur. Biçim yazmayınca prompt her çalıştırmada farklı görünüm üretebilir.

## Değerlendirilen seçenekler

- **Pasif düğmede %60 opaklık:** Etkin düğmeyle karışması daha kolaydır.
- **Biçimi kodlayana bırakmak:** Ekranlar arasında tutarsızlık doğurur.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 2: CMP-BUTTON-PRIMARY, CMP-INPUT, CMP-SEGMENT, CMP-MESSAGE; 3: UX-001, UX-006. [TODO.md](../TODO.md).
- **Promptlar:** P-00 (8 → 9), P-02 (6 → 7). `05`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** Yeniden üretilecek kod yok.
