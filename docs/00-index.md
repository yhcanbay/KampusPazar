---
tur: indeks
---

# PDD İndeksi

> Projenin dokümanları, kararları ve promptları. İşaretli bloklar `pdd-kontrol.mjs --index` ile yeniden üretilir; elle düzenlemeyin.

Kurallar: [`PDD.md`](PDD.md) · Promptları `pdd-run` olmadan çalıştırma: [`RUNBOOK.md`](RUNBOOK.md) · Sıradaki iş ve açık kararlar: [`TODO.md`](TODO.md) · Son sağlık raporu: [`lint-report.md`](lint-report.md)

## Dokümanlar

<!-- PDD:DOKUMANLAR:BASLANGIC -->
| Doküman | Durum | Rev | Son karar |
|---|---|---|---|
| [01-project-overview.md](01-project-overview.md) | onayli | 5 | D-129 |
| [02-functional-requirements.md](02-functional-requirements.md) | onayli | 33 | D-123 |
| [03-technical-architecture.md](03-technical-architecture.md) | onayli | 27 | D-131 |
| [04-database-design.md](04-database-design.md) | onayli | 31 | D-098 |
| [05-ui-ux-guidelines.md](05-ui-ux-guidelines.md) | onayli | 85 | D-128 |
| [06-authentication-authorization.md](06-authentication-authorization.md) | onayli | 9 | D-118 |
| [modules/admin.md](modules/admin.md) | onayli | 3 | D-118 |
| [modules/auth.md](modules/auth.md) | onayli | 6 | D-065 |
| [modules/bookings.md](modules/bookings.md) | onayli | 5 | D-077 |
| [modules/chat.md](modules/chat.md) | onayli | 8 | D-110 |
| [modules/economy.md](modules/economy.md) | onayli | 6 | D-068 |
| [modules/games.md](modules/games.md) | onayli | 5 | D-104 |
| [modules/listings.md](modules/listings.md) | onayli | 6 | D-079 |
| [modules/moderation.md](modules/moderation.md) | onayli | 2 | D-027 |
| [modules/notifications.md](modules/notifications.md) | onayli | 3 | D-110 |
<!-- PDD:DOKUMANLAR:BITIS -->

## Promptlar

Çalıştırma sırası önkoşullara göredir.

<!-- PDD:PROMPTLAR:BASLANGIC -->
| Prompt | Başlık | Durum | Rev | Kod | Önkoşul | Uyarı |
|---|---|---|---|---|---|---|
| [P-00](prompts/P-00-temel.md) | Temel bağlam ve kodlama kuralları | aktif | 17 | — | — |  |
| [P-01](prompts/P-01-iskelet.md) | Proje iskeleti ve Supabase bağlantısı | aktif | 11 | 11 | P-00 |  |
| [P-02](prompts/P-02-tema-ve-bilesenler.md) | Tema ve ortak bileşenler | aktif | 10 | 10 | P-01 |  |
| [P-03](prompts/P-03-tablolar.md) | Tablolar ve ilk veriler | aktif | 11 | 11 | P-01 |  |
| [P-04](prompts/P-04-yetki-kurallari.md) | Yetki kuralları ve askı kontrolü | aktif | 7 | 7 | P-03 |  |
| [P-05](prompts/P-05-kimlik-dogrulama.md) | Kayıt, giriş, şifre ve test hesapları | aktif | 8 | 8 | P-02, P-04 |  |
| [P-06](prompts/P-06-kredi-ekonomisi.md) | Kredi ekonomisi | aktif | 9 | 9 | P-05 |  |
| [P-07](prompts/P-07-profil.md) | Profil | aktif | 12 | 12 | P-06 |  |
| [P-08](prompts/P-08-rezervasyon-fonksiyonlari.md) | Rezervasyon ve emanet fonksiyonları | aktif | 11 | 11 | P-06 |  |
| [P-09](prompts/P-09-ilanlar.md) | İlanlar ve başvuru | aktif | 16 | 16 | P-07, P-08 |  |
| [P-10](prompts/P-10-rezervasyon-ekranlari.md) | Rezervasyon ekranları | aktif | 12 | 12 | P-09 |  |
| [P-11](prompts/P-11-sohbet.md) | Sohbet | aktif | 13 | 13 | P-10 |  |
| [P-12](prompts/P-12-gunluk-oyunlar.md) | Günlük oyunlar ve Sudoku | aktif | 11 | 11 | P-06 |  |
| [P-13](prompts/P-13-defter-ve-bildirimler.md) | Defter ekranı ve bildirimler | aktif | 10 | 10 | P-11, P-12 |  |
| [P-14](prompts/P-14-moderasyon.md) | Şikâyet, itiraz ve askıya alma | aktif | 11 | 11 | P-11 |  |
| [P-15](prompts/P-15-kullanici-yonetimi.md) | Kullanıcı yönetimi | aktif | 10 | 10 | P-14 |  |
| [P-16](prompts/P-16-engelleme.md) | Engelleme | aktif | 7 | 7 | P-11 |  |
| [P-17](prompts/P-17-istatistikler.md) | İstatistikler | aktif | 7 | 7 | P-15 |  |
| [P-18](prompts/P-18-favoriler.md) | Favoriler | aktif | 8 | 8 | P-09 |  |
| [P-19](prompts/P-19-queensguard.md) | Queensguard ekranı | aktif | 11 | 11 | P-12 |  |
| [P-20](prompts/P-20-uctan-uca.md) | Uçtan uca senaryolar ve yetki testleri | aktif | 10 | 10 | P-13, P-16, P-17, P-18, P-19 |  |
<!-- PDD:PROMPTLAR:BITIS -->

## Kararlar

<!-- PDD:KARARLAR:BASLANGIC -->
| Karar | Başlık | Tarih | Durum | Etkilenen |
|---|---|---|---|---|
| [D-001](decisions/D-001-uygulama-adi.md) | Uygulamanın adı KampüsMentör | 2026-12-20 | kabul | FR-003, FR-005, UX-004, SCR-001, SCR-003 |
| [D-002](decisions/D-002-liste-yenileme-sayfalama.md) | Listelerin yenilenmesi, sayfalanması ve sırası | 2026-12-20 | kabul | UX-008, SCR-009, SCR-010, SCR-021 |
| [D-003](decisions/D-003-arama.md) | Aramanın kapsamı ve çalışma anı | 2026-12-20 | kabul | FR-035, FR-071, FR-075, FR-080, SCR-006, SCR-027 |
| [D-004](decisions/D-004-form-alanlari.md) | Form alanlarının ve seçim alanının görünümü | 2026-12-20 | kabul | CMP-INPUT, CMP-SELECT, SCR-006, SCR-008 |
| [D-005](decisions/D-005-simgeler.md) | Simgeler ve uygulama simgesi | 2026-12-20 | kabul | UX-009, UX-001 |
| [D-006](decisions/D-006-okunmamis-sayisi.md) | Sohbet sekmesinde okunmamış mesaj sayısı | 2026-12-20 | kabul | FR-054, CMP-BADGE, CMP-BOTTOM-NAV, SCR-013 |
| [D-007](decisions/D-007-uygulama-kimligi-baglanti.md) | Uygulama kimliği ve Supabase bağlantı bilgisi | 2026-12-20 | kabul | ARCH-012, SEC-102 |
| [D-008](decisions/D-008-test-hesaplari.md) | Test hesapları ve kurulum betiği | 2026-12-20 | kabul | SEC-102, ROLE-ADMIN, ROLE-MODERATOR, ROLE-STUDENT |
| [D-009](decisions/D-009-ekran-ve-davranis-ayrintilari.md) | Ekranların ve davranışların kalan ayrıntıları | 2026-12-20 | kabul | FR-033, FR-054, FR-062, FR-071, UX-010, CMP-MESSAGE, SCR-007, SCR-008, SCR-012, SCR-016, SCR-023 |
| [D-010](decisions/D-010-kalan-ekran-ayrintilari.md) | Rezervasyon, moderasyon ve onay pencerelerinin kalan ayrıntıları | 2026-12-20 | kabul | SCR-008, SCR-010, SCR-011, SCR-012, SCR-017, SCR-024, SCR-027 |
| [D-011](decisions/D-011-ayni-kayit-hatasi.md) | Aynı kaydın ikinci kez eklenmesi ayrı bir hata kodudur | 2026-12-22 | kabul | ARCH-009 |
| [D-012](decisions/D-012-kabul-ve-tamamlandi-onayi.md) | Kabul et ve Tamamlandı düğmeleri onay sorar | 2026-12-22 | kabul | SCR-012 |
| [D-013](decisions/D-013-serinin-tamamlandigi-gun.md) | Serinin tamamlandığı gün sonraki bulmacada seri cümlesi yazmaz | 2026-12-22 | kabul | SCR-016, SCR-017 |
| [D-014](decisions/D-014-degerlendirme-bildirimi.md) | Değerlendirme bildirimi Değerlendirmelerim görünümünü açar | 2026-12-22 | kabul | FR-070, SCR-018 |
| [D-015](decisions/D-015-degerlendirme-tarihi.md) | Değerlendirmenin tarihinde saat yazmaz | 2026-12-22 | kabul | CMP-MARGIN-ROW, SCR-018 |
| [D-016](decisions/D-016-itirazi-admin-de-cozer.md) | İtirazı taraf olmayan moderatör ya da admin çözer | 2026-12-22 | kabul | DM-BOOKINGS, MOD-BOOKINGS |
| [D-017](decisions/D-017-duraklatilmis-ilanin-kapanmasi.md) | Duraklatılmış istek ilanı kabulle kapanır | 2026-12-22 | kabul | FR-034 |
| [D-018](decisions/D-018-avatar-dosya-yolu.md) | avatar_url alanı Storage dosya yolunu saklar | 2026-12-22 | kabul | DM-PROFILES |
| [D-019](decisions/D-019-promptta-kalan-uc-davranis.md) | Yalnız promptta yazan üç davranış dokümanlara işlendi | 2026-12-22 | kabul | FR-035, FR-080, SCR-021, SCR-028 |
| [D-020](decisions/D-020-odul-siniri-metni.md) | Serinin tamamlandığı gün ödül sınırı metni seriden söz etmez | 2026-12-22 | kabul | SCR-016, SCR-017 |
| [D-021](decisions/D-021-pasif-yeniden-ac.md) | Süren işi olan istek ilanında "Yeniden aç" pasiftir | 2026-12-22 | kabul | SCR-007 |
| [D-022](decisions/D-022-islem-anahtari.md) | İşlem anahtarı bir kez üretilir, içerik değişse de aynı kalır | 2026-12-23 | kabul | ARCH-009, ARCH-010, FR-025, FR-030, SCR-008, SCR-027 |
| [D-023](decisions/D-023-yeniden-acma-kabul-kriteri.md) | Süren işi olan talep ilanının yeniden açılamaması sınanır | 2026-12-23 | kabul | FR-031, SCR-007 |
| [D-024](decisions/D-024-promptta-kalan-sekiz-davranis.md) | Yalnız promptta yazan sekiz davranış dokümanlara işlendi | 2026-12-23 | kabul | FR-006, DM-GAMES, SCR-003, SCR-015, SCR-016, SCR-017, SCR-018, SCR-022, SCR-028 |
| [D-025](decisions/D-025-resolved-by-aciklamasi.md) | resolved_by alanı itirazı çözen moderatörü ya da admini gösterir | 2026-12-23 | kabul | DM-ESCROWS |
| [D-026](decisions/D-026-defter-yetkileri-ve-kapasite.md) | Kredi yazma izinlerini ve kapasite düzenlemesini sınırla | 2026-12-25 | kabul | FR-021, FR-022, FR-031, SEC-007, SEC-100, DM-LISTINGS, DM-POINT-LEDGER, SCR-008, MOD-LISTINGS, MOD-BOOKINGS, MOD-ECONOMY |
| [D-027](decisions/D-027-gecici-oturum-ve-aski-denetimi.md) | Kurtarma oturumunu ve askı denetimini tanımla | 2026-12-25 | kabul | FR-004, FR-005, FR-074, SEC-101, SCR-001, SCR-005, SCR-014, SCR-019, SCR-024, SCR-027, MOD-AUTH, MOD-CHAT, MOD-MODERATION |
| [D-028](decisions/D-028-kredi-duzeltme-sonuc-dogrulama.md) | Zaman aşımından sonra kredi düzeltmesini doğrula | 2026-12-25 | kabul | ARCH-009, ARCH-010, FR-025, SEC-014, DM-POINT-LEDGER, SCR-027, MOD-ECONOMY, MOD-ADMIN |
| [D-029](decisions/D-029-bulmaca-etkinligi-ve-kazanma-sonucu.md) | Etkin oyunları ve tekrarlanan kazanma yanıtını belirle | 2026-12-25 | kabul | FR-035, FR-060, FR-062, FR-063, FR-064, DM-GAMES, DM-GAME-PLAYS, SCR-015, SCR-016, SCR-017, SCR-028, MOD-GAMES |
| [D-030](decisions/D-030-sohbet-yeniden-baglanma-ve-okundu.md) | Sohbeti eksiksiz eşitle ve okuma sınırını koru | 2026-12-25 | kabul | FR-053, FR-054, FR-070, DM-CONVERSATIONS, DM-MESSAGES, SCR-013, SCR-014, MOD-CHAT, MOD-NOTIFICATIONS |
| [D-031](decisions/D-031-gorsel-kabul-ve-kredi-onaylari.md) | Görsel kabulü ve kredi onay metinlerini sabitle | 2026-12-25 | kabul | FR-042, FR-044, UX-006, NFR-002, CMP-PAGE-SCAFFOLD, SCR-012, SCR-017, SCR-024 |
| [D-032](decisions/D-032-teslim-prompt-onayi-ve-paketler.md) | Teslim önkoşullarını ve prompt onayını tanımla | 2026-12-25 | kabul | ARCH-004, ARCH-012, NFR-001, SEC-026, SEC-100, SEC-102, SCR-026 |
| [D-033](decisions/D-033-gorsel-ekran-olculeri.md) | Görsel ekran ölçülerini sabitle | 2026-12-26 | kabul | NFR-002, UX-001, UX-004, CMP-TOP-BAR, CMP-BOTTOM-NAV, CMP-SHEET, SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SCR-006, SCR-007, SCR-008, SCR-009, SCR-010, SCR-011, SCR-012, SCR-013, SCR-014, SCR-015, SCR-016, SCR-017, SCR-018, SCR-019, SCR-020, SCR-021, SCR-022, SCR-023, SCR-024, SCR-025, SCR-026, SCR-027, SCR-028 |
| [D-034](decisions/D-034-ortak-arac-zinciri-ve-paket-kilidi.md) | Ortak araç zinciri ve paket kilidini sabitle | 2026-12-26 | kabul | ARCH-004, NFR-001 |
| [D-035](decisions/D-035-veritabani-kurali-zorlama-yerleri.md) | Satır ve tablolar arası zorlama yerlerini belirle | 2026-12-26 | kabul | DM-ESCROWS, DM-REVIEWS, DM-DAILY-PUZZLES, SEC-020 |
| [D-036](decisions/D-036-kredi-sinirlari-ve-tasma.md) | Kredi tutarı sınırlarını ve taşma hatasını sabitle | 2026-12-26 | kabul | FR-020, FR-021, FR-022, FR-024, FR-025, FR-032, FR-040, FR-042, FR-043, FR-044, FR-062, FR-063, DM-WALLETS, DM-POINT-LEDGER, DM-LISTINGS, DM-BOOKINGS, DM-ESCROWS, UX-007, SCR-008, SCR-027, MOD-LISTINGS, MOD-ECONOMY |
| [D-037](decisions/D-037-unicode-metin-olcumu.md) | Unicode metin ölçümünü eşitle | 2026-12-26 | kabul | ARCH-007, FR-001, FR-005, FR-007, FR-025, FR-030, FR-044, FR-046, FR-050, FR-073, CMP-INPUT, UX-002 |
| [D-038](decisions/D-038-sdk-hata-esleme-sirasi.md) | SDK hatası eşleme sırasını sabitle | 2026-12-26 | kabul | ARCH-009, ARCH-010, SEC-101, FR-004, FR-005, FR-007, UX-007 |
| [D-039](decisions/D-039-ortak-kabul-verisi-ve-sozlesmeler.md) | Bağımsız uygulamalar için ortak kabul verisini tanımla | 2026-12-26 | kabul | NFR-002, ARCH-007, SEC-100 |
| [D-040](decisions/D-040-gelistiricinin-yapacaklari.md) | Geliştiricinin elle yapacağı adımlar promptlarda yazılır | 2026-12-26 | kabul | ARCH-013 |
| [D-041](decisions/D-041-queensguard-ilk-bulmaca.md) | Queensguard açılınca bugünün bulmacası elle istenir | 2026-12-26 | kabul | ARCH-013 |
| [D-042](decisions/D-042-runbook.md) | Promptları pdd-run olmadan çalıştırmak için kılavuz | 2026-12-26 | kabul |  |
| [D-043](decisions/D-043-kodlarken-geri-yazma.md) | Kodlarken öğrenilen dokümana ve prompta geri yazılır | 2026-12-26 | kabul |  |
| [D-044](decisions/D-044-proje-klasoru-yolu.md) | Proje, yolunda Türkçe karakter olmayan bir klasörde durur | 2026-12-26 | kabul | ARCH-013 |
| [D-045](decisions/D-045-flutterin-kendi-metinleri.md) | Flutter'ın kendi metinleri Türkçe yazılır | 2026-12-26 | kabul | UX-011 |
| [D-046](decisions/D-046-metin-menusunun-diger-dugmesi.md) | Metin menüsünde sığmayanları açan düğmenin adı "Diğer"dir | 2026-12-26 | kabul | UX-011 |
| [D-047](decisions/D-047-alt-menu-tek-satir.md) | Alt menüdeki adlar her yazı boyutunda tek satırdır | 2026-12-26 | kabul | CMP-BOTTOM-NAV, NFR-002 |
| [D-048](decisions/D-048-bilesen-yazi-bicimleri.md) | Ortak bileşenlerin yazı biçimleri onaylı çizimlerden alınır | 2026-12-26 | kabul | CMP-BUTTON-PRIMARY, CMP-INPUT, CMP-SEGMENT, CMP-MESSAGE, UX-001, UX-006 |
| [D-049](decisions/D-049-yenileme-hatasi.md) | Yenilenemeyen liste ekranda kalır | 2026-12-26 | kabul | UX-008 |
| [D-050](decisions/D-050-not-kredi-avatar-ve-hata-gorunumu.md) | Kenar notu, kredi, avatar ve yükleme hatasının görünümü | 2026-12-26 | kabul | CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-INPUT, CMP-AVATAR, UX-001 |
| [D-051](decisions/D-051-defter-satirinin-saati.md) | Defter satırının saati yazıldığı andır | 2026-12-26 | kabul | DM-POINT-LEDGER |
| [D-052](decisions/D-052-kategori-benzersizligi.md) | Aynı düzeyde aynı adlı iki kategori olmaz | 2026-12-26 | kabul | DM-CATEGORIES |
| [D-053](decisions/D-053-zorunlu-metin-ve-emanet-kisitlari.md) | Zorunlu metin ve emanet kısıtları | 2026-12-26 | kabul | DM-ESCROWS, DM-LISTINGS, DM-REPORTS |
| [D-054](decisions/D-054-kredi-tablolarinin-yazma-izni.md) | Kredi tablolarının yazma izni tablolarla birlikte kapatılır | 2026-12-26 | kabul | DM-WALLETS, DM-POINT-LEDGER, DM-ESCROWS |
| [D-055](decisions/D-055-bildirim-iceriginin-denetimi.md) | Bildirim içeriğini yazan fonksiyon doldurur | 2026-12-26 | kabul | DM-NOTIFICATIONS |
| [D-056](decisions/D-056-yerel-supabase-baslatma.md) | Yerel Supabase PostgREST olmadan başlatılır | 2026-12-26 | kabul | ARCH-013 |
| [D-057](decisions/D-057-bulmaca-gununun-yardimcisi.md) | Bulmaca politikası Türkiye'deki günü yardımcı fonksiyondan alır | 2026-12-26 | kabul | DM-DAILY-PUZZLES |
| [D-058](decisions/D-058-emanet-gorunurlugunun-yardimcisi.md) | Emanetin görünürlüğü rezervasyon kuralına bakan yardımcıyla denetlenir | 2026-12-26 | kabul | DM-ESCROWS, SEC-030 |
| [D-059](decisions/D-059-sunucu-rolunun-tablo-izinleri.md) | Sunucu rolünün tablo izinleri açıkça verilir | 2026-12-26 | kabul | FR-022, SEC-100 |
| [D-060](decisions/D-060-kalici-test-yardimcilari.md) | Test yardımcıları yerel veritabanında kalıcı durur | 2026-12-26 | kabul | ARCH-006 |
| [D-061](decisions/D-061-son-teslim-tarihi.md) | Son teslim tarihi 4 Ocak 2027'dir | 2026-12-26 | kabul |  |
| [D-062](decisions/D-062-son-kayit-formu-gecerli.md) | Doğrulanan hesapta son kayıt formu geçerlidir | 2026-12-28 | kabul | FR-001, SCR-003 |
| [D-063](decisions/D-063-sifre-kodu-siniri-gizlenir.md) | Şifre kodu sınırı hesabın varlığını belli etmez | 2026-12-28 | kabul | FR-005, SCR-004, SCR-005 |
| [D-064](decisions/D-064-sik-istekte-bekleme-metni.md) | Kayıt ve doğrulama kodu sık istenince bekleme metni gösterilir | 2026-12-28 | kabul | FR-003, SCR-002, SCR-003 |
| [D-065](decisions/D-065-gecersiz-oturum-giris-ekrani.md) | Sunucuda geçersiz olan oturum giriş ekranına döner | 2026-12-28 | kabul | FR-004, SCR-001 |
| [D-066](decisions/D-066-sunucu-hatasi-baglanti-hatasi-degildir.md) | Sunucunun yanıtladığı Auth hatası bağlantı hatası sayılmaz | 2026-12-28 | kabul | ARCH-009 |
| [D-067](decisions/D-067-bakiye-hic-okunamazsa.md) | Hiç okunamayan bakiye yazılmaz | 2026-12-28 | kabul | MOD-ECONOMY, SCR-020 |
| [D-068](decisions/D-068-kredi-duzeltmede-olmayan-hedef.md) | Kredi düzeltme olmayan kullanıcıyı invalid_input ile reddeder | 2026-12-28 | kabul | MOD-ECONOMY, FR-025 |
| [D-069](decisions/D-069-acik-pencerede-islem-hatasi.md) | Açık pencerede işlem hatası pencerenin içinde gösterilir | 2026-12-28 | kabul | UX-007, CMP-SHEET, CMP-MESSAGE |
| [D-070](decisions/D-070-fotograf-yuklemenin-sinirlari.md) | Fotoğraf yükleme 30 saniye sürebilir, sonucu belirsiz kayıtta dosya silinmez | 2026-12-28 | kabul | ARCH-010, FR-007 |
| [D-071](decisions/D-071-fotograf-yolu-kisiti.md) | Profil yalnız kullanıcının kendi klasöründeki fotoğrafı gösterebilir | 2026-12-28 | kabul | DM-PROFILES, FR-007, SEC-016 |
| [D-072](decisions/D-072-okunamayan-dosya-aski-denetimi.md) | Okunamayan dosya da askı denetimini başlatır | 2026-12-28 | kabul | ARCH-009, SEC-101 |
| [D-073](decisions/D-073-profil-ekranlarinin-gorunumu.md) | Profil ekranlarının eksik görünüm ve durumları tanımlandı | 2026-12-28 | kabul | SCR-018, SCR-019 |
| [D-074](decisions/D-074-beklenmeyen-hatada-fotograf-silinmez.md) | Profil güncellemesi beklenmeyen hatayla biterse yeni fotoğraf silinmez | 2026-12-28 | kabul | ARCH-010, FR-007 |
| [D-075](decisions/D-075-askida-ayrica-hata-gosterilmez.md) | Askıda yalnız giriş ekranındaki askı metni görünür | 2026-12-28 | kabul | UX-007, CMP-MESSAGE, SEC-101 |
| [D-076](decisions/D-076-iptalde-degisen-durum.md) | Kabul edilen başvurudan vazgeçme denemesi durum değişikliği sayılır | 2026-12-29 | kabul | MOD-BOOKINGS, FR-041, SEC-003 |
| [D-077](decisions/D-077-otomatik-tamamlamada-hatali-is.md) | Otomatik tamamlamada hata alan iş ötekileri durdurmaz | 2026-12-29 | kabul | MOD-BOOKINGS, FR-043 |
| [D-078](decisions/D-078-universite-ve-bolum-suzgeci.md) | Üniversite ve bölüm süzgeci liste fonksiyonunun parametresidir | 2026-12-30 | kabul | MOD-LISTINGS, FR-075, FR-035, DM-LISTINGS |
| [D-079](decisions/D-079-kontenjan-siniri.md) | Kontenjan 1–99 arasındadır | 2026-12-30 | kabul | MOD-LISTINGS, FR-031, DM-LISTINGS, SCR-008 |
| [D-080](decisions/D-080-kaydederken-kaldirilan-ilan.md) | Kaydederken ilan kaldırılmışsa ilan detayı açılır | 2026-12-30 | kabul | MOD-LISTINGS, SCR-008 |
| [D-081](decisions/D-081-ilan-listelerinin-dugmeleri.md) | İlan ver düğmesi iki ilan listesinde aynıdır | 2026-12-30 | kabul | MOD-LISTINGS, SCR-006, SCR-009 |
| [D-082](decisions/D-082-basvuruda-degisen-durum.md) | Başvuruda durum değişmişse bakiye de yenilenir | 2026-12-30 | kabul | MOD-LISTINGS, SCR-007 |
| [D-083](decisions/D-083-filtre-kredi-hatalari.md) | Filtrenin kredi alanları ilan formunun hatalarını kullanır | 2026-12-30 | kabul | MOD-LISTINGS, SCR-006 |
| [D-084](decisions/D-084-ilan-detayinin-iki-metni.md) | İlan detayının başvuru başlığı ve değerlendirmesiz sahip metni | 2026-12-30 | kabul | MOD-LISTINGS, SCR-007 |
| [D-085](decisions/D-085-pasif-secim-ve-uc-nokta-menusu.md) | Pasif seçim düğmelerinin ve üç nokta menüsünün görünümü | 2026-12-30 | kabul | CMP-SEGMENT, CMP-TOP-BAR, SCR-007, SCR-008 |
| [D-086](decisions/D-086-rezervasyon-detayinin-kalan-gorunumu.md) | Rezervasyon detayının adımları, açıklamaları ve düğmeleri | 2026-12-30 | kabul | SCR-012 |
| [D-087](decisions/D-087-yildizlar-ve-karsi-taraf-satiri.md) | Değerlendirme yıldızları, karşı taraf satırı ve "Sıra sende" onaylı çizimdeki gibidir | 2026-12-30 | kabul | SCR-011, SCR-012 |
| [D-088](decisions/D-088-rezervasyon-isleminde-degisen-durum.md) | Rezervasyon işleminde durum değişmişse pencere kapanır, bakiye de yenilenir | 2026-12-30 | kabul | SCR-012 |
| [D-089](decisions/D-089-gecmisteki-degerlendir-satiri.md) | Geçmiş'te "Değerlendir" yazan satır değerlendirme penceresini açar | 2026-12-30 | kabul | SCR-011, SCR-012 |
| [D-090](decisions/D-090-kredi-aktarildi-mesajinin-yeri.md) | Kredi aktarıldı mesajı değerlendirme penceresinin içinde yazar | 2026-12-30 | kabul | SCR-012 |
| [D-091](decisions/D-091-sohbet-ekraninin-gorunumu.md) | Sohbet ekranının kalan görünümü çizimdeki gibidir | 2026-12-30 | kabul | SCR-013, SCR-014 |
| [D-092](decisions/D-092-gonderilen-mesajin-durumlari.md) | Gönderilen mesajın durumu balonda yazar | 2026-12-30 | kabul | SCR-014 |
| [D-093](decisions/D-093-acik-sohbete-donus.md) | Rezervasyon detayı açık sohbete döner | 2026-12-30 | kabul | SCR-012, SCR-014 |
| [D-094](decisions/D-094-mesajin-okundu-sayilmasi.md) | Mesaj yalnız sohbet öndeyken okundu sayılır | 2026-12-30 | kabul | FR-054 |
| [D-095](decisions/D-095-canli-baglanti-kurulamazsa.md) | Canlı bağlantı en çok 5 saniye beklenir | 2026-12-30 | kabul | FR-053 |
| [D-096](decisions/D-096-mesaj-silme-onayi.md) | Mesaj silinmeden önce onay sorulur | 2026-12-30 | kabul | SCR-014 |
| [D-097](decisions/D-097-mesajin-saati.md) | Mesajın saatini sohbeti kilitleyen trigger verir | 2026-12-30 | kabul | DM-MESSAGES, FR-053, FR-054 |
| [D-098](decisions/D-098-eksik-bulmaca-saatte-bir-denenir.md) | Eksik bulmaca gün içinde her saat yeniden denenir | 2026-12-31 | kabul | FR-060, MOD-GAMES |
| [D-099](decisions/D-099-cozumu-bozuk-dosya-alinmaz.md) | Çözümü bozuk bulmaca dosyası alınamamış sayılır | 2026-12-31 | kabul | FR-060, MOD-GAMES |
| [D-100](decisions/D-100-oyunlar-ekraninda-gun-degisimi.md) | Oyunlar ekranı gün değişince yenilenir, etkin oyun yoksa bunu söyler | 2026-12-31 | kabul | FR-060, SCR-015 |
| [D-101](decisions/D-101-serinin-tamamlandigi-gun-oyunlar-ekrani.md) | Oyunlar ekranı serinin tamamlandığı günü gösterir | 2026-12-31 | kabul | FR-064, SCR-015 |
| [D-102](decisions/D-102-odul-ve-seri-metinleri-ayarlara-uyar.md) | Verilmeyecek kredi metinlerde geçmez | 2026-12-31 | kabul | FR-063, FR-064, SCR-015, SCR-016, SCR-017, SCR-028 |
| [D-103](decisions/D-103-oyun-ekranlarinin-cizimi.md) | Oyun ekranlarının ölçüleri onaylı çizimdeki gibidir | 2026-12-31 | kabul | SCR-015, SCR-016, SCR-017 |
| [D-104](decisions/D-104-dolu-tahtaya-geri-donmek.md) | Dolu kalan tahta, neden kazanılmadığını hatırlar | 2026-12-31 | kabul | FR-062, SCR-016, MOD-GAMES |
| [D-105](decisions/D-105-cozum-gonderilirken-geri-tusu.md) | Çözüm gönderilirken geri tuşu çalışmaz | 2026-12-31 | kabul | SCR-016 |
| [D-106](decisions/D-106-sudoku-tahtasinin-okunmasi.md) | Sudoku tahtası ekran okuyucuyla okunur, rakamları yazı boyutuyla büyümez | 2026-12-31 | kabul | SCR-016 |
| [D-107](decisions/D-107-defterdeki-bulmaca-satiri.md) | Defter'deki bulmaca satırı günün gerçek durumunu söyler | 2026-12-31 | kabul | SCR-028 |
| [D-108](decisions/D-108-defter-yeni-gunde-yenilenir.md) | Defter, uygulama yeni bir günde öne gelince yenilenir | 2026-12-31 | kabul | SCR-028 |
| [D-109](decisions/D-109-bildirime-dokununca-ekran-hemen-acilir.md) | Bildirime dokununca ekran beklemeden açılır | 2026-12-31 | kabul | SCR-022 |
| [D-110](decisions/D-110-hepsini-okundu-isaretlemenin-kapsami.md) | Hepsini okundu işaretlemek mesaj bildirimlerini de kapsar | 2026-12-31 | kabul | FR-054, FR-070, SCR-022, MOD-NOTIFICATIONS, MOD-CHAT |
| [D-111](decisions/D-111-okunmamis-bildirimin-okunmasi.md) | Okunmamış bildirim ekran okuyucuda da ayırt edilir | 2026-12-31 | kabul | SCR-022, SCR-028 |
| [D-112](decisions/D-112-sikayet-penceresi.md) | Şikâyet penceresinin açılışı ve ayrıntı alanı | 2027-01-01 | kabul | SCR-007, SCR-014, SCR-018 |
| [D-113](decisions/D-113-inceleme-listesi-bicimleri.md) | Şikâyet sayısının ve şikâyet edenin yazılışı | 2027-01-01 | kabul | SCR-023, SCR-024 |
| [D-114](decisions/D-114-sikayet-edilen-degerlendirmenin-puani.md) | Şikâyet edilen değerlendirmede puan görünür | 2027-01-01 | kabul | SCR-024 |
| [D-115](decisions/D-115-kalkan-icerigin-incelemesi.md) | Kalkan içeriğin incelemesinde şikâyet satırları kalır | 2027-01-01 | kabul | SCR-024 |
| [D-116](decisions/D-116-cozulmus-itiraz.md) | Bu arada çözülen itirazda listeye dönülür | 2027-01-01 | kabul | SCR-024 |
| [D-117](decisions/D-117-pencere-icinde-basari-mesaji.md) | Kullanıcı penceresinde başarı mesajı pencerenin içinde | 2027-01-01 | kabul | SCR-027 |
| [D-118](decisions/D-118-admin-hesabinin-rolu.md) | Admin hesabının rolü uygulamadan değişmez | 2027-01-01 | kabul | FR-080, SEC-009, SCR-027, MOD-ADMIN |
| [D-119](decisions/D-119-kullanici-aramasinin-metinleri.md) | Kullanıcı aramasında kısa arama ve boş liste metinleri | 2027-01-01 | kabul | SCR-027 |
| [D-120](decisions/D-120-kredi-duzeltmenin-belirsiz-sonucu.md) | Kredi düzeltmede beklenmeyen hata da belirsiz sonuçtur | 2027-01-01 | kabul | ARCH-010, FR-025, SCR-027 |
| [D-121](decisions/D-121-engel-cubugunun-duzeni.md) | Engel metni ile engeli kaldırma düğmesi yan yana | 2027-01-01 | kabul | SCR-014 |
| [D-122](decisions/D-122-engelin-yeniden-denetimi.md) | Açık sohbette engel, mesaj gelince ve uygulama öne gelince yeniden denetlenir | 2027-01-01 | kabul | SCR-014, FR-052 |
| [D-123](decisions/D-123-istatistik-sayilarinin-kapsami.md) | İstatistik sayılarına bütün kayıtlar girer | 2027-01-01 | kabul | FR-081 |
| [D-124](decisions/D-124-istatistikler-ekraninin-gorunumu.md) | İstatistikler ekranında tutarların, denetim sonucunun ve yenilemenin görünümü | 2027-01-01 | kabul | SCR-026 |
| [D-125](decisions/D-125-favorilerin-bos-gorunumleri.md) | Favoriler ekranının boş görünümleri | 2027-01-01 | kabul | SCR-010 |
| [D-126](decisions/D-126-kalbin-gorundugu-ilanlar.md) | Moderatörün kaldırdığı ilanda favori düğmesi yoktur | 2027-01-01 | kabul | SCR-007 |
| [D-127](decisions/D-127-queensguard-tahtasinin-cizgileri.md) | Queensguard'da en koyu bölgenin çizgileri beyazdır, hatalı tacın altı çizilir | 2027-01-01 | kabul | SCR-017 |
| [D-128](decisions/D-128-queensguard-karelerinin-okunmasi.md) | Queensguard karesi ekran okuyucuda bölgesiyle okunur | 2027-01-01 | kabul | SCR-017 |
| [D-129](decisions/D-129-elle-denemelerin-duzeni.md) | Teslimdeki elle denemeler bir telefon ve bir öykünücüyle yapılır, kayıt adımı tekrarlanmaz | 2027-01-02 | kabul | ARCH-013 |
| [D-130](decisions/D-130-ekran-karsilastirmasinin-kaydi.md) | Teslimdeki ekran karşılaştırması P-20'nin çalıştırma günlüğüne yazılır | 2027-01-02 | yerine-gecti | NFR-002, ARCH-013 |
| [D-131](decisions/D-131-promptlarda-tarihce-yok.md) | Promptlarda tarihçe bölümü yoktur; çalıştırma kaydı ayrı dosyadadır | 2027-01-02 | kabul | ARCH-013, NFR-002 |
<!-- PDD:KARARLAR:BITIS -->

## Kapsama

<!-- PDD:KAPSAMA:BASLANGIC -->
| Tür | Tanımlı | Aktif promptta | Kapsanmayan |
|---|---|---|---|
| ARCH | 13 | 13 |  |
| CMP | 17 | 17 |  |
| DM | 24 | 24 |  |
| FR | 45 | 45 |  |
| MOD | 9 | 9 |  |
| NFR | 3 | 3 |  |
| ROLE | 3 | 3 |  |
| SCR | 28 | 28 |  |
| SEC | 34 | 34 |  |
| UX | 11 | 11 |  |
<!-- PDD:KAPSAMA:BITIS -->
