---
id: D-022
baslik: İşlem anahtarı bir kez üretilir, içerik değişse de aynı kalır
tarih: 2026-12-23
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-23
etkilenen_idler: [ARCH-009, ARCH-010, FR-025, FR-030, SCR-008, SCR-027]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 8 -> 9
  - docs/03-technical-architecture.md: 4 -> 5
  - docs/04-database-design.md: 5 -> 6
  - docs/05-ui-ux-guidelines.md: 16 -> 17
yerine_gectigi: null
yerine_gecen: null
---

# D-022 — İşlem anahtarı bir kez üretilir, içerik değişse de aynı kalır

## Bağlam

Lint raporunun O1 bulgusu: anahtarın üretildiği an ARCH-010 ve P-00'da "düğmeye ilk basıldığında", P-09'da "form açıldığında", P-15'te "pencere açıldığında" diye yazıyordu. Zaman aşımından sonra içerik değiştirilirse ne olacağı da tanımlı değildi: kredi düzeltmede yeni tutar uygulanmadığı hâlde "Kredi düzeltildi." yazılıyor, ilanda kullanıcının son düzeltmesi kayboluyordu.

## Önceki durum

ARCH-010 anahtarı düğmeye ilk basıldığında üretiyordu. `admin_adjust_balance`, aynı `request_id` ile gelen ikinci çağrıda içeriğe bakmadan güncel bakiyeyi dönüyordu. ARCH-009'da (D-011) yeniden gönderilen ilanda `alreadyExists` doğrudan başarı sayılıyordu.

## Karar

İşlem anahtarı ilan formu ya da kredi düzeltme penceresi açılınca, mesajda ise gönderilirken bir kez üretilir; içerik değişse de yeniden denemede aynı kalır.

- **Kredi düzeltme:** `admin_adjust_balance`, aynı `request_id` aynı kullanıcı, tutar ve gerekçeyle gelirse güncel bakiyeyi döner. Biri farklıysa `state_changed` döner ve hiçbir şey yazmaz; ekran güncel bakiyeyi gösterir ve pencere için yeni anahtar üretir.
- **İlan formu:** İlk gönderimden sonra tür seçimi pasif olur. `alreadyExists` dönerse formdaki son içerik aynı ilana güncelleme olarak gönderilir; o da başarılıysa "İlanın yayında." gösterilir.

D-011'in yalnız ilanla ilgili ifadesi değişir; `alreadyExists` kodu ve öteki kullanımları geçerlidir.

## Gerekçe

Aynı anahtar ikinci kaydı önler; içeriğin karşılaştırılması da yapılmamış bir işlemin yapılmış gibi görünmesini önler. Yayınlanan ilanın türü değiştirilemediği için (FR-030) tür, ilk gönderimden sonra formda da değiştirilemez.

## Değerlendirilen seçenekler

- **Anahtarı düğmeye her basışta üretmek —** zaman aşımından sonra ikinci ilan ya da ikinci düzeltme oluşurdu.
- **İçerik değişince yeni anahtar üretmek —** ilk deneme sunucuda yapılmışsa yine iki kayıt oluşurdu.
- **Anahtarı koruyup içeriği karşılaştırmak —** seçildi.

## Etkiler

- **Dokümanlar:** `02` → FR-025, FR-030 (birer iş kuralı ve kabul kriteri) · `03` → ARCH-009, ARCH-010 · `04` → 4 (`admin_adjust_balance`) · `05` → SCR-008, SCR-027.
- **Promptlar:** P-00: rev 3 → 4 · P-06: rev 1 → 2 · P-09: rev 4 → 5 · P-15: rev 2 → 3. P-11 kurala zaten uyuyordu.
- **Kod:** Henüz kod yok.
