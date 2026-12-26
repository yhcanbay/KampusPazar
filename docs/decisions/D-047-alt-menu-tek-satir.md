---
id: D-047
baslik: Alt menüdeki adlar her yazı boyutunda tek satırdır
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-26 (P-02'nin incelenmesi)
etkilenen_idler: [CMP-BOTTOM-NAV, NFR-002]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 29 -> 30
yerine_gectigi: null
yerine_gecen: null
---

# D-047 — Alt menüdeki adlar her yazı boyutunda tek satırdır

## Bağlam

Alt menü, uygulamanın yazı tipiyle 360 birim genişlikte ölçüldü. Yazı boyutu %130 iken "Rezervasyon" iki satıra bölünüyor ve 64 birimlik çubuğun üstünden 2, altından 6 birim taşıyor.

## Önceki durum

Simge ile ad arası 3 birimdi ve %130 ölçekte adlar iki satıra sarılabiliyordu.

## Karar

Alt menüdeki adlar her yazı ölçeğinde tek satırdır; yazı büyütülünce en uzun ad hücresine sığdığı kadar büyür ve çubuk 64 birim kalır. Simge ile ad arası 4 birimdir.

## Gerekçe

Taşma NFR-002 ile çelişir. Flutter'ın `NavigationBar` bileşeninde simge ile ad arası en az 4 birimdir.

## Değerlendirilen seçenekler

- **Çubuğun yükselmesi:** Adlar %130'a kadar büyür; uzun ad kelimenin ortasından bölünür ve çubuk yaklaşık 80 birime çıkar.
- **Tek satır (seçilen):** Çubuk değişmez. 360 birimlik telefonda büyüme yaklaşık %8'de durur.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 2: CMP-BOTTOM-NAV.
- **Promptlar:** P-00 (8 → 9), P-02 (6 → 7).
- **Kod:** P-01'in kodu etkilenmez; alt menünün görünüşü P-02'de yazılır.
