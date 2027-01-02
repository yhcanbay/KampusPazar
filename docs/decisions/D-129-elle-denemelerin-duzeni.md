---
id: D-129
baslik: Teslimdeki elle denemeler bir telefon ve bir öykünücüyle yapılır, kayıt adımı tekrarlanmaz
tarih: 2027-01-02
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2027-01-02, P-20'nin okunması
etkilenen_idler: [ARCH-013]
etkilenen_dokumanlar:
  - docs/01-project-overview.md: 4 -> 5
  - docs/03-technical-architecture.md: 24 -> 25
yerine_gectigi: null
yerine_gecen: null
---

# D-129 — Teslimdeki elle denemeler bir telefon ve bir öykünücüyle yapılır, kayıt adımı tekrarlanmaz

## Bağlam

P-20 kodlanmadan önce okunurken üç engel görüldü. Bilgisayara tek telefon bağlı. Elle adımlardaki "gerçek bir okul e-postasıyla kayıt", kayıtlı olmayan ikinci bir gerçek okul adresi istiyor; geliştiricinin adresi zaten kayıtlı ve bulut projesinde veri silinmiyor. Selin ve Kerem hesaplarına cihazlarda giriş gerekiyor; ajan şifreyi ekrana yazmaz.

## Önceki durum

Başarı ölçütü ve P-20'nin elle adımları "iki telefon" istiyordu. İlk elle adım gerçek bir okul e-postasıyla kayıt, kodla doğrulama, 50 kredi ve hoş geldin mesajıydı. Test hesaplarına kimin giriş yapacağı yazmıyordu.

## Karar

- Elle denemeler iki Android cihazla yapılır: bir telefon ve bir Android öykünücüsü (Pixel 7). İkisine de bulut projesine bağlanan aynı yayın APK'sı kurulur.
- Selin ve Kerem hesaplarına cihazlarda geliştirici giriş yapar; ajan şifre yazmaz, girişten sonraki adımları sürer.
- Kayıt, kodla doğrulama ve başlangıç bonusu P-05'te denendiği için P-20'de tekrarlanmaz; elle adımlar sekizdir. Raporda bu adımın neden yapılmadığı yazılır.

## Gerekçe

Tek telefonla iki tarafın canlı davranışı öykünücüyle sınanabilir; öykünücü de bulut projesine gerçek ağ üzerinden bağlanır. Kayıt için ikinci gerçek okul adresi yoktur ve bulutta veri silinmez.

## Değerlendirilen seçenekler

- **İkinci telefon:** Prompt değişmezdi; telefon bulunana kadar elle adımlar bekler.
- **Kayıt için başka bir adres:** İkinci gerçek okul adresi yok.
- **Karşı tarafın işlerini sunucu isteğiyle yapmak:** İki cihazda canlı mesajlaşma adımı tam karşılanmaz.

## Etkiler

- **Dokümanlar:** [01-project-overview.md](../01-project-overview.md) → 2, birinci başarı ölçütü. [03-technical-architecture.md](../03-technical-architecture.md) → 6, geliştiricinin yapacakları tablosunun P-20 satırı.
- **Promptlar:** P-20 (8 → 9). Öteki promptların gövdesi değişmedi; kaynak sürümleri güncellendi.
- **Kod:** P-20 ile yazılır.
