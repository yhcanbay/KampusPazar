---
id: D-075
baslik: Askıda yalnız giriş ekranındaki askı metni görünür
tarih: 2026-12-28
durum: kabul
karar_veren: proje sahibi
kaynak: prompt çalıştırması P-07
etkilenen_idler: [UX-007, CMP-MESSAGE, SEC-101]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 40 -> 41
yerine_gectigi: null
yerine_gecen: null
---

# D-075 — Askıda yalnız giriş ekranındaki askı metni görünür

## Bağlam

Askı bir işlem sırasında anlaşılınca oturum kapanır ve giriş ekranı askı metniyle açılır (SEC-101). İşlemi başlatan ekran da aynı anda hatayı kısa mesajla gösteriyordu; giriş ekranında askı metninin yanında "Bir şeyler ters gitti. Tekrar dene." de çıkıyordu.

## Önceki durum

UX-007, düğmeyle başlatılan her işlemin hatasını CMP-MESSAGE ile gösteriyordu; askı için ayrı bir kural yoktu.

## Karar

Askı hatası ekranda ayrıca gösterilmez. Oturum kapanır ve kullanıcı yalnız giriş ekranındaki askı metnini görür.

## Gerekçe

Kullanıcı tek ve doğru nedeni görür. "Tekrar dene" askıda yanlış yönlendirir.

## Değerlendirilen seçenekler

- **Askı metnini kısa mesajla da göstermek:** Aynı metin iki yerde görünür ve mesaj 4 saniye sonra kaybolur.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 3: UX-007.
- **Promptlar:** P-00 (14 → 15), P-07 (10 → 11). P-02'nin gövdesi değişmedi; `showError` UX-007'yi P-00'dan kullanır.
- **Kod:** `showError` askı hatasında mesaj göstermez; P-07 ile yazıldı.
