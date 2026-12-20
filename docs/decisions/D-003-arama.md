---
id: D-003
baslik: Aramanın kapsamı ve çalışma anı
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [FR-035, FR-071, FR-075, FR-080, SCR-006, SCR-027]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 2 -> 3
  - docs/04-database-design.md: 1 -> 2
  - docs/05-ui-ux-guidelines.md: 3 -> 4
  - docs/modules/listings.md: 1 -> 2
  - docs/modules/admin.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-003 — Aramanın kapsamı ve çalışma anı

## Bağlam

İlan aramasının hangi alanlara baktığı ve aramanın ne zaman başladığı yazılı değildi. Engelleme ve askı kuralları da bütün ilan listelerinde aynı biçimde uygulanmak zorunda.

## Önceki durum

FR-075 yalnız "metin" ile arandığını söylüyordu.

## Karar

İlan araması başlığa ve açıklamaya, kullanıcı araması ad soyada (adminde e-postaya da) bakar; ikisi de büyük ve küçük harf ayırmaz. Arama, klavyedeki ara tuşuna basınca çalışır. Listelenebilecek ilanları bütün ekranlar için tek bir fonksiyon döner: `get_listed_listings(search)`.

## Gerekçe

Yazarken arama her harfte istek gönderir. Tek fonksiyon, görünürlük kuralının ekranlar arasında ayrışmasını önler.

## Değerlendirilen seçenekler

- **Yazarken arama —** daha hızlı hissettirir; gereksiz istek üretir.
- **Ara tuşuyla —** basit ve öngörülebilir; seçildi.

## Etkiler

- **Dokümanlar:** `02` FR-075, FR-080 · `04` → 4 (`get_listed_listings`) · `05` SCR-006, SCR-027 · `modules/listings` 6 · `modules/admin` 5.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
