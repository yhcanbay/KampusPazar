---
id: P-##
baslik: <Prompt başlığı>
durum: taslak            # taslak | aktif | arsiv
rev: 0                   # gövde (PROMPT bloğu) her değiştiğinde +1
kod_rev: 0               # kodun en son üretildiği rev
son_karar: null          # derlemeye dahil edilen en son karar
kaynaklar:
  - docs/02-functional-requirements.md@0
kapsar: [FR-###, DM-###, SCR-###, SEC-###]
onkosul: [P-00]
cikti_dosyalari: []      # pdd-run doldurur
---

# P-## — <Prompt başlığı>

<!--
Bu dosya, yapay zekâya verilen NİHAİ ve EKSİKSİZ şartnamedir.
Dokümanları hiç görmemiş biri (yapay zekâ, değerlendirici, yeni ekip üyesi) bu modülü yalnız
P-00 + önkoşul promptlar + bu metinle, piksel ve davranış düzeyinde aynı şekilde üretebilmelidir.

Detay testi: İki farklı ajan bu promptu ayrı ayrı uygulasa, ekranlar görsel olarak,
veriler alan alan, hatalar mesaj mesaj aynı çıkar mı? Çıkmayacaksa prompt eksiktir.

- Projede karşılığı olmayan bölüm silinmez; altına tek cümle yazılır ("Bu promptta ekran yok.").
- İçerik kopyalanır, referans verilmez: "bkz. 04-database-design.md" yasaktır.
- Tasarım tokenları (renk, yazı, aralık) ve ortak bileşenler P-00'da tanımlıdır;
  burada adlarıyla kullanılır (color.primary, CMP-BUTTON-PRIMARY). Bu, prompt→prompt referansıdır, serbesttir.
- Güncel karar, sanki baştan beri biliniyormuş gibi yazılır; tarihçe Revizyonlar bölümündedir.
- Örnek dolu prompt: kitteki ornekler/ klasörü.
-->

<!-- PROMPT:BASLANGIC -->

## 1. Görev

<Ne üretilecek, tek paragraf. Hangi önkoşul çıktıları hazır kabul edilir.>

## 2. Bağlam

<Modül sistemde ne işe yarar, kim kullanır, hangi uçtan uca akışın parçasıdır, öncesinde ve sonrasında hangi ekranlar vardır.>

## 3. Veri modeli

Her varlık için:

### <DM-AD> — `<tablo / koleksiyon adı>`

| Alan | Tür | Zorunlu | Geçerli değerler / validasyon | Varsayılan | Örnek |
|---|---|---|---|---|---|
| `<alan>` | string | ✓ | 2–50 karakter, `^[a-zA-ZçğıöşüÇĞİÖŞÜ ]+$`, baş/son boşluk kırpılır | — | `Ayşe Yılmaz` |
| `<durum>` | enum | ✓ | `aktif` \| `pasif` \| `arsiv` | `aktif` | |

- **Enum anlamları:** `<değer>` → <ne demek, hangi geçişlere izin var>
- **İlişkiler:** `<alan>` → <DM-…> (<çok-bir>), silinince <davranış>
- **Benzersizlik / indeks:** …
- **Sunucu tarafı kurallar:** `<createdAt>` sunucu zamanı; istemci yazamaz …

## 4. İş kuralları

1. **[FR-###]** <Kural>. Örnek: <somut girdi> → <somut sonuç>.
2. …

## 5. Ekranlar

Her ekran için:

### <SCR-###> — <Ekran adı>

- **Rota:** `<route>` · **Erişim:** <roller> · **Giriş noktaları:** <nereden gelinir>

**Yerleşim** (yukarıdan aşağıya):

| # | Bölge | Bileşen | İçerik / veri | Stil | Davranış |
|---|---|---|---|---|---|
| 1 | Üst çubuk | CMP-APPBAR | Başlık: "<birebir metin>" · sağda <ikon> | `color.surface`, yükseklik <ölçü> | <ikon> → <eylem> |
| 2 | İçerik | <bileşen> | <hangi alan nasıl gösterilir, biçim> | <token adları, ölçüler> | <tıklama / dokunma, kaydırma, klavye> |
| 3 | Alt | CMP-BUTTON-PRIMARY | "<birebir metin>" | tam genişlik, alttan `space.lg` | <hangi koşulda pasif> |

**Etkileşimler:**

| Tetikleyici | Ön koşul | Sistem | Başarı | Hata |
|---|---|---|---|---|
| "<buton>" tıklaması | form geçerli | <backend çağrısı> | <bildirim "<metin>"> → <rota> | <mesaj, form korunur> |

**Durumlar:**

| Durum | Görünüm | Metin |
|---|---|---|
| Yükleniyor | <iskelet: kaç satır, hangi biçim> | — |
| Boş | <ikon> + metin + <buton> | "<birebir metin>" |
| Hata | <ikon> + metin + "Tekrar dene" | "<birebir metin>" |

**Form validasyonu:**

| Alan | Kural | Mesaj | Ne zaman |
|---|---|---|---|
| <alan> | <kural> | "<birebir metin>" | odak kaybında / gönderimde |

**Duyarlılık:** <dar ekranda / geniş ekranda farklar>

## 6. Yetkilendirme

| İşlem | <ROLE-…> | <ROLE-…> | <ROLE-…> |
|---|---|---|---|
| Listele | tümü | kendi birimi | ✗ |

- **İstemci:** <rol yoksa hangi buton / menü gizlenir>
- **Backend (zorunlu):** <backend'deki yetki kontrolünün yapması gereken, koşul koşul>
- **Yetkisiz deneme:** <kullanıcı ne görür, ne loglanır>

## 7. Backend iletişimi

| İşlem | Çağrı / sorgu | Sıralama · sayfalama | Hata eşlemesi |
|---|---|---|---|
| Liste | <uç nokta / sorgu ve filtreleri> | `<alan>` azalan, 20'şer | <hata kodu> → "<metin>" |

## 8. Kısıtlar

- **Kullanılacak paketler:** <paket — bu promptta ne için kullanıldığı>. Burada ya da P-00'da yazmayan paket eklenmez; gerekiyorsa durulup sorulur.
- <Kullanılmayacak kütüphaneler, dokunulmayacak dosyalar, uyulacak P-00 kuralları (ARCH-###).>

## 9. Kapsam dışı

- <Bu promptta YAPILMAYACAK olanlar ve hangi promptun işi oldukları.>

## 10. Çıktı

- <Oluşturulacak / değiştirilecek dosyalar, klasörleriyle.>
- <Yazılacak testler.>
- Bitince: analiz ve test sonuçlarını, yapılan varsayımları ve uygulanamayan maddeleri raporla.

### Geliştiricinin yapacakları

<!-- Promptu çalıştıran kişinin elle yaptığı adımlar; ajan yapmaz. Hiç elle adım yoksa bu başlık yazılmaz. -->

**Başlamadan önce**

1. <Hazırlanacak hesap, anahtar, cihaz ya da çalışan servis.>

**Bitince**

1. <Sırasıyla elle yapılacak adım: komut, panel ayarı, gizli değer, yayımlama.>

## 11. Kabul kontrolü

| # | Senaryo (Verilen / Olduğunda / Beklenen) | Doğrulama |
|---|---|---|
| 1 | <Rol> girişli, <durum> varken <eylem> yaptığında <sonuç> | test |
| 2 | <Yetkisiz rol> backend'e doğrudan yazmayı denediğinde reddedilir | backend yetki testi |

<!-- PROMPT:BITIS -->

---

## Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | YYYY-MM-DD | — | İlk derleme |

## Çalıştırma günlüğü

<!-- pdd-run her çalıştırmada en alta yeni bir giriş ekler. -->
