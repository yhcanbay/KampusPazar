---
tur: modul
id: MOD-ECONOMY
durum: onayli
rev: 6
son_karar: D-068
guncelleme: 2026-12-28
---

# MOD-ECONOMY — Kredi ekonomisi

> Kredinin üretilmesini, el değiştirmesini ve yakılmasını tek ve denetlenebilir bir yerden yönetir.

## 1. Amaç ve kapsam

- **Kapsam içi:** bakiye, defter, emanet hareketleri, ekonomi ayarları, admin düzeltmesi, denetim eşitliği
- **Kapsam dışı:** gerçek para; kredinin paraya ya da paranın krediye çevrilmesi

## 2. Gereksinimler

FR-020, FR-021, FR-022, FR-023, FR-024, FR-025

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-WALLETS | `balance` | R; yazma yalnız fonksiyonla |
| DM-POINT-LEDGER | her hareketin kaydı | R; ekleme yalnız fonksiyonla |
| DM-ESCROWS | tutulan kredi ve yakılan kesinti toplamı | R; yazma yalnız fonksiyonla |
| DM-ECONOMY-SETTINGS | oran, limit ve süreler | R U |

## 4. Ekranlar ve akış

- Kullanıcı bakiyesini, emanette bekleyen toplam kredisini ve kredi hareketlerini görür.
- Admin ekonomi ayarlarını görür, değerini değiştirir; yeni değer sonraki işlemlerde kullanılır.
- Admin bir kullanıcıya gerekçe yazarak kredi ekler ya da ondan kredi çıkarır.
- Admin istatistik ekranında denetim eşitliğini görür.

**Ekranlar:** SCR-020 Kredi hareketleri · SCR-025 Ekonomi ayarları

## 5. İş kuralları

İlan fiyatı 1–2.147.483.647 kredidir. Bakiye ve saklanan işlem tutarları PostgreSQL `int`, bakiye 0–2.147.483.647 aralığındadır. Kredi farkı, toplama, çarpım ve işaret değiştirme işlemlerinde girdiler önce `bigint` olur. Düzenleme, bonus, ödül, iade ve aktarımda yeni bakiye cüzdan kilidi altında hesaplanır. Sonuç negatifse `insufficient_balance`, `int` üst sınırını aşarsa `credit_limit_exceeded` verilir. Taşma halinde bakiye, hareket, emanet, rezervasyon, bulmaca ve diğer işlem kayıtları bir bütün olarak geri alınır. `int` sınırı denetlemeden dar türe dönüşüm yapılmaz. Kullanıcı metni "Kredi tutarı desteklenen sınırı aşıyor."

- Kredi yalnız bonus, oyun, seri ve artı yönlü admin düzeltmesiyle üretilir; yalnız kesinti ve eksi yönlü admin düzeltmesiyle yakılır.
- Her bakiye değişikliği tam bir defter satırı oluşturur.
- Uygulama bağlantı rolleri (`anon`, `authenticated`, `service_role`) bakiye, defter ve emanet tablolarına doğrudan ekleme, güncelleme, silme veya tabloyu boşaltma yapamaz. Yazmayı yalnız yetkili `SECURITY DEFINER` fonksiyonları yapar. Defter satırına güncelleme veya silme yapan uygulama fonksiyonu yoktur.
- Her ekonomi ayarının alt ve üst sınırı vardır. Açılmış rezervasyonlar açıldıkları andaki kesinti oranıyla tamamlanır.
- Bakiye eksiye düşecekse işlemin tamamı reddedilir.
- Admin düzeltmesinin gerekçesi 1–200 karakterdir; kullanıcı gerekçeyi kredi hareketlerinde görür.
- Admin istemcisi, gönderimden önce hedefi, işlem anahtarını, işaretli tutarı ve kırpılmış gerekçeyi admin kimliğine bağlı olarak cihazın özel alanında saklar ve oturumun ortak durumuna alır. Kayıt, kesin sonuç gelene kadar pencere kapanışından ve uygulamanın yeniden başlamasından etkilenmez. Pencere yeniden açıldığında bu anahtarla durum sorgulanır. Sonuç belirsizken tutar ve gerekçe kilitli kalır. Kullanıcı yalnız ilk içerikle aynı anahtarı yeniden gönderebilir ve aynı hedefe ayrı düzeltme başlatamaz.
- Ekonomi ayarları yedi sabit anahtardır; uygulamadan ayar eklenmez ve silinmez.

## 6. Backend iletişimi

- Okuma: bakiye ve defter, RLS ile yalnız kendi kayıtları.
- Fonksiyonlar: `admin_adjust_balance(user_id, amount, note, request_id)` ve `get_admin_adjustment_status(request_id, user_id)`, `update_economy_setting(key, value)`.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Bakiye ve defter okuma | tümü | kendi | kendi | SEC-006 |
| Emanet okuma | taraf olduğu ve itirazlı olanlar | taraf olduğu ve itirazlı olanlar | taraf olduğu | SEC-030 |
| Bakiye, defter ve emanet yazma | yalnız fonksiyon | yalnız fonksiyon | yalnız fonksiyon | SEC-007 |
| Ekonomi ayarı değiştirme | ✓ | ✗ | ✗ | SEC-008 |
| Kredi düzeltme | ✓ | ✗ | ✗ | SEC-014 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Bakiye yetersiz | İşlem bütünüyle geri alınır |
| Gerekçesiz admin düzeltmesi | Reddedilir |
| Admin düzeltmesinde hedef kullanıcı boş ya da yok | Reddedilir |
| Yetkisiz yazma denemesi | Reddedilir |
| Bakiye hiç okunamadı | Kredi hareketleri ekranında hata ve "Tekrar dene" görünür; bakiyeyi gösteren öteki yerlerde kredi bilgisi yazılmaz |

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS → emanete alma, iade ve aktarım.
- MOD-GAMES → oyun ödülü ve seri bonusu.
- MOD-AUTH → başlangıç bonusu.

## 10. Test senaryoları

- [ ] Karma bir senaryonun sonunda denetim eşitliği sağlanır
- [ ] Öğrenci kendi bakiyesini doğrudan güncelleyemez; başkasının bakiyesini okuyamaz
- [ ] Değişen ayar yalnız sonraki işlemleri etkiler
