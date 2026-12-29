---
tur: modul
id: MOD-BOOKINGS
durum: onayli
rev: 5
son_karar: D-077
guncelleme: 2026-12-29
---

# MOD-BOOKINGS — Rezervasyonlar

> Başvurudan kredinin aktarılmasına kadar iki öğrenci arasındaki işi güvenli biçimde yürütür.

## 1. Amaç ve kapsam

- **Kapsam içi:** başvuru, kabul, ret, iptal, teslim, onay, otomatik tamamlama, itiraz, değerlendirme
- **Kapsam dışı:** yardımın kendisi (uygulama dışında yapılır)

## 2. Gereksinimler

FR-040, FR-041, FR-042, FR-043, FR-044, FR-045, FR-046

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-BOOKINGS | rezervasyon ve durumu | R; yazma yalnız fonksiyonla |
| DM-ESCROWS | emanetteki kredi | R; yazma yalnız fonksiyonla |
| DM-REVIEWS | karşılıklı değerlendirme | C R |
| DM-LISTINGS | fiyat, kapasite, sahip | R |

## 4. Ekranlar ve akış

**Teklif ilanı**

1. Öğrenci başvurur; kredi bakiyesinden düşer ve emanete alınır.
2. İlan sahibi kabul eder ya da reddeder; ret durumunda kredi iade edilir.
3. İlan sahibi (satıcı) yardımı verir ve "tamamlandı" der.
4. Başvuran (alıcı) "yardımı aldım" diye onaylar; kredi kesintiyle aktarılır. 48 saat yanıt yoksa otomatik tamamlanır.
5. İki taraf birbirini değerlendirir.

**Talep ilanı**

1. Yardım etmek isteyen başvurur; kredi hareketi olmaz.
2. İlan sahibi (alıcı) birini kabul eder; kredi o anda emanete alınır, ilan kapanır ve diğer başvurular otomatik reddedilir.
3. Sonrası teklif ilanıyla aynıdır; satıcı başvurandır. İş iptal edilirse ilan sahibi ilanı yeniden açabilir.

**İtiraz**

1. Alıcı, satıcı işi yapmadığında ya da teslimden sonra nedenini yazarak itiraz eder.
2. Rezervasyona taraf olmayan bir moderatör ya da admin iki taraf arasındaki sohbetin tamamını görür, gerekçe yazar ve krediyi aktarır ya da iade eder.

**Ekranlar:** SCR-011 Rezervasyonlarım · SCR-012 Rezervasyon detayı

## 5. İş kuralları

- Alıcı ve satıcı ilan türünden belirlenir ve rezervasyon boyunca değişmez.
- Emanet, iade ve aktarım rezervasyon açıldığındaki fiyat ve kesinti oranı üzerinden yapılır.
- Teklif ilanında kabul ile kapasite düzenlemesi aynı ilan kilidini kullanır. `accepted` ve `delivered` sayı toplamı kapasiteyi aşamaz.
- Başvuru, başvuranın ekranında gördüğü fiyatla gönderilir; ilanın fiyatı bu arada değiştiyse başvuru açılmaz.
- Kabulden önce başvuran vazgeçebilir; kabulden sonra yalnız satıcı iptal edebilir. Başvuran vazgeçerken başvurusu kabul edildiyse durumun değiştiği söylenir ve ekran yenilenir.
- Taraflardan biri askıya alınırsa bekleyen ve kabul edilmiş işler iade edilerek iptal olur; teslim edilmiş işler normal akışla biter.
- İade kesintisizdir; kesinti yalnız `completed` olduğunda uygulanır ve emanet kaydında saklanır.
- Moderatörün kaldırdığı değerlendirme gizlenir ve puan ortalamasına girmez. Gönderilen değerlendirme değiştirilemez.
- İtiraz nedenini ve karar gerekçesini iki taraf da görür.
- Aynı kişinin aynı ilanda tek bir açık rezervasyonu olabilir.

## 6. Backend iletişimi

- Fonksiyonlar: `apply_booking`, `accept_booking`, `reject_booking`, `cancel_booking`, `mark_delivered`, `confirm_received`, `open_dispute`, `resolve_dispute`.
- Zamanlanmış görev: otomatik tamamlama, saatte bir. Hata alan iş ötekileri durdurmaz; sonraki çalışmada yeniden denenir.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Başvuru, kabul, ret, iptal, teslim, onay, itiraz açma | yalnız taraf olduğu | yalnız taraf olduğu | yalnız taraf olduğu | SEC-003 |
| Değerlendirme yazma | tarafı olduğu tamamlanmış iş | tarafı olduğu tamamlanmış iş | tarafı olduğu tamamlanmış iş | SEC-020 |
| İtiraz çözme | taraf olmadığı | taraf olmadığı | ✗ | SEC-004 |
| Rezervasyon ve emanet okuma | taraf olduğu ve itirazlı olanlar | taraf olduğu ve itirazlı olanlar | taraf olduğu | SEC-030 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Bakiye yetersiz | Teklif ilanında başvuru, talep ilanında kabul reddedilir |
| İlanın fiyatı başvuranın gördüğünden farklı | Başvuru reddedilir; ekran yeni krediyle yenilenir |
| Kapasite dolu | Kabul reddedilir |
| Kendi ilanına ya da engelli kişinin ilanına başvuru | Reddedilir |
| Geçersiz durum geçişi | Reddedilir; hiçbir kayıt değişmez |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-LISTINGS → fiyat, kapasite ve sahip bilgisi.
- MOD-ECONOMY → emanet, iade, aktarım ve kesinti.
- MOD-CHAT → ilk başvuruda sohbet açılır, her olay sistem mesajı olur.
- MOD-NOTIFICATIONS → her olay bildirim oluşturur.

## 10. Test senaryoları

- [ ] Teklif ilanı: 30 kredi → satıcıya 27, yakılan 3
- [ ] Talep ilanı: beş başvuruda tek emanet; kabulden sonra diğer dördü reddedilir
- [ ] Moderatör ya da admin, taraf olduğu itirazı çözemez; backend reddeder
- [ ] Ret ve iptalde tam iade
- [ ] Alıcı, kabul edilmiş işi iptal edemez; backend reddeder
- [ ] Satıcı işi yapmazsa alıcı itiraz eder ve `refunded` kararıyla kredisini geri alır
- [ ] Satıcı kendi adına onay veremez; backend reddeder
- [ ] Otomatik tamamlama 48 saatten önce çalışmaz
