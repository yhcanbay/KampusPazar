---
id: D-001
baslik: Uygulamanın adı KampüsMentör
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [FR-003, FR-005, UX-004, SCR-001, SCR-003]
etkilenen_dokumanlar:
  - docs/01-project-overview.md: 1 -> 2
  - docs/02-functional-requirements.md: 1 -> 2
  - docs/05-ui-ux-guidelines.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-001 — Uygulamanın adı KampüsMentör

## Bağlam

Prompt planı onaylanırken uygulama adının daha iyi bir adla değiştirilmesi istendi. Kod yazılmadığı için değişiklik yalnız dokümanları etkiler.

## Önceki durum

Uygulamanın adı "KampüsPazar"dı.

## Karar

Uygulamanın adı KampüsMentör'dür.

- Ad; giriş ve doğrulama ekranlarında, uygulama simgesinin altında, e-posta konusu ve metninde, dokümanlarda böyle yazılır.
- Uygulama kimliğinde ad `kampusmentor` diye geçer (D-007).
- GitHub deposunun, proje klasörünün ve tasarım dosyasının adı değişmez.

## Gerekçe

"Pazar" alışverişi çağrıştırıyor; uygulama ise öğrencilerin birbirine yol göstermesini anlatıyor.

## Değerlendirilen seçenekler

- **KampüsPazar —** hazırdı; kredinin para gibi algılanmasına yol açabilirdi.
- **KampüsMentör —** yardımlaşmayı doğrudan söylüyor; seçildi.

## Etkiler

- **Dokümanlar:** `01` giriş ve 1 · `02` FR-003, FR-005 e-posta metinleri · `05` UX-004, SCR-001, SCR-003. Ayrıca `PDD.md`, `TODO.md` ve `AGENTS.md` başlıkları.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
