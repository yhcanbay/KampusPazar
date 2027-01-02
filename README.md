# KampüsMentör

Üniversite öğrencilerinin birbirine ders ve ödev konusunda yardım ederek kredi kazandığı, bu krediyle başkalarından yardım aldığı Android uygulaması. Öğrenciler yardım teklifi ya da talebi ilanı açar, başvurur, sohbet eder; iş bitince kredi emanetten yardım edene geçer. Günlük bulmacalar ek kredi kazandırır. Moderatörler şikâyet ve itirazları, adminler kullanıcıları ve kredi ekonomisini yönetir. Gerçek para yoktur; kredi paraya çevrilmez.

- **İstemci:** Flutter, yalnız Android (en düşük sürüm Android 7, API 24)
- **Backend:** Supabase (Postgres, Auth, Realtime, Storage, Edge Functions); iş kuralları Postgres fonksiyonlarında, yetki RLS politikalarındadır.

## Gerekenler

- Flutter 3.47.5 ve Dart 3.13.4
- Android SDK ve bir Android 7 ya da üstü cihaz veya öykünücü
- Node.js (Supabase CLI `npx` ile çalışır) ve Docker (yerel Supabase için)
- **Deponun tam yolunda Türkçe ya da başka ASCII dışı karakter bulunmamalıdır** (ör. `C:\Projeler\KampusPazar`). Aksi hâlde Android derlemesi ve yerel testler bozulur.

## Klasörler

| Klasör | İçerik |
|---|---|
| `frontend/` | Flutter uygulaması |
| `supabase/` | Migration dosyaları, veritabanı testleri (pgTAP), Edge Function |
| `tool/` | Test hesaplarını oluşturan betik |
| `docs/` | Gereksinimler, tasarım ve promptlar |

## Yerelde çalıştırma ve test

Depo kökünde:

```powershell
npx --yes supabase@2.122.1 start -x postgrest
```

```powershell
npx --yes supabase@2.122.1 db reset
```

```powershell
npx --yes supabase@2.122.1 test db
```

`db reset` bütün migration'ları boş yerel veritabanına uygular; `test db` yetki, kredi ve iş kuralı testlerini çalıştırır. Yetki matrisi `supabase/tests/900_access_matrix.sql`, kredi denetimi `supabase/tests/910_credit_audit.sql` dosyasındadır.

Flutter tarafı `frontend/` klasöründe:

```powershell
flutter pub get
```

```powershell
flutter analyze
```

```powershell
flutter test
```

```powershell
flutter run
```

## Bulut projesini yapılandırma

Aşağıdaki adımlar gizli değer içermez; gizli değerler yalnız Supabase panelinde ve depoya girmeyen `tool/.env` dosyasında durur.

1. Supabase'de bir proje aç; Postgres ana sürümünün 17 olduğunu doğrula.
2. Proje adresini ve herkese açık (publishable) anahtarı `frontend/lib/config.dart` dosyasındaki iki sabite yaz. Gizli anahtar bu dosyaya yazılmaz.
3. Supabase hesabına gir ve depoyu projeye bağla. `PROJE_KIMLIGI`, proje adresinde `https://` ile `.supabase.co` arasındaki bölümdür.

   ```powershell
   npx --yes supabase@2.122.1 login
   ```

   ```powershell
   npx --yes supabase@2.122.1 link --project-ref PROJE_KIMLIGI
   ```

4. Migration'ları gönder:

   ```powershell
   npx --yes supabase@2.122.1 db push
   ```

5. Panelde e-posta gönderimini ayarla: SMTP sunucusu `smtp.gmail.com`, bağlantı noktası 465, gönderen adı "KampüsMentör"; kayıt doğrulama ve şifre sıfırlama e-posta şablonlarını gir.
6. Günlük bulmacalar için bir gizli değer belirle; panelde Edge Function ortamına `CRON_SECRET`, Vault'a `cron_secret` adıyla gir. Proje adresini Vault'a `project_url` adıyla gir. Sonra Edge Function'ı yayımla:

   ```powershell
   npx --yes supabase@2.122.1 functions deploy fetch-daily-puzzles
   ```

7. Test hesaplarını oluştur: `tool/.env.example` dosyasını `tool/.env` adıyla kopyala, değerlerini doldur ve depo kökünde çalıştır:

   ```powershell
   dart tool/create_accounts.dart
   ```

Kredi tutarlılığı panelin SQL düzenleyicisinde denetlenir; sonuç 0 olmalıdır:

```sql
select circulating + held - minted + burned as fark from private.credit_totals();
```

## Kurulum dosyası (APK)

`frontend/` klasöründe:

```powershell
flutter build apk --release
```

Dosya `frontend/build/app/outputs/flutter-apk/app-release.apk` konumunda oluşur; depoya eklenmez. Telefona kurmak için:

```powershell
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Test hesapları

| E-posta | Rol |
|---|---|
| `admin@ogr.ornekuni.edu.tr` | Öğrenci ve admin |
| `moderator@ogr.ornekuni.edu.tr` | Öğrenci ve moderatör |
| `selin@ogr.ornekuni.edu.tr` | Öğrenci |
| `kerem@ogr.ornekuni.edu.tr` | Öğrenci |

Şifreler bu dosyada ve depoda yer almaz; ayrıca verilir.
