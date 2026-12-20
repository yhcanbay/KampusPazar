---
id: D-009
baslik: Ekranların ve davranışların kalan ayrıntıları
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [FR-033, FR-054, FR-062, FR-071, UX-010, CMP-MESSAGE, SCR-007, SCR-008, SCR-012, SCR-016, SCR-023]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 4 -> 5
  - docs/05-ui-ux-guidelines.md: 7 -> 8
  - docs/modules/chat.md: 2 -> 3
yerine_gectigi: null
yerine_gecen: null
---

# D-009 — Ekranların ve davranışların kalan ayrıntıları

## Bağlam

Promptlar derlenirken, dokümanlarda yazmayan on küçük ayrıntı belirlemek gerekti. Bunlar kullanıcının gördüğü davranışlar olduğu için dokümanlarda durmalıdır.

## Önceki durum

Tanımlı değildi. Favoriler listesinin "en yeni üstte" sırasının ilan tarihine mi, favoriye eklenme zamanına mı baktığı belirsizdi.

## Karar

1. **Geri tuşu:** Başka sekmedeyken Defter'e döner, Defter'deyken uygulamadan çıkar. Sekme değişince filtreler korunur.
2. **Yeni ilan formu:** "Yardım istiyorum", "Uzaktan" ve kontenjan 1 ile açılır.
3. **İlan detayı:** Duraklatılmış ve kapalı ilanda durum adı yazar. İlan sahibi favori düğmesini görmez.
4. **Favoriler:** İlanın yayın tarihine göre sıralanır.
5. **Engelleme:** Aralarında engelleme olan kişinin ilanına başvuru "Bu arada durum değişti" mesajıyla reddedilir.
6. **Sudoku:** Hücredeki rakamın tuşuna yeniden basınca rakam silinir. Yanlış bulunan dolu tahta, bir hücresi değişmeden yeniden gönderilmez.
7. **Sohbet:** Silinen ve kaldırılan mesajlar okunmamış sayısına girmez.
8. **İtiraz:** Rezervasyon detayındaki başlıklar "İtiraz nedeni" ve "Moderatörün gerekçesi"dir.
9. **Moderasyon:** Şikâyet ve itiraz listeleri sayfalara bölünmez.
10. **Genel:** Metinlerin başındaki ve sonundaki boşluklar silinir (şifre hariç); saatler telefonun saatiyle, puan tek ondalıkla yazılır; kısa mesaj 4 saniye görünür.

## Gerekçe

Seçimler Android'in alışılmış davranışlarına ve en az iş gerektiren yola göre yapıldı. Engelleme mesajı, kullanıcıya engellendiğini söylemez. Moderasyonda yalnız açık kayıtlar listelendiği için sayfalamaya gerek yoktur.

## Değerlendirilen seçenekler

- **Ayrıntıları yalnız promptlarda bırakmak —** daha az iş; dokümanlarla promptlar ayrışır ve bir sonraki derlemede kaybolabilir.
- **Dokümanlara işlemek —** seçildi.

## Etkiler

- **Dokümanlar:** `02` FR-033, FR-054, FR-062, FR-071 · `05` UX-010 eklendi; CMP-MESSAGE, 4. bölüm (geri tuşu), SCR-007, SCR-008, SCR-012, SCR-016, SCR-023 · `modules/chat` → 5.
- **Promptlar:** P-00, P-01, P-02, P-04, P-08, P-09, P-10, P-11, P-12, P-14 ve P-18: rev 1 → 2. Ötekilerin gövdesi değişmedi.
- **Kod:** Henüz kod yok.
