---
id: D-094
baslik: Mesaj yalnız sohbet öndeyken okundu sayılır
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [FR-054]
etkilenen_dokumanlar:
  - docs/02-functional-requirements.md: 25 -> 26
  - docs/modules/chat.md: 4 -> 5
yerine_gectigi: null
yerine_gecen: null
---

# D-094 — Mesaj yalnız sohbet öndeyken okundu sayılır

## Bağlam

Sohbet ekranı arkada açık kalabilir: üstünde rezervasyon detayı durur ya da uygulama arka plandadır. Canlı mesajlar bu sırada da listeye eklenir.

## Önceki durum

Okuma sınırı "ekrana alınmış son mesaj" diye tanımlıydı; görünmeyen ekrana eklenen mesajın durumu yazmıyordu.

## Karar

Mesaj, sohbet ekranı öndeyken ve uygulama açıkken okundu sayılır. Kullanıcı yukarıda eski mesajları okurken gelen mesaj da okundu sayılır.

## Gerekçe

Kullanıcının görmediği mesaj okunmuş görünmez; bildirimi de kapanmaz. Yukarıda okurken gelen mesajı ayrı tutmak, listenin sonuna inilip inilmediğini izlemeyi ve ekranda ayrı bir işaret göstermeyi gerektirirdi.

## Değerlendirilen seçenekler

- **Mesaj ekranda görünene kadar okunmamış saymak:** Sohbetin içindeki kullanıcıya ayrıca "yeni mesaj" işareti göstermek gerekirdi; kapsam büyürdü.

## Etkiler

- **Dokümanlar:** [02-functional-requirements.md](../02-functional-requirements.md) → FR-054; [modules/chat.md](../modules/chat.md) → 5.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `chat_screen.dart`.
