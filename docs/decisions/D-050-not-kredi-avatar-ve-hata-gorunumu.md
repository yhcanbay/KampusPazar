---
id: D-050
baslik: Kenar notu, kredi, avatar ve yükleme hatasının görünümü
tarih: 2026-12-26
durum: kabul
karar_veren: proje sahibi
kaynak: P-02 çalıştırması 2026-12-26
etkilenen_idler: [CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-INPUT, CMP-AVATAR, UX-001]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 32 -> 33
yerine_gectigi: null
yerine_gecen: null
---

# D-050 — Kenar notu, kredi, avatar ve yükleme hatasının görünümü

## Bağlam

P-02 kodlanırken bazı hizalama, boyut ve renkler promptta yoktu.

## Önceki durum

Kenar notunun hizası, kredi dairesinin satırdaki dikey yeri, avatar baş harflerinin boyutu, göz simgesinin rengi ve yükleme hatasının görünümü yazılı değildi.

## Karar

- **Kenar notu:** sola yaslı; solunda `space.md`, sağında 6 birim boşluk; ilk satırı başlıkla aynı hizada.
- **Kredi dairesi:** liste öğesinde satırın üstüne hizalı.
- **Avatar:** baş harfler 44 birimlik görselde 16, 72 birimlikte 24.
- **Göz simgesi:** `color.text-secondary`.
- **Yükleme hatası:** ekranın ortasında, ortalı; 24 birimlik `color.error` simge, `text.body` `color.error` metin, ikincil düğme; araları `space.md`.

## Gerekçe

İlk dört madde onaylı ekran çizimlerinden alındı. Yükleme hatasının çizimi yoktur; UX-007 onu ekranın ortasında ister, UX-009 boş durum dışındaki simgeleri 24 birim sayar.

## Değerlendirilen seçenekler

- **Yükleme hatasının boş durum gibi sola hizalanması:** UX-007'deki "ekranın ortasında" kuralına uymaz.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 2: CMP-MARGIN-ROW, CMP-LIST-ITEM, CMP-INPUT, CMP-AVATAR; 3: UX-001. [TODO.md](../TODO.md).
- **Promptlar:** P-00 (9 → 10), P-02 (7 → 8). `05`'ten derlenen öteki promptların gövdesi değişmedi; yalnız kaynak sürümleri güncellendi.
- **Kod:** P-02'nin kodu bu değerlerledir.
