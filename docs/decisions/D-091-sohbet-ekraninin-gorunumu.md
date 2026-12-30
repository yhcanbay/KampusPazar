---
id: D-091
baslik: Sohbet ekranının kalan görünümü çizimdeki gibidir
tarih: 2026-12-30
durum: kabul
karar_veren: proje sahibi
kaynak: sohbet 2026-12-30, P-11'in okunması
etkilenen_idler: [SCR-013, SCR-014]
etkilenen_dokumanlar:
  - docs/05-ui-ux-guidelines.md: 53 -> 54
yerine_gectigi: null
yerine_gecen: null
---

# D-091 — Sohbet ekranının kalan görünümü çizimdeki gibidir

## Bağlam

Onaylı çizimde bulunan bazı ayrıntılar dokümanda yoktu: sistem kartındaki saat ve sağ ok, silinen mesajın görünümü, saatin rengi, yazma çubuğu. Balonun genişliği promptta iki ayrı ölçüyle yazıyordu. Ekran okuyucunun mesajları kimin adıyla okuyacağı da belli değildi.

## Önceki durum

Balon hem en çok 264 dp hem ekranın dörtte üçü olarak tanımlıydı. Öteki ayrıntılar yazmıyordu.

## Karar

- Balonun genişliği en çok 264 dp'dir.
- Sistem kartında solda ilanın başlığı ve olay, sağda saat ve sağ ok bulunur.
- Silinen ve kaldırılan mesaj, yazanın tarafında, beyaz zemin ve ince çerçeveyle durur.
- Saat kendi mesajında `color.on-primary`, ötekilerde `color.text-secondary` rengindedir.
- Yazma çubuğu beyaz zeminli ve üstten çizgilidir; karakter sayacı yoktur.
- Mesajlar yazanın adıyla okunur: "Sen" ya da "Selin Koç". Simgelerin adı "Sohbet" ve "Gönder", rozetin adı "3 okunmamış mesaj"dır.

## Gerekçe

Çizim onaylıdır; iki uygulama aynı görünümü üretebilsin diye ayrıntıları da yazılır. Sağa ve sola yaslanan balonların kime ait olduğunu ekran okuyucu ancak adla söyleyebilir.

## Değerlendirilen seçenekler

- **Sayaç göstermek:** Mesajlar kısadır; 2000 sınırı neredeyse hiç görülmez, sayaç yazma çubuğunu kalabalıklaştırırdı.

## Etkiler

- **Dokümanlar:** [05-ui-ux-guidelines.md](../05-ui-ux-guidelines.md) → 6: SCR-013, SCR-014.
- **Promptlar:** P-11 (8 → 9).
- **Kod:** `message_bubble.dart`, `system_message_card.dart`, `chat_screen.dart`, `conversations_screen.dart`, `count_badge.dart`.
