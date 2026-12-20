---
tur: modul
id: MOD-CHAT
durum: taslak
rev: 0
son_karar: null
guncelleme: 2026-12-20
---

# MOD-CHAT — Sohbet

> Rezervasyonu olan iki öğrencinin uygulama içinde anlaşmasını sağlar.

## 1. Amaç ve kapsam

- **Kapsam içi:** birebir sohbet, canlı mesajlar, sistem mesajları, okunmamış sayısı, mesaj silme
- **Kapsam dışı:** rezervasyonsuz sohbet, grup sohbeti, dosya ve görsel, sesli ve görüntülü görüşme

## 2. Gereksinimler

FR-050, FR-051, FR-052, FR-053, FR-054, FR-055

## 3. Veri

| Varlık | Bu modüldeki kullanımı | İşlemler |
|---|---|---|
| DM-CONVERSATIONS | kişi çifti başına tek kayıt; son okuma zamanları | R; açma yalnız rezervasyonla |
| DM-MESSAGES | metin ve sistem mesajları | C R; silme `deleted_at`, kaldırma `removed_at` ile |
| DM-BOOKINGS | sohbetteki rezervasyon kartı | R |
| DM-BLOCKS | salt okunur kontrolü | R |

## 4. Ekranlar ve akış

1. İlk başvuruda sohbet açılır ve bir sistem mesajı düşer.
2. Sohbet listesi son mesaja göre sıralanır ve okunmamış sayısını gösterir.
3. Sohbet ekranında mesajlar canlı gelir; rezervasyon kartına dokununca rezervasyon detayı açılır.

**Ekranlar:** SCR-013 Sohbetler · SCR-014 Sohbet

## 5. İş kuralları

- İki kişi arasında her zaman tek sohbet vardır.
- Sistem mesajlarını yalnız backend yazar.
- Engelleme olunca sohbet iki taraf için de salt okunur olur; engel kalkınca yeniden açılır.
- Gönderenin sildiği mesajın yerinde "Bu mesaj silindi", moderatörün kaldırdığının yerinde "Bu mesaj kaldırıldı" görünür. Metin taraflara gönderilmez; moderatör itirazda ve şikâyette görür.

## 6. Backend iletişimi

- Mesaj okuma ve yazma: RLS ile yalnız katılımcılar.
- Canlı mesajlar: Supabase Realtime (Postgres Changes).
- Sohbet açılınca en yeni 30 mesaj gelir; eskiler 30'ar yüklenir.

## 7. Yetki

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT | Kural |
|---|---|---|---|---|
| Mesaj okuma | katılımcı olduğu, itirazlı sohbet, şikâyet edilen mesaj | katılımcı olduğu, itirazlı sohbet, şikâyet edilen mesaj | katılımcı olduğu | SEC-005 |
| Mesaj yazma | katılımcı olduğu | katılımcı olduğu | katılımcı olduğu | SEC-015 |

## 8. Hata yönetimi ve validasyon

| Durum | Sistem davranışı |
|---|---|
| Boş ya da 2000 karakterden uzun mesaj | Gönderilmez |
| Engelleme varken mesaj | Reddedilir |
| Katılımcı olmayanın okuma denemesi | Sonuç dönmez |

Kullanıcıya gösterilecek metinler karara bağlanmadı.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS → sohbeti açar ve sistem mesajlarını üretir.
- MOD-NOTIFICATIONS → yeni mesaj bildirimi.
- MOD-MODERATION → engelleme, mesaj şikâyeti, itiraz incelemesi.

## 10. Test senaryoları

- [ ] Aynı iki kişinin ikinci rezervasyonu yeni sohbet açmaz
- [ ] Katılımcı olmayan öğrenci mesajları okuyamaz
- [ ] Engellemeden sonra iki taraf da yazamaz
- [ ] Silinen mesaj iki tarafta da "Bu mesaj silindi" görünür
