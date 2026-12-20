---
id: P-11
baslik: Sohbet
durum: taslak
rev: 2
kod_rev: 0
son_karar: D-010
kaynaklar:
  - docs/02-functional-requirements.md@5
  - docs/03-technical-architecture.md@3
  - docs/04-database-design.md@3
  - docs/05-ui-ux-guidelines.md@9
  - docs/06-authentication-authorization.md@2
  - docs/modules/chat.md@3
kapsar: [MOD-CHAT, FR-050, FR-051, FR-052, FR-053, FR-054, FR-055, FR-070, SCR-013, SCR-014, SEC-005, SEC-015]
onkosul: [P-10]
cikti_dosyalari: []
---

# P-11 — Sohbet

<!-- PROMPT:BASLANGIC -->

## 1. Görev

Rezervasyonu olan iki öğrencinin canlı sohbetini yaz: mesaj trigger'ı, canlı yayın, okundu ve silme fonksiyonları, sohbet listesi ve sohbet ekranı, Sohbet sekmesindeki sayı. Sohbetin açılması ve sistem mesajları P-08'de hazırdır.

## 2. Bağlam

Sohbet dördüncü sekmedir. Sohbeti kullanıcı başlatmaz; ilk başvuruyla kendiliğinden açılır ve aynı iki kişinin sonraki bütün işlerinde kullanılır. Rezervasyon olayları sohbette kart olarak görünür.

## 3. Veri modeli

Tablolar P-03'tedir: `conversations`, `messages`, `private.removed_message_texts`, `notifications`.

**Dart sınıfları:** `ConversationSummary(id, otherUserId, otherName, lastMessageAt, lastMessageKind, lastMessageBody, lastMessageMine, lastMessageState, unreadCount)`, `Message(id, conversationId, senderId, kind, body, bookingId, listingTitle, createdAt, deletedAt, removedAt, sendState)`. `sendState` yalnız istemcidedir: `sending`, `sent`, `failed`.

## 4. İş kuralları

### [FR-050] Kişi çifti başına tek sohbet

İki kullanıcı arasında en fazla bir sohbet vardır.

- Sohbet ilk rezervasyonla, rezervasyon `requested` olduğu anda açılır. Sonraki rezervasyonlar aynı sohbeti kullanır.

### [FR-052] Kim yazabilir

Sohbeti yalnız iki katılımcısı okur ve yazar.

- Taraflardan biri diğerini engellerse sohbet salt okunur olur.

### [FR-053] Canlı mesajlar

Yeni mesajlar sohbet ekranı açıkken yenileme yapmadan görünür.

- Supabase Realtime (Postgres Changes) kullanılır ve RLS'ye tabidir.
- Sohbet açılınca en yeni 30 mesaj gelir; eski mesajlar 30'ar yüklenir.

### [FR-054] Okunmamış sayısı

Sohbet listesinde her sohbetin, alt menüdeki Sohbet sekmesinde bütün sohbetlerin okunmamış mesaj sayısı gösterilir.

- Her katılımcının son okuma zamanı tutulur. Sohbet açılınca ve sohbet açıkken yeni mesaj gelince güncellenir; o sohbetin `new_message` bildirimi de okundu olur (FR-070).
- Yalnız karşı tarafın yazdığı mesajlar sayılır; sistem mesajları, silinen ve kaldırılan mesajlar sayılmaz.

### [FR-055] Mesaj içeriği ve silme

Mesajlar yalnız metindir; gönderen kendi mesajını silebilir.

- Uzunluk 1–2000 karakterdir.
- Silinen mesajın yerinde iki tarafta da "Bu mesaj silindi" görünür.
- Moderatörün kaldırdığı mesajın yerinde, gönderen onu önceden silmiş olsa da, iki tarafta da "Bu mesaj kaldırıldı" görünür.
- Silinen ya da kaldırılan mesajın metni, istemcinin okuyamadığı ayrı bir tabloya taşınır; mesaj satırında kalmaz ve taraflara gönderilmez. Moderatör ve admin metni itirazda ve o mesaj hakkındaki şikâyette görebilir (SEC-005).

**[FR-051] Sistem mesajları:** Metinleri P-08'deki fonksiyonlar yazar. İstemci `system` türünde mesaj yazamaz (P-04'teki politika). Kart, metnin üstünde ilanın başlığını gösterir; dokununca rezervasyon detayı açılır.

**[FR-070] Mesaj bildirimi:** Yeni mesajda karşı tarafa `new_message` bildirimi yazılır: `{"conversation_id": …}`. O sohbetin okunmamış `new_message` bildirimi varken yenisi yazılmaz. Sohbet okununca bildirimi de okundu olur.

**Veritabanı**

| Parça | Davranış |
|---|---|
| `messages` trigger'ı, `after insert` | Sohbetin `last_message_at` değerini mesajın `created_at`'i yapar. `text` mesajda, karşı tarafın bu sohbet için okunmamış `new_message` bildirimi yoksa bir tane ekler. Migration, var olan sohbetlerin `last_message_at` değerini son mesajlarından doldurur |
| `public.get_conversations(p_before timestamptz default null)` | Çağıranın sohbetleri; `last_message_at < p_before`, azalan, 20 satır. Sütunlar: `conversation_id`, `other_user_id`, `other_name`, `last_message_at`, `last_message_kind`, `last_message_body`, `last_message_sender_id`, `last_message_deleted`, `last_message_removed`, `unread_count` |
| `public.get_unread_message_count()` → int | Bütün sohbetlerdeki okunmamış mesajların toplamı. Okunmamış: karşı tarafın yazdığı, `text` türünde ve çağıranın son okuma zamanından sonraki mesaj. Silinen ve kaldırılan mesaj sayılmaz |
| `public.mark_conversation_read(p_conversation_id)` | Katılımcı değilse `forbidden`. Çağıranın son okuma zamanını `now()` yapar, o sohbetin okunmamış `new_message` bildirimini okundu yapar |
| `public.is_conversation_blocked(p_conversation_id)` → bool | Katılımcı değilse `forbidden`. Arada engelleme olup olmadığını döner; kimin koyduğunu söylemez |
| `public.delete_message(p_message_id)` | Yazan kendisi değilse ya da mesaj `system` ise `forbidden`; zaten silinmiş ya da kaldırılmışsa `state_changed`. Metni `private.removed_message_texts`'e taşır, `body`'yi boşaltır, `deleted_at` yazar |
| Canlı yayın | `alter publication supabase_realtime add table public.messages;` Tablonun `replica identity` ayarı değiştirilmez; böylece silinen metin yayınla gitmez |

**Canlı sohbetin istemcideki akışı**

1. Ekran açılınca en yeni 30 mesaj okunur, sohbetin `messages` kanalına (`conversation_id` süzgeciyle, ekleme ve güncelleme) abone olunur ve `mark_conversation_read` çağrılır. Ekran kapanınca abonelik biter.
2. Yeni mesaj gelince listeye eklenir (aynı `id` iki kez eklenmez) ve sohbet okundu yapılır. Sistem mesajında ilanın başlığı ek sorguyla okunur. Güncelleme gelince satır yerinde değişir (silindi, kaldırıldı).
3. Uygulama öne gelince ve kanal yeniden bağlanınca en yeni 30 mesaj yeniden okunur; arada kaçan mesaj böylece görünür.
4. Kullanıcı listenin sonundaysa yeni mesajla birlikte liste aşağı kayar; yukarıda eski mesajları okuyorsa yeri değişmez. Kendi gönderdiği mesajda her zaman sona gidilir.
5. Gönderilen mesaj hemen listede görünür (`sending`); kimliği `newUuid()` ile istemcide üretilir. Gönderilemezse `failed` olur ve "Gönderilemedi. Tekrar dene" yazar; dokununca aynı kimlikle yeniden gönderilir. `23505` başarı sayılır.

## 5. Ekranlar

### Sohbetler (SCR-013)

- **Yerleşim:** Üst çubuk "Sohbet" ve zil · liste, en yeni üstte, 20'şer; kenar notu son mesajın tarihidir.
- **Satır:** karşı tarafın adı, altında tek satıra kısaltılmış son mesaj; kendi mesajının başında "Sen: ". Okunmamış mesaj varsa ad `color.primary` 700 ve sağda sayısı (CMP-BADGE), yoksa ad `color.text` 400.
- **Boş:** "Henüz sohbetin yok. İlk başvuruyla birlikte sohbet açılır." ve [İlanlara göz at].

- **Sınıf:** `ConversationsScreen` (4. sekme). Zil P-13'te eklenir.
- Son mesaj sistem mesajıysa metni başında "Sen: " olmadan yazılır. Silinen son mesaj "Bu mesaj silindi", kaldırılan "Bu mesaj kaldırıldı" diye görünür.
- [İlanlara göz at] İlanlar sekmesini açar. Satır SCR-014'ü açar.

### Sohbet (SCR-014)

- **Yerleşim:** Üst çubukta karşı tarafın adı (SCR-018'i açar) ve üç nokta · gün ayırıcılarıyla mesajlar · altta "Mesaj yaz" alanı ve gönder simgesi.
- **Mesaj:** kendi mesajın sağda, `color.primary` zemin ve `color.on-primary` metin; karşı tarafınki solda, `color.surface` zemin ve `color.divider` çerçeve. Saat, mesajın altında `text.nav` boyutundadır.
- **Sistem mesajı:** tam genişlikte kart: ilanın başlığı, olay metni (FR-051), saat. Dokununca SCR-012 açılır.
- **Üç nokta menüsü:** Şikâyet et · Engelle ya da Engeli kaldır.
- **Uzun basınca:** kendi mesajında "Mesaj iki tarafta da silinir." ve [Sil]; karşı tarafın mesajında [Şikâyet et].
- **Davranış:** Alan boşken gönder pasiftir; 2000 karakterden fazlası yazılamaz. Gönderilemeyen mesajın altında "Gönderilemedi. Tekrar dene" yazar.
- **Engel varsa** yazma alanının yerinde: "Bu sohbete mesaj yazılamıyor." Engeli koyan kişi ayrıca [Engeli kaldır] görür.

**İtiraz incelemesinde** (moderatör ve admin, salt okunur):

- **Yerleşim:** Üst çubuk "Sohbet incelemesi", üç nokta yoktur · gün ayırıcılarıyla mesajlar · yazma alanının yerinde "Bu sohbeti yalnız okuyabilirsin."
- **Mesaj:** yardım alanın mesajları solda (karşı tarafın mesajı görünümünde), yardım edeninkiler sağda (kendi mesajın görünümünde). Her mesajın üstünde yazanın adı bulunur. Taraflar, incelenen rezervasyona göre belirlenir.
- **Silinen ve kaldırılan mesaj:** metin görünür; başında gönderenin sildiğinde "Silindi:", moderatörün kaldırdığında "Kaldırıldı:" yazar. İkisi birden olduysa "Kaldırıldı:" yazar.
- **Davranış:** Sistem mesajı kartlarına dokunulmaz; uzun basma menüsü yoktur.

- **Sınıf:** `ChatScreen(conversationId)`. Bu promptta katılımcının sohbeti yazılır; itiraz incelemesini, üst çubuktaki üç nokta menüsünü ve "Şikâyet et" seçeneklerini P-14, menüdeki "Engelle" seçeneğini ve [Engeli kaldır]'ı P-16 ekler. Karşı tarafın mesajında bu promptta uzun basma menüsü yoktur.
- **Giriş noktaları:** SCR-013 ve Rezervasyon detayının üst çubuğundaki sohbet simgesi (`chat_bubble_outline`; bu prompt ekler).
- Gün ayırıcısı ortada, `text.note` `color.text-secondary`: "Bugün", "Dün", "18 Ara". Saat "14.30" biçimindedir.
- Silinen ve kaldırılan mesajın yerindeki metin `color.text-secondary` ile yazılır; saat kalır, uzun basma menüsü yoktur. Mesaj balonu en çok ekranın dörtte üçü genişliğindedir; köşesi `radius.sm`.
- Uzun basınca açılan pencere CMP-SHEET'tir; [Sil] `delete_message` çağırır.
- Liste başına yaklaşınca önceki 30 mesaj yüklenir. Yazma alanı en çok 5 satıra kadar büyür.
- Engel denetimi `is_conversation_blocked` ile ekran açılınca yapılır; gönderme `forbidden` ile reddedilirse yeniden yapılır ve yazma alanı engel metnine dönüşür.
- **Durumlar:** hiç mesaj olmaması mümkün değildir; ilk mesaj her zaman başvuru kartıdır.

**Sohbet sekmesi:** `AppState.unreadMessages`, `get_unread_message_count()` ile oturum açılınca, uygulama öne gelince, sekme değişince ve sohbetten çıkınca yenilenir; CMP-BOTTOM-NAV'daki Sohbet simgesinde CMP-BADGE ile görünür.

## 6. Yetkilendirme

| İşlem | ROLE-ADMIN | ROLE-MODERATOR | ROLE-STUDENT |
|---|---|---|---|
| [SEC-005] Mesaj okuma | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | katılımcı olduğu sohbet, itirazlı rezervasyonun sohbeti, şikâyet edilen mesaj | yalnız katılımcı olduğu |
| [SEC-015] Mesaj yazma | yalnız katılımcı olduğu | yalnız katılımcı olduğu | yalnız katılımcı olduğu |

- **Backend (zorunlu):** tablo okuma ve yazma P-04'teki `messages` politikalarıyla; canlı yayın aynı politikaya uyar.
- Moderatör ve adminin itirazlı sohbeti ve şikâyet edilen mesajı okuması P-14'tedir; bu ekran onlara yalnız katılımcısı oldukları sohbeti gösterir.

## 7. Backend iletişimi

`ChatService` (`lib/services/chat_service.dart`):

| İşlem | Çağrı / sorgu | Sıralama · sayfalama |
|---|---|---|
| `fetchConversations(before)` | `rpc get_conversations` | 20'şer |
| `fetchMessages(conversationId, before)` | `messages` + rezervasyonun ilan başlığı | `created_at` azalan, 30'ar |
| `send(id, conversationId, body)` | `messages` ekleme (`kind: text`) | — |
| `watch(conversationId, onInsert, onUpdate, onReconnect)` | `onPostgresChanges`, `public.messages` | — |
| `delete(messageId)` · `markRead(conversationId)` · `isBlocked(conversationId)` · `fetchUnreadCount()` | aynı adlı `rpc` | — |
| `fetchHeader(conversationId)` | `conversations` + karşı tarafın adı | — |
| `findConversation(userId)` | `conversations`, kendisi ve verilen kullanıcı | — |

## 8. Kısıtlar

- **Kullanılacak paketler:** `supabase_flutter` (Realtime dahil). Sohbet arayüzü paketi eklenmez.
- Migration dosyası: `20261230000100_chat.sql`.
- Mesaj metni loglanmaz (ARCH-011).

## 9. Kapsam dışı

- Rezervasyonsuz sohbet, grup sohbeti, dosya ve görsel, sesli görüşme, mesaj düzenleme, "görüldü" ve "yazıyor" bilgisi, sohbet silme.
- İtiraz incelemesi ve şikâyet (P-14), engelleme (P-16), bildirim ekranı (P-13).

## 10. Çıktı

- `supabase/migrations/20261230000100_chat.sql`, `supabase/tests/080_chat.sql`
- `lib/models/conversation_summary.dart`, `message.dart`; `lib/services/chat_service.dart`; `lib/screens/chat/` (2 ekran, `message_bubble.dart`, `system_message_card.dart`); güncellenmiş `app_state.dart`, `app_services.dart`, `home_shell.dart`, `booking_detail_screen.dart`
- Testler: `test/screens/chat/`
- Bitince: analiz ve test sonuçlarını ve varsayımları raporla.

## 11. Kabul kontrolü

| # | Senaryo | Doğrulama |
|---|---|---|
| 1 | [FR-051 AC2] İstemcinin `system` türünde mesaj yazma denemesi reddedilir. | pgTAP |
| 2 | [FR-052 AC1] Katılımcı olmayan öğrencinin sohbeti okuma denemesi sonuç döndürmez, yazma denemesi reddedilir. | pgTAP |
| 3 | [FR-052 AC2] Engellemeden sonra iki taraf da yazamaz, eski mesajları okuyabilir. | pgTAP |
| 4 | [FR-053 AC1] İki cihazda açık sohbette bir tarafın yazdığı mesaj diğerinde yenileme yapılmadan görünür. | elle (iki telefon) |
| 5 | [FR-053 AC2] 70 mesajlık sohbette ilk yüklemede en yeni 30 mesaj gelir; sonraki yüklemeler 30 ve 10 mesaj getirir. | widget testi |
| 6 | [FR-054 AC1] Okunmamış 3 mesajı olan sohbet listede 3 gösterir; sohbet açıldıktan sonra sayı kalkar. | pgTAP, widget testi |
| 7 | [FR-054 AC2] Yalnız yeni sistem mesajı olan sohbet okunmamış sayısı göstermez. | pgTAP, widget testi |
| 8 | [FR-054 AC3] Bir sohbette 3, diğerinde 2 okunmamış mesajı olan kullanıcının Sohbet sekmesinde 5 görünür. | pgTAP, widget testi |
| 9 | [FR-055 AC1] Boş ya da 2001 karakterlik mesaj gönderilemez. | pgTAP, widget testi |
| 10 | [FR-055 AC2] Karşı tarafın mesajını silme denemesi reddedilir. | pgTAP, widget testi |
| 11 | [FR-055 AC3] Silinen mesajın metni tabloda boştur ve `private.removed_message_texts`'tedir | pgTAP |
| 12 | [FR-070 AC3] Aynı sohbette art arda gelen üç mesaj, okunmamış bildirim varken tek bildirim oluşturur. | pgTAP |
| 13 | [FR-070 AC4] Sohbeti Sohbet sekmesinden açan kullanıcının o sohbetle ilgili bildirimi okundu olur; sohbetten çıktıktan sonra gelen mesaj yeni bir bildirim oluşturur. | pgTAP |
| 14 | [T4] ROLE-STUDENT: Katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 15 | [T7] ROLE-MODERATOR: İtirazsız, katılımcısı olmadığı sohbeti okur → sonuç dönmez (RLS) | pgTAP |
| 16 | Gönderilemeyen mesajın altında "Gönderilemedi. Tekrar dene" görünür; yeniden denemede ikinci mesaj oluşmaz | widget testi |
| 17 | Sistem mesajı kartına dokununca ilgili rezervasyonun detayı açılır | widget testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2026-12-20 | — | İlk derleme |
| 2 | 2026-12-20 | D-009 | Silinen ve kaldırılan mesajlar okunmamış sayısına girmez |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
