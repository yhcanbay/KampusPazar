---
tur: rapor
guncelleme: 2026-12-20
---

# PDD Sağlık Raporu — 2026-12-20

> 15 onaylı doküman · 1 prompt (boş şablon) · 0 karar kaydı · Y:1 O:0 D:0. Tek bulgu: P-00 henüz derlenmedi.

Dokümanlar birbirine karşı okundu ve onaylandı; kod ve aktif prompt olmadığı için prompt ve kod kontrolleri bu turda uygulanmadı.

## Özet

| Kategori | Y | O | D |
|---|---|---|---|
| Bayat prompt | 1 | 0 | 0 |

## Bulgular

### Y1 — Bayat prompt: P-00 henüz derlenmedi

- Etkilenen: `docs/prompts/P-00-temel.md`
- Bulgu: Dosya doldurulmamış bir şablondur ve dokümanların onaydan önceki sürümünü gösterir. Durumu `taslak` olduğu için bu prompttan kod yazılamaz.
- Öneri: `pdd-compile ilk`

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
| Sohbet okununca bildirimi | O sohbetin bildirimi de okundu olur | FR-054, FR-070 |
| Oyun adları, bölüm sırası, "Diğer dersler", kendi profil menüsü, yayında olmayan ilanın düğmeleri | Netleştirildi | `02`, `04`, SCR-002, SCR-007, SCR-018, SCR-019 |

## Çalıştırma sırası önerisi

1. Prompt planı çıkarılır ve onaylanır: `/pdd-compile ilk`
2. Promptlar P-00'dan başlayarak derlenir.
