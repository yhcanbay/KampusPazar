---
id: D-025
baslik: resolved_by alanı itirazı çözen moderatörü ya da admini gösterir
tarih: 2026-12-23
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-23
etkilenen_idler: [DM-ESCROWS]
etkilenen_dokumanlar:
  - docs/04-database-design.md: 7 -> 8
yerine_gectigi: null
yerine_gecen: null
---

# D-025 — resolved_by alanı itirazı çözen moderatörü ya da admini gösterir

## Bağlam

Lint raporunun D1 bulgusu: itirazı taraf olmayan moderatör ya da admin çözer (SEC-004, D-016), alanın açıklaması ise yalnız moderatörü söylüyordu.

## Önceki durum

DM-ESCROWS: "itirazı çözen moderatör".

## Karar

`escrows.resolved_by` alanının açıklaması "itirazı çözen moderatör ya da admin" olur.

## Gerekçe

Alan, kararı kim verdiyse onu gösterir; `reports.handled_by` alanıyla aynı biçimde yazılır.

## Değerlendirilen seçenekler

Başka seçenek değerlendirilmedi.

## Etkiler

- **Dokümanlar:** `04` → DM-ESCROWS.
- **Promptlar:** P-03: rev 2 → 3 (D-024 ile birlikte).
- **Kod:** Henüz kod yok.
