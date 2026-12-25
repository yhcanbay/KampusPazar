---
id: D-031
baslik: Görsel kabulü ve kredi onay metinlerini sabitle
tarih: 2026-12-25
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-25 (yedi maddelik karar paketi)
etkilenen_idler: [FR-042, FR-044, UX-006, NFR-002, CMP-PAGE-SCAFFOLD, SCR-012, SCR-017, SCR-024]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 16 -> 17
  - docs/05-ui-ux-guidelines.md: 22 -> 23
  - docs/03-technical-architecture.md: 6 -> 7
yerine_gectigi: null
yerine_gecen: null
---

# D-031 — Görsel kabulü ve kredi onay metinlerini sabitle

## Bağlam

Kredi onay metni brüt emaneti net ödeme gibi gösteriyordu. Ortak sayfa ve oyun tahtası için iki uygulamanın karşılaştırılabileceği sabit ölçüler gerekiyordu.

## Karar

Alıcı onayında net aktarım ve kesinti ayrı yazılır. İtiraz iadesinde iade tutarı ayrı bir cümleyle görünür.

Standart sayfa iskeletinin içerik başlangıcında ve sonunda `space.lg`, iki yatay kenarında `space.lg` boşluk vardır. Kenar notlu listeler yatay yerleşimde CMP-MARGIN-ROW ölçülerini kullanır. Sabit düğme alanı güvenli alanın üstünde başlar, dört kenardan `space.lg` iç boşluk alır. Birden çok düğme arasında `space.sm` bırakılır. İçerik kaydırılabilir, sabit düğme alanı yerinde kalır.

Görsel kabul için varsayılan görünüm 360 × 800 Flutter mantıksal birim, piksel oranı 1, açık tema, `tr_TR`, Türkiye yerel saati ve 20 Aralık 2026 14.30 örnek saatidir. Her iki çıktıda aynı örnek isim, tutar, tarih, rol ve ekran durumu kullanılır. Yerleşim, tokenlar, bileşen varlığı ve birebir metin %100 yazı ölçeğinde, taşma ve okunabilirlik ayrıca %130 ölçeğinde karşılaştırılır.

Bitişik hücre sınırları 1 birim `color.divider`, farklı bölge sınırları ve dış çerçeve 2 birim `color.primary`. Komşuluk ortak kenardır. Bölge etiketleri sayısal artan sırayla, tonlar `color.surface`, `color.grid`, `color.nav-border`, `color.divider` sırasıyla denenir. İlk geçerli renk dizisi seçilir. Dört tonla geçerli dizi yoksa her bölgeye kendinden önce atanmış komşularda en az kullanılan ton verilir, eşitlikte listedeki ilk ton kullanılır. Taç hücre kenarının %60 genişliğindedir ve ortalanır. `24 × 24` çizim alanında dolu, çerçevesiz yol noktaları sırayla `(3,7), (8,12), (12,4), (16,12), (21,7), (19,18), (5,18)` olur ve başlangıç noktasına kapanır. Normal taç `color.primary`, hatalı taç `color.note` ve altı çizilidir.

## Etkiler

- Ortak yazı tipinin indirileceği kaynak revizyonu sabitlendi. [Upstream kaynak bilgisi](https://github.com/google/fonts/blob/main/ofl/atkinsonhyperlegiblenext/upstream_info.md), [TTF dosyaları](https://github.com/googlefonts/atkinson-hyperlegible-next/tree/main/fonts/ttf)

- Dokümanlar [02-functional-requirements.md](../02-functional-requirements.md), [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md), [03-technical-architecture.md](../03-technical-architecture.md).
- Promptlar P-00, P-02, P-10, P-14, P-19, P-20.
- Uygulama, ilgili promptların kullanıcı incelemesi ve onayından sonra yapılır.
