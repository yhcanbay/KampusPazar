---
tur: indeks
---

# PDD İndeksi

> Projenin dokümanları, kararları ve promptları. İşaretli bloklar `pdd-kontrol.mjs --index` ile yeniden üretilir; elle düzenlemeyin.

Kurallar: [`PDD.md`](PDD.md) · Sıradaki iş ve açık kararlar: [`TODO.md`](TODO.md) · Son sağlık raporu: [`lint-report.md`](lint-report.md)

## Dokümanlar

<!-- PDD:DOKUMANLAR:BASLANGIC -->
| Doküman | Durum | Rev | Son karar |
|---|---|---|---|
| [01-project-overview.md](01-project-overview.md) | onayli | 2 | D-001 |
| [02-functional-requirements.md](02-functional-requirements.md) | onayli | 5 | D-009 |
| [03-technical-architecture.md](03-technical-architecture.md) | onayli | 3 | D-008 |
| [04-database-design.md](04-database-design.md) | onayli | 3 | D-006 |
| [05-ui-ux-guidelines.md](05-ui-ux-guidelines.md) | onayli | 9 | D-010 |
| [06-authentication-authorization.md](06-authentication-authorization.md) | onayli | 2 | D-008 |
| [modules/admin.md](modules/admin.md) | onayli | 2 | D-003 |
| [modules/auth.md](modules/auth.md) | onayli | 1 | — |
| [modules/bookings.md](modules/bookings.md) | onayli | 1 | — |
| [modules/chat.md](modules/chat.md) | onayli | 3 | D-009 |
| [modules/economy.md](modules/economy.md) | onayli | 1 | — |
| [modules/games.md](modules/games.md) | onayli | 1 | — |
| [modules/listings.md](modules/listings.md) | onayli | 2 | D-003 |
| [modules/moderation.md](modules/moderation.md) | onayli | 1 | — |
| [modules/notifications.md](modules/notifications.md) | onayli | 1 | — |
<!-- PDD:DOKUMANLAR:BITIS -->

## Promptlar

Çalıştırma sırası önkoşullara göredir.

<!-- PDD:PROMPTLAR:BASLANGIC -->
| Prompt | Başlık | Durum | Rev | Kod | Önkoşul | Uyarı |
|---|---|---|---|---|---|---|
| [P-00](prompts/P-00-temel.md) | Temel bağlam ve kodlama kuralları | taslak | 2 | — | — |  |
| [P-01](prompts/P-01-iskelet.md) | Proje iskeleti ve Supabase bağlantısı | taslak | 2 | 0 | P-00 |  |
| [P-02](prompts/P-02-tema-ve-bilesenler.md) | Tema ve ortak bileşenler | taslak | 2 | 0 | P-01 |  |
| [P-03](prompts/P-03-tablolar.md) | Tablolar ve ilk veriler | taslak | 1 | 0 | P-01 |  |
| [P-04](prompts/P-04-yetki-kurallari.md) | Yetki kuralları ve askı kontrolü | taslak | 2 | 0 | P-03 |  |
| [P-05](prompts/P-05-kimlik-dogrulama.md) | Kayıt, giriş, şifre ve test hesapları | taslak | 1 | 0 | P-02, P-04 |  |
| [P-06](prompts/P-06-kredi-ekonomisi.md) | Kredi ekonomisi | taslak | 1 | 0 | P-05 |  |
| [P-07](prompts/P-07-profil.md) | Profil | taslak | 1 | 0 | P-06 |  |
| [P-08](prompts/P-08-rezervasyon-fonksiyonlari.md) | Rezervasyon ve emanet fonksiyonları | taslak | 2 | 0 | P-06 |  |
| [P-09](prompts/P-09-ilanlar.md) | İlanlar ve başvuru | taslak | 3 | 0 | P-07, P-08 |  |
| [P-10](prompts/P-10-rezervasyon-ekranlari.md) | Rezervasyon ekranları | taslak | 3 | 0 | P-09 |  |
| [P-11](prompts/P-11-sohbet.md) | Sohbet | taslak | 2 | 0 | P-10 |  |
| [P-12](prompts/P-12-gunluk-oyunlar.md) | Günlük oyunlar ve Sudoku | taslak | 2 | 0 | P-06 |  |
| [P-13](prompts/P-13-defter-ve-bildirimler.md) | Defter ekranı ve bildirimler | taslak | 1 | 0 | P-11, P-12 |  |
| [P-14](prompts/P-14-moderasyon.md) | Şikâyet, itiraz ve askıya alma | taslak | 3 | 0 | P-11 |  |
| [P-15](prompts/P-15-kullanici-yonetimi.md) | Kullanıcı yönetimi | taslak | 2 | 0 | P-14 |  |
| [P-16](prompts/P-16-engelleme.md) | Engelleme | taslak | 1 | 0 | P-11 |  |
| [P-17](prompts/P-17-istatistikler.md) | İstatistikler | taslak | 1 | 0 | P-15 |  |
| [P-18](prompts/P-18-favoriler.md) | Favoriler | taslak | 3 | 0 | P-09 |  |
| [P-19](prompts/P-19-queensguard.md) | Queensguard ekranı | taslak | 2 | 0 | P-12 |  |
| [P-20](prompts/P-20-uctan-uca.md) | Uçtan uca senaryolar ve yetki testleri | taslak | 1 | 0 | P-13, P-15 |  |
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
<!-- PDD:KARARLAR:BITIS -->

## Kapsama

<!-- PDD:KAPSAMA:BASLANGIC -->
| Tür | Tanımlı | Aktif promptta | Kapsanmayan |
|---|---|---|---|
| ARCH | 12 | 0 | ARCH-001, ARCH-002, ARCH-003, ARCH-004, ARCH-005, ARCH-006, ARCH-007, ARCH-008 … |
| CMP | 16 | 0 | CMP-PAPER, CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-CREDIT, CMP-BUTTON-PRIMARY, CMP-BUTTON-SECONDARY, CMP-BOTTOM-NAV, CMP-BADGE … |
| DM | 24 | 0 | DM-UNIVERSITIES, DM-DEPARTMENTS, DM-PROFILES, DM-ROLES, DM-USER-ROLES, DM-CATEGORIES, DM-LISTINGS, DM-BOOKINGS … |
| FR | 45 | 0 | FR-001, FR-002, FR-003, FR-004, FR-005, FR-006, FR-007, FR-020 … |
| MOD | 9 | 0 | MOD-ADMIN, MOD-AUTH, MOD-BOOKINGS, MOD-CHAT, MOD-ECONOMY, MOD-GAMES, MOD-LISTINGS, MOD-MODERATION … |
| NFR | 3 | 0 | NFR-001, NFR-002, NFR-003 |
| ROLE | 3 | 0 | ROLE-ADMIN, ROLE-MODERATOR, ROLE-STUDENT |
| SCR | 28 | 0 | SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SCR-006, SCR-007, SCR-008 … |
| SEC | 34 | 0 | SEC-001, SEC-002, SEC-003, SEC-004, SEC-005, SEC-006, SEC-007, SEC-008 … |
| UX | 10 | 0 | UX-001, UX-002, UX-003, UX-004, UX-005, UX-006, UX-007, UX-008 … |
<!-- PDD:KAPSAMA:BITIS -->
