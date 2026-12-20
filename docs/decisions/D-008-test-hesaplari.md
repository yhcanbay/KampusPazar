---
id: D-008
baslik: Test hesapları ve kurulum betiği
tarih: 2026-12-20
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-20
etkilenen_idler: [SEC-102, ROLE-ADMIN, ROLE-MODERATOR, ROLE-STUDENT]
etkilenen_dokumanlar:
  - docs/03-technical-architecture.md: 2 -> 3
  - docs/06-authentication-authorization.md: 1 -> 2
yerine_gectigi: null
yerine_gecen: null
---

# D-008 — Test hesapları ve kurulum betiği

## Bağlam

Kurulum betiğinin dili ve hesapların adresleri belli değildi. Ekranları denemek ve projeyi değerlendirmek için bu hesaplar gerekiyor.

## Önceki durum

1 admin, 1 moderatör ve 2 öğrencinin betikle ekleneceği yazılıydı.

## Karar

Betik Dart ile yazılır ve ek paket kullanmaz. Hesaplar: `admin@`, `moderator@`, `selin@`, `kerem@` (hepsi `ogr.ornekuni.edu.tr`). Şifreler ve gizli anahtar, depoya girmeyen `tool/.env` dosyasından okunur.

## Gerekçe

Projede başka bir betik dili kullanılmıyor. Şifreler ayrı dosyada durunca depo herkese açık olsa da hesaplar korunur.

## Değerlendirilen seçenekler

- **Hesapları panelden elle açmak —** betik gerekmez; her kurulumda elle tekrarlanır.
- **Dart betiği —** seçildi.

## Etkiler

- **Dokümanlar:** `03` → 2 klasörler, 6 komutlar · `06` → 2 hesap tablosu.
- **Promptlar:** Karar, promptların ilk derlemesinde (rev 1) yer alır.
- **Kod:** Henüz kod yok.
