---
id: D-010
baslik: Rezervasyon, moderasyon ve onay pencerelerinin kalan ayrıntıları
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [SCR-008, SCR-010, SCR-011, SCR-012, SCR-017, SCR-024, SCR-027]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 8 -> 9
yerine_gectigi: null
yerine_gecen: null
---

# D-010 — Rezervasyon, moderasyon ve onay pencerelerinin kalan ayrıntıları

## Bağlam

D-009'dan sonra promptlar ters yönden tarandı: dokümanlarda olmayan ne var? Kullanıcının gördüğü yedi ayrıntı daha çıktı.

## Önceki durum

Tanımlı değildi.

## Karar

1. **Rezervasyonlarım:** Süren işler hepsi birden, Geçmiş 20'şer yüklenir.
2. **Rezervasyon detayı:** Son adımın adı iş bitene kadar "Sonuç"tur. Biten işte gerçekleşmemiş adımlar gösterilmez. Açıklama metni olmayan durumda yalnız durum adı görünür.
3. **Yeni ilan:** [Yayınla] başarılı olunca ilanın detayı açılır.
4. **Moderasyon:** İçerik kaldırılırken kullanıcı da askıya alınıyorsa yalnız askı onayı sorulur.
5. **Favoriler:** İlan favoriden yalnız ilan detayında çıkarılır.
6. **Onay düğmeleri:** Başvurudan vazgeçmede [Vazgeç], moderatörlüğü geri almada [Geri al], tahtayı temizlemede [Temizle].
7. **Queensguard:** Tahta boşken [Tahtayı temizle] pasiftir.

## Gerekçe

Süren işlerin sayısı azdır ve iki bölüme ayrıldıkları için hepsi birlikte gerekir. Üst üste iki onay sormak, kullanıcıyı okumadan onaylamaya alıştırır. Ötekilerde en sade yol seçildi.

## Değerlendirilen seçenekler

- **Süren işleri de 20'şer yüklemek —** bölümler sayfa geldikçe yer değiştirir.
- **Kaldırma ve askı için iki ayrı onay —** aynı kararı iki kez sorar.
- **Favoriler listesine çıkarma düğmesi koymak —** bir dokunuş kazandırır; yanlışlıkla çıkarmaya açıktır.

## Etkiler

- **Dokümanlar:** `05` → SCR-008, SCR-010, SCR-011, SCR-012, SCR-017, SCR-024, SCR-027.
- **Promptlar:** P-09, P-10, P-14, P-18: rev 2 → 3 · P-15, P-19: rev 1 → 2. Ötekilerin gövdesi değişmedi.
- **Kod:** Henüz kod yok.
