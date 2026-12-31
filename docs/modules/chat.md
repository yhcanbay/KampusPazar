---
tur: modul
id: MOD-CHAT
durum: onayli
rev: 8
son_karar: D-110
guncelleme: 2026-12-31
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
| DM-CONVERSATIONS | kişi çifti başına tek kayıt; son okuma zamanları | R; açma yalnız rezervasyonla, son okuma zamanı yalnız fonksiyonla |
| DM-MESSAGES | metin ve sistem mesajları | C R; silme `deleted_at`, kaldırma `removed_at` ile |
| DM-REMOVED-MESSAGE-TEXTS | silinen mesajın metni | C R; yalnız fonksiyonla |
| DM-BOOKINGS | sohbetteki rezervasyon kartı | R |
| DM-BLOCKS | salt okunur kontrolü | R |

## 4. Ekranlar ve akış

1. İlk başvuruda sohbet açılır ve bir sistem mesajı düşer.
2. Sohbet listesi son mesaja göre sıralanır ve okunmamış sayısını gösterir.
3. Sohbet ekranında mesajlar canlı gelir; rezervasyon kartına dokununca rezervasyon detayı açılır.

**Ekranlar:** SCR-013 Sohbetler · SCR-014 Sohbet

## 5. İş kuralları

- İki kişi arasında her zaman tek sohbet vardır.
- Sistem mesajlarını yalnız backend yazar. Sistem mesajları, silinen ve kaldırılan mesajlar okunmamış sayısına girmez.
- Okunmamış sayısı sohbet satırında, bütün sohbetlerin toplamı Sohbet sekmesinde görünür.
- Okuma sınırı katılımcının ekrana alınmış son mesajının `(created_at, id)` ikilisidir. Sınır yalnız ileri taşınır. Daha yeni alınmamış mesajlar okunmamış kalır. Sohbetin `new_message` bildirimi ancak karşı taraftan sınırın ötesinde okunmamış mesaj kalmayınca okundu olur. Kullanıcı bütün bildirimlerini birden okundu işaretlerse bu bildirim de okundu olur; okuma sınırı ve okunmamış mesaj sayısı değişmez.
- Mesaj, sohbet ekranı öndeyken ve uygulama açıkken okundu sayılır; kullanıcı yukarıda eski mesajları okurken gelen mesaj da okundu sayılır.
- Engelleme olunca sohbet iki taraf için de salt okunur olur; engel kalkınca yeniden açılır.
- Gönderenin sildiği mesajın yerinde "Bu mesaj silindi", moderatörün kaldırdığının yerinde "Bu mesaj kaldırıldı" görünür. Metin taraflara gönderilmez; moderatör itirazda ve şikâyette görür.
- İtirazı inceleyen moderatör ve admin sohbetin tamamını salt okunur açar; mesajların kime ait olduğunu ve silinenleri etiketiyle görür.

## 6. Backend iletişimi

- Mesaj okuma ve yazma: RLS ile yalnız katılımcılar.
- Canlı mesajlar: Supabase Realtime (Postgres Changes).
- Mesajın saatini, son mesaj zamanını ve yeni mesaj bildirimini `messages` trigger'ları yazar. Saat sohbet kilitliyken verilir; saat sırası kaydedilme sırasıyla aynıdır.
- Fonksiyonlar: `delete_message(message_id)`, `get_conversations(before, before_id)`, `get_unread_message_count()`, `mark_conversation_read(conversation_id, through_message_id)`, `is_conversation_blocked(conversation_id)`; itiraz incelemesinde `get_dispute_messages(booking_id, before, before_id)`.
- Sohbet açılınca en yeni 30 mesaj gelir; eskiler 30'ar yüklenir.
- Sohbetlerde sıralama `(last_message_at, conversation_id)`, mesajlarda `(created_at, id)` ikilisiyle yapılır. Bir sayfa devam ederken ikilinin iki değeri de gönderilir. Mesajlar ekranda eski tarihten yeniye ilerler.
- İlk yüklemede ve yeniden bağlanmada önce canlı abonelik kurulur, olaylar birleştirme için bekletilir. İlk açılışta en yeni 30 mesaj alınır. Yeniden bağlantıda son gösterilen mesajdan sonraki bütün mesajlar, 30'ar ve eskiden yeniye, arada boşluk kalmadan alınır. Sorgu ile canlı olaylar mesaj kimliğiyle birleştirilir. Senkronizasyon tamamlanmadan okuma sınırı ileri alınmaz. Yeniden bağlantı sorgusu, abonelik hazır olduğunda sunucuda bulunan en yeni mesaj ile sınırlanır. Daha sonra gelen olaylar canlı akıştan eklenir.
- Canlı bağlantı en çok 5 saniye beklenir. Kurulamazsa mesajlar yine gösterilir ve uyarı çıkmaz; bağlantı gelince sohbet, yeniden bağlantıdaki gibi eşitlenir.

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

Kullanıcıya gösterilecek metinler `05` → 6. bölümdeki ekran tanımlarındadır. Sistem mesajlarının metinleri FR-051'dedir.

## 9. Diğer modüllerle ilişkiler

- MOD-BOOKINGS → sohbeti açar ve sistem mesajlarını üretir.
- MOD-NOTIFICATIONS → yeni mesaj bildirimi.
- MOD-MODERATION → engelleme, mesaj şikâyeti, itiraz incelemesi.

## 10. Test senaryoları

- [ ] Aynı iki kişinin ikinci rezervasyonu yeni sohbet açmaz
- [ ] Katılımcı olmayan öğrenci mesajları okuyamaz
- [ ] Engellemeden sonra iki taraf da yazamaz
- [ ] Silinen mesaj iki tarafta da "Bu mesaj silindi" görünür; metni tarafların aldığı veride bulunmaz
- [ ] İtirazı inceleyen moderatör silinen mesajın metnini okur
