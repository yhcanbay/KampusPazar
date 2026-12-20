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
| [01-project-overview.md](01-project-overview.md) | onayli | 1 | — |
| [02-functional-requirements.md](02-functional-requirements.md) | onayli | 1 | — |
| [03-technical-architecture.md](03-technical-architecture.md) | onayli | 1 | — |
| [04-database-design.md](04-database-design.md) | onayli | 1 | — |
| [05-ui-ux-guidelines.md](05-ui-ux-guidelines.md) | onayli | 1 | — |
| [06-authentication-authorization.md](06-authentication-authorization.md) | onayli | 1 | — |
| [modules/admin.md](modules/admin.md) | onayli | 1 | — |
| [modules/auth.md](modules/auth.md) | onayli | 1 | — |
| [modules/bookings.md](modules/bookings.md) | onayli | 1 | — |
| [modules/chat.md](modules/chat.md) | onayli | 1 | — |
| [modules/economy.md](modules/economy.md) | onayli | 1 | — |
| [modules/games.md](modules/games.md) | onayli | 1 | — |
| [modules/listings.md](modules/listings.md) | onayli | 1 | — |
| [modules/moderation.md](modules/moderation.md) | onayli | 1 | — |
| [modules/notifications.md](modules/notifications.md) | onayli | 1 | — |
<!-- PDD:DOKUMANLAR:BITIS -->

## Promptlar

Çalıştırma sırası önkoşullara göredir.

<!-- PDD:PROMPTLAR:BASLANGIC -->
| Prompt | Başlık | Durum | Rev | Kod | Önkoşul | Uyarı |
|---|---|---|---|---|---|---|
| [P-00](prompts/P-00-temel.md) | Temel bağlam ve kodlama kuralları | taslak | 0 | — | — | ⚠ prompt bayat |
<!-- PDD:PROMPTLAR:BITIS -->

## Kararlar

<!-- PDD:KARARLAR:BASLANGIC -->
| Karar | Başlık | Tarih | Durum | Etkilenen |
|---|---|---|---|---|
<!-- PDD:KARARLAR:BITIS -->

## Kapsama

<!-- PDD:KAPSAMA:BASLANGIC -->
| Tür | Tanımlı | Aktif promptta | Kapsanmayan |
|---|---|---|---|
| ARCH | 11 | 0 | ARCH-001, ARCH-002, ARCH-003, ARCH-004, ARCH-005, ARCH-006, ARCH-007, ARCH-008 … |
| CMP | 14 | 0 | CMP-PAPER, CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-CREDIT, CMP-BUTTON-PRIMARY, CMP-BUTTON-SECONDARY, CMP-BOTTOM-NAV, CMP-TOP-BAR … |
| DM | 24 | 0 | DM-UNIVERSITIES, DM-DEPARTMENTS, DM-PROFILES, DM-ROLES, DM-USER-ROLES, DM-CATEGORIES, DM-LISTINGS, DM-BOOKINGS … |
| FR | 45 | 0 | FR-001, FR-002, FR-003, FR-004, FR-005, FR-006, FR-007, FR-020 … |
| MOD | 9 | 0 | MOD-ADMIN, MOD-AUTH, MOD-BOOKINGS, MOD-CHAT, MOD-ECONOMY, MOD-GAMES, MOD-LISTINGS, MOD-MODERATION … |
| NFR | 3 | 0 | NFR-001, NFR-002, NFR-003 |
| ROLE | 3 | 0 | ROLE-ADMIN, ROLE-MODERATOR, ROLE-STUDENT |
| SCR | 28 | 0 | SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SCR-006, SCR-007, SCR-008 … |
| SEC | 34 | 0 | SEC-001, SEC-002, SEC-003, SEC-004, SEC-005, SEC-006, SEC-007, SEC-008 … |
| UX | 7 | 0 | UX-001, UX-002, UX-003, UX-004, UX-005, UX-006, UX-007 |
<!-- PDD:KAPSAMA:BITIS -->
