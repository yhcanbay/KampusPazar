---
id: D-067
baslik: Hiç okunamayan bakiye yazılmaz
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-28, P-06'nın okunması
etkilenen_idler: [MOD-ECONOMY, SCR-020]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 37 -> 38
  - docs/modules/economy.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-067 — Hiç okunamayan bakiye yazılmaz

## Bağlam

Bakiye yenilenemezse eski değer ekranda kalıyor. Oturum açılınca yapılan ilk okuma başarısız olursa eski değer yoktur; bu durumda ne görüneceği yazılı değildi.

## Önceki durum

Tanımlı değildi.

## Karar

Bakiye hiç okunamadıysa Kredi hareketleri ekranında yalnız UX-001'deki hata ve "Tekrar dene" görünür; düğme bakiyeyi de yeniden okur. Bakiyeyi gösteren öteki yerlerde kredi bilgisi yazılmaz.

## Gerekçe

Bilinmeyen bakiyeyi 0 göstermek kullanıcıyı yanıltır. Kredi hareketleri ekranının konusu bakiyedir, orada hata açıkça söylenir; öteki ekranlar bakiye olmadan da kullanılabilir.

## Değerlendirilen seçenekler

- **0 kredi yazmak:** Yerleşim değişmez; kullanıcı kredisinin silindiğini sanabilir.
- **Bakiyeyi gösteren her ekranda hata göstermek:** Bir bilgi okunamadı diye bütün ekran kullanılamaz.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-020. [modules/economy.md](../modules/economy.md) → 8.
- **Promptlar:** P-06 (7 → 8). `04`, `05` ve `modules/economy` dokümanlarından derlenen öteki promptlarda bu karar gövdeyi değiştirmedi; kaynak sürümleri güncellendi.
- **Kod:** henüz yazılmadı.
