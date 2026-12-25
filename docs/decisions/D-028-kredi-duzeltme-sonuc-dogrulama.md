---
id: D-028
baslik: Zaman aşımından sonra kredi düzeltmesini doğrula
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [ARCH-009, ARCH-010, FR-025, SEC-014, DM-POINT-LEDGER, SCR-027, MOD-ECONOMY, MOD-ADMIN]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 13 -> 14
  - docs/03-technical-architecture.md: 5 -> 6
  - docs/04-database-design.md: 10 -> 11
  - docs/05-ui-ux-guidelines.md: 20 -> 21
  - docs/modules/economy.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-028 — Zaman aşımından sonra kredi düzeltmesini doğrula

## Bağlam

Bir düzeltmenin yanıtı kaybolduğunda pencereyi kapatıp açmak ikinci işlem anahtarı oluşturabiliyordu. Farklı hedeflere aynı anahtarla gelen eşzamanlı istekler ayrı cüzdan kilitleri alabiliyordu.

## Karar

Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz.

Sonuç sorgulanırken "Düzeltme denetleniyor." gösterilir. İşlem defterde bulunursa güncel bakiye yüklenir, düzeltme penceresi kapanır ve "Kredi düzeltildi." gösterilir. Bulunmazsa veya bağlantı kurulamazsa "Önceki düzeltmenin sonucu doğrulanamadı." ve [Tekrar dene] gösterilir. [Tekrar dene] ilk hedef, tutar, gerekçe ve işlem anahtarını gönderir. [Geri dön] pencereyi kapatır, bekleyen işlemi korur. Sunucudan kesin ret alındığında ilgili hata gösterilir ve yeni düzeltmeye izin verilir. Yetkili fonksiyon aynı anahtarlı işlemleri hedef cüzdanı kilitlemeden önce sıraya alır. Aynı içerik güncel bakiyeyi döner. Farklı içerik `state_changed` ile reddedilir.

Bekleyen kayıtlar Android'in uygulamaya özel dosya alanında, Java `android.util.AtomicFile` ile tutulur. Yalnız aktif admin kimliğine ait kayıtlar yüklenir. Saklama anahtarı admin ve hedef kimliği çiftidir. Yazma işlemi tamamlanmadan RPC gönderilmez, yazma reddedilirse genel hata gösterilir. Kayıt ve gerekçesi loglanmaz. D-022’deki pencere açılışında anahtar üretme kuralı, bekleyen işlem bulunmayan pencere için uygulanır.

## Etkiler

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [03-technical-architecture.md](../03-technical-architecture.md), [04-database-design.md](../04-database-design.md), [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md), [economy.md](../modules/economy.md).
- Promptlar P-00, P-06, P-15, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
