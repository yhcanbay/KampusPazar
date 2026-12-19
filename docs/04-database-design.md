---
tur: dokuman
durum: taslak
rev: 0
son_karar: null
guncelleme: YYYY-MM-DD
---

# Veri Modeli

> Her tablo / koleksiyon, alanları, ilişkileri ve bütünlük kuralları.

<!--
İlişkisel olmayan veri tabanında "tablo" yerine "koleksiyon" yazın;
alt koleksiyonları da ayrı DM-<AD> olarak tanımlayın ve yolunu belirtin.
-->

## 1. Genel bakış

İlişki diyagramı (Mermaid ya da metin):

```mermaid
erDiagram
    USERS ||--o{ ORDERS : verir
```

## 2. Varlıklar

### DM-USERS — Kullanıcılar

- **Yol / tablo adı:** `users`
- **Amaç:** …
- **Alanlar:**

| Alan | Tür | Zorunlu | Geçerli değerler / validasyon | Varsayılan | Örnek | Açıklama |
|---|---|---|---|---|---|---|
| `id` | string | ✓ | Otomatik üretilir; değişmez | — | | |
| `fullName` | string | ✓ | 2–50 karakter, yalnız harf ve boşluk, kırpılır | — | `Ayşe Yılmaz` | |
| `status` | enum | ✓ | `active` \| `passive` | `active` | | Bkz. enum tablosu |
| `createdAt` | timestamp | ✓ | Sunucu zamanı; istemci yazamaz | sunucu | | |

- **Enum değerleri ve geçişler:**

| Değer | Anlamı | Şuna geçebilir | Kim geçirir |
|---|---|---|---|
| `active` | … | `passive` | ROLE-… |

- **İlişkiler:** `<alan>` → DM-<AD> (çok-bir)
- **Bütünlük kuralları:** Ör. "Silinen kullanıcının siparişleri silinmez, `deletedUser: true` işaretlenir."
- **İndeksler / sorgular:** …
- **Kim okur / yazar:** SEC-… (ayrıntı 06'da)

### DM-<AD> — …

## 3. Ortak kurallar

- Zaman damgaları, yumuşak silme, kimlik üretimi, para / tarih biçimi vb.
