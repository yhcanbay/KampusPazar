---
tur: rapor
guncelleme: 2026-12-20
---

# PDD Sağlık Raporu — 2026-12-20

> 15 doküman · 1 prompt (boş şablon) · 0 karar kaydı · Y:0 O:1 D:0. Açık tek bulgu: sohbet okununca o sohbetin bildirimi okunmamış kalıyor.

Mekanik denetim temizdir. Dokümanlar birbirine karşı okundu; kod ve aktif prompt olmadığı için prompt ve kod kontrolleri bu turda uygulanmadı.

## Özet

| Kategori | Y | O | D |
|---|---|---|---|
| Bildirim davranışı (`02` ↔ `05`) | 0 | 1 | 0 |

## Bulgular

### O1 — Bildirim: sohbet okununca bildirimi okunmamış kalıyor

- Etkilenen: FR-054, FR-070, `04` → 4
- Bulgu: Bir sohbetin okunmamış `new_message` bildirimi varken yenisi yazılmaz. Kullanıcı mesajı bildirimden değil Sohbet sekmesinden okursa bildirim okunmamış kalır. Zildeki sayı düşmez ve o sohbetten gelen sonraki mesajlar için bildirim oluşmaz.
- Öneri: Sohbet okununca `mark_conversation_read`, o sohbetin `new_message` bildirimini de okundu yapar.

## Bu turda kapanan bulgular

| Konu | Yapılan | Yer |
|---|---|---|
| Rezervasyonu ve emaneti kim okur | Yetki satırı ve üç test senaryosu eklendi | SEC-030, T35–T37 |
| Kullanıcı rollerini kim okur | Yetki satırı ve test senaryosu eklendi | SEC-031, T38 |
| Askıdaki hesabın durdurulması | Her istekten önce çalışan kontrol tanımlandı | SEC-101, `04` → 4 |
| Ekranların istediği backend işleri | Dört fonksiyon ve üç trigger eklendi | `04` → 4 |
| Admin'in ilan düzenlemesi | Herkes yalnız kendi ilanını düzenler | SEC-001, T39 |
| Engelleme ve süren işin ilanı | İlan listelerden çıkar, rezervasyondan açılır | FR-033, SEC-027 |
| Kapsam listesi ve ekran bağlantıları | Eksikler eklendi | `01` → 4, FR-006, `05` → 5 |
| Test şifreleri ve Supabase'in duraklaması | Şifreler depoya yazılmaz; teslim sonrası kontrol eklendi | SEC-102, `TODO.md` → Gün 14 |
| Oyun adları, bölüm sırası, "Diğer dersler", kendi profil menüsü, yayında olmayan ilanın düğmeleri | Netleştirildi | `02`, `04`, SCR-002, SCR-007, SCR-018, SCR-019 |

## Çalıştırma sırası önerisi

1. O1 karara bağlanır.
2. Dokümanlar okunur ve onaylanır: `/pdd-init onayla hepsi`
3. Prompt planı çıkarılır: `/pdd-compile ilk`
