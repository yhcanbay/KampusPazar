# Çalışma günlüğü örneği

Projede `docs/calisma-gunlugu.md` dosyasının biçimi. Prompt dosyasında tarihçe bölümü yoktur; her promptun revizyon satırları ve çalıştırma kayıtları bu dosyada, promptun bölümündedir.

## P-04 — Görev listesi

Prompt: [P-04-gorev-listesi.md](P-04-gorev-listesi.md)

### Revizyonlar

| Rev | Tarih | Karar | Değişiklik |
|---|---|---|---|
| 1 | 2027-01-12 | — | İlk derleme |
| 2 | 2027-01-15 | D-007 | Geciken görevler için kırmızı tarih ve "Gecikti · " öneki eklendi (Ekranlar, Kabul kontrolü #4) |

### Çalıştırmalar

#### 2027-01-13 — rev 1 — Claude Code

- **Mod:** ilk çalıştırma
- **Değişen dosyalar:** `client/models/task`, `client/data/task_repository`, `client/state/task_list`, `client/screens/tasks/*`, `client/widgets/task_card`, `backend/tasks/*`, `test/tasks/*`
- **Doğrulama:** analiz temiz · test 14/14 · yetki testleri 6/6
- **Kabul kontrolü:** 6/6
- **Sonuç:** kısmen
- **Sapmalar ve düzeltmeler:** Geciken görevler listede fark edilmiyordu. Sınıf: "ne" (gereksinim eksikti) → D-007 ile FR-011'e eklendi, prompt rev 2'ye derlendi.

#### 2027-01-15 — rev 2 — Claude Code

- **Mod:** yeniden üretim
- **Değişen dosyalar:** `client/widgets/task_card`, `test/tasks/task_card_test`
- **Doğrulama:** analiz temiz · test 16/16
- **Kabul kontrolü:** 7/7
- **Sonuç:** kabul
- **Sapmalar ve düzeltmeler:** —
