-- KampüsMentör: tablolar, kısıtlar ve indeksler.
--
-- `public` şemasında 22, istemciye kapalı `private` şemasında 2 tablo vardır.
-- RLS bütün tablolarda açıktır; politikalar ayrı bir migration dosyasındadır.
--
-- Metin uzunluğu her yerde char_length(btrim(deger, ' ')) ile ölçülür. CHECK
-- koşulunun sonucu null ise Postgres satırı kabul eder; bu yüzden dolu olması
-- gereken alanlarda "is not null" ya da coalesce açıkça yazılır.


-- ---------------------------------------------------------------------------
-- private şeması ve ortak saat
-- ---------------------------------------------------------------------------

create schema private;

revoke all on schema private from public, anon, authenticated;

-- Gün ve süre kuralları saati buradan alır; testler yalnız kendi geri alınan
-- işlemlerinde bu fonksiyonun yerine sabit bir an koyar.
create function private.clock_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select pg_catalog.transaction_timestamp();
$$;

revoke execute on function private.clock_now() from public, anon, authenticated;


-- ---------------------------------------------------------------------------
-- Enum türleri
-- ---------------------------------------------------------------------------

create type public.account_status as enum ('active', 'suspended');

create type public.listing_type as enum ('offer', 'request');

create type public.delivery_mode as enum ('online', 'in_person', 'both');

create type public.listing_status as enum ('active', 'paused', 'closed', 'removed');

create type public.booking_status as enum (
  'requested', 'accepted', 'delivered', 'disputed',
  'completed', 'rejected', 'cancelled', 'refunded'
);

create type public.escrow_status as enum ('held', 'released', 'refunded');

create type public.ledger_type as enum (
  'signup_bonus', 'game_reward', 'streak_bonus',
  'escrow_hold', 'escrow_release', 'escrow_refund', 'admin_adjust'
);

create type public.message_kind as enum ('text', 'system');

create type public.report_target as enum ('user', 'listing', 'message', 'review');

create type public.report_reason as enum (
  'spam', 'abuse', 'fraud', 'academic_dishonesty', 'other'
);

create type public.report_status as enum ('open', 'resolved', 'dismissed');


-- ---------------------------------------------------------------------------
-- Üniversiteler
-- ---------------------------------------------------------------------------

create table public.universities (
  id uuid primary key default gen_random_uuid(),
  name text not null unique
    check (char_length(btrim(name, ' ')) >= 1),
  -- Başında "@" yoktur, ör. ogr.ornekuni.edu.tr
  email_domain text not null unique
    check (
      char_length(btrim(email_domain, ' ')) >= 1
      and left(btrim(email_domain, ' '), 1) <> '@'
    ),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

comment on table public.universities is
  'Kayıt olunabilen üniversiteler ve e-posta alan adları.';

alter table public.universities enable row level security;


-- ---------------------------------------------------------------------------
-- Bölümler
-- ---------------------------------------------------------------------------

create table public.departments (
  id uuid primary key default gen_random_uuid(),
  university_id uuid not null references public.universities (id),
  name text not null
    check (char_length(btrim(name, ' ')) >= 1),
  created_at timestamptz not null default now(),
  unique (university_id, name)
);

comment on table public.departments is 'Üniversitelerin bölümleri.';

alter table public.departments enable row level security;


-- ---------------------------------------------------------------------------
-- Kullanıcı profilleri
-- ---------------------------------------------------------------------------

create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  university_id uuid not null references public.universities (id),
  department_id uuid not null references public.departments (id),
  full_name text not null
    check (char_length(btrim(full_name, ' ')) between 2 and 60),
  -- 6 = yüksek lisans / diğer
  class_year integer not null check (class_year between 1 and 6),
  bio text check (char_length(btrim(bio, ' ')) <= 300),
  -- Supabase Storage dosya yolu
  avatar_url text,
  signup_bonus_given boolean not null default false,
  rating_avg numeric,
  rating_count integer not null default 0,
  current_streak integer not null default 0,
  -- En son kazanılan bulmacanın günü (puzzle_date)
  last_play_date date,
  status public.account_status not null default 'active',
  created_at timestamptz not null default now()
);

comment on table public.profiles is
  'Kullanıcının profil bilgisi, puanı ve serisi. Bakiye burada değil, wallets tablosundadır.';

alter table public.profiles enable row level security;


-- ---------------------------------------------------------------------------
-- Roller
-- ---------------------------------------------------------------------------

create table public.roles (
  id uuid primary key default gen_random_uuid(),
  code text not null unique
    check (code in ('admin', 'moderator', 'student')),
  name text not null
    check (char_length(btrim(name, ' ')) >= 1),
  created_at timestamptz not null default now()
);

comment on table public.roles is
  'Roller ve ekranda görünen adları: admin, moderatör, öğrenci.';

alter table public.roles enable row level security;


-- ---------------------------------------------------------------------------
-- Kullanıcı rolleri
-- ---------------------------------------------------------------------------

create table public.user_roles (
  user_id uuid not null references public.profiles (id),
  role_id uuid not null references public.roles (id),
  -- Otomatik atamada boştur
  granted_by uuid references public.profiles (id),
  granted_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (user_id, role_id)
);

comment on table public.user_roles is
  'Kullanıcıların rolleri. Kayıtta student otomatik atanır; bir kullanıcının birden fazla rolü olabilir.';

alter table public.user_roles enable row level security;


-- ---------------------------------------------------------------------------
-- Kategoriler
-- ---------------------------------------------------------------------------

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  -- Boşsa ana kategoridir
  parent_id uuid references public.categories (id),
  name text not null
    check (char_length(btrim(name, ' ')) >= 1),
  sort_order integer not null,
  created_at timestamptz not null default now(),
  -- Boş parent_id değerleri eşit sayılır; aynı adlı iki ana kategori olmaz
  unique nulls not distinct (parent_id, name)
);

comment on table public.categories is
  'İlan kategorileri; ana kategoriler ve onların alt kategorileri.';

alter table public.categories enable row level security;


-- ---------------------------------------------------------------------------
-- İlanlar
-- ---------------------------------------------------------------------------

create table public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles (id),
  type public.listing_type not null,
  category_id uuid not null references public.categories (id),
  title text not null
    check (char_length(btrim(title, ' ')) between 5 and 80),
  description text not null
    check (char_length(btrim(description, ' ')) between 20 and 2000),
  price integer not null check (price between 1 and 2147483647),
  capacity integer not null check (capacity >= 1),
  delivery_mode public.delivery_mode not null,
  location_text text check (char_length(btrim(location_text, ' ')) <= 100),
  status public.listing_status not null default 'active',
  created_at timestamptz not null default now(),
  -- Talep ilanının kapasitesi 1'dir
  check (type <> 'request' or capacity = 1),
  -- Yüz yüze yapılabilen işin konumu yazılır
  check (
    delivery_mode = 'online'
    or coalesce(char_length(btrim(location_text, ' ')), 0) >= 1
  )
);

comment on table public.listings is
  'Teklif (offer) ve talep (request) ilanları. Durum yalnız fonksiyonla değişir.';

alter table public.listings enable row level security;

create index on public.listings (status, created_at desc);
create index on public.listings (owner_id);


-- ---------------------------------------------------------------------------
-- Rezervasyonlar
-- ---------------------------------------------------------------------------

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id),
  -- Rezervasyonu açan
  applicant_id uuid not null references public.profiles (id),
  buyer_id uuid not null references public.profiles (id),
  seller_id uuid not null references public.profiles (id),
  price_snapshot integer not null
    check (price_snapshot between 1 and 2147483647),
  fee_percent_snapshot integer not null
    check (fee_percent_snapshot between 0 and 50),
  status public.booking_status not null default 'requested',
  note text check (char_length(btrim(note, ' ')) <= 500),
  status_changed_at timestamptz not null default now(),
  accepted_at timestamptz,
  -- Otomatik tamamlama buradan sayılır
  delivered_at timestamptz,
  completed_at timestamptz,
  cancelled_at timestamptz,
  -- Askıya alma nedeniyle sistem iptal ettiyse boştur
  cancelled_by uuid references public.profiles (id),
  dispute_reason text
    check (char_length(btrim(dispute_reason, ' ')) between 1 and 500),
  created_at timestamptz not null default now(),
  check (buyer_id <> seller_id),
  check (applicant_id in (buyer_id, seller_id)),
  check (status <> 'disputed' or dispute_reason is not null)
);

comment on table public.bookings is
  'Bir ilana yapılan başvuru ve sonrasındaki işin durumu.';

alter table public.bookings enable row level security;

-- Aynı başvuranın aynı ilanda tek açık rezervasyonu olur
create unique index on public.bookings (listing_id, applicant_id)
  where status in ('requested', 'accepted', 'delivered', 'disputed');

create index on public.bookings (listing_id);
create index on public.bookings (buyer_id, status);
create index on public.bookings (seller_id, status);
create index on public.bookings (status, delivered_at);


-- ---------------------------------------------------------------------------
-- Emanetler
-- ---------------------------------------------------------------------------

create table public.escrows (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings (id),
  -- Rezervasyonun price_snapshot değerine eşittir; emaneti oluşturan fonksiyon zorlar
  amount integer not null,
  -- Yakılan kesinti
  fee_amount integer check (fee_amount >= 0),
  status public.escrow_status not null default 'held',
  -- İtirazı çözen moderatör ya da admin
  resolved_by uuid references public.profiles (id),
  resolution_note text
    check (char_length(btrim(resolution_note, ' ')) between 1 and 500),
  resolved_at timestamptz,
  created_at timestamptz not null default now(),
  -- Kesinti yalnız kredi satıcıya aktarılınca yazılır
  check ((status = 'released') = (fee_amount is not null)),
  check (fee_amount <= amount),
  check (resolved_by is null or resolution_note is not null)
);

comment on table public.escrows is
  'Yardım tamamlanana kadar alıcıdan ayrılıp bekletilen kredi. Yalnız fonksiyonlar yazar.';

alter table public.escrows enable row level security;


-- ---------------------------------------------------------------------------
-- Değerlendirmeler
-- ---------------------------------------------------------------------------

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings (id),
  reviewer_id uuid not null references public.profiles (id),
  reviewee_id uuid not null references public.profiles (id),
  rating integer not null check (rating between 1 and 5),
  comment text check (char_length(btrim(comment, ' ')) <= 500),
  -- Moderatör kaldırdıysa dolu; ortalamaya ve sayıya girmez
  removed_at timestamptz,
  created_at timestamptz not null default now(),
  unique (booking_id, reviewer_id),
  check (reviewer_id <> reviewee_id)
);

comment on table public.reviews is
  'Tamamlanan rezervasyondan sonra tarafların birbirine verdiği puan ve yorum.';

alter table public.reviews enable row level security;

create index on public.reviews (reviewee_id, created_at desc);


-- ---------------------------------------------------------------------------
-- Cüzdanlar
-- ---------------------------------------------------------------------------

create table public.wallets (
  user_id uuid primary key references public.profiles (id),
  balance integer not null default 0 check (balance >= 0),
  created_at timestamptz not null default now()
);

comment on table public.wallets is
  'Kullanıcının bakiyesi; herkesin görebildiği profilden ayrı tutulur. Yalnız fonksiyonlar yazar.';

alter table public.wallets enable row level security;


-- ---------------------------------------------------------------------------
-- Kredi defteri
-- ---------------------------------------------------------------------------

create table public.point_ledger (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id),
  amount integer not null check (amount <> 0),
  balance_after integer not null check (balance_after >= 0),
  type public.ledger_type not null,
  ref_type text check (ref_type in ('booking', 'game_play', 'admin_adjust')),
  -- admin_adjust satırında işlem anahtarıdır
  ref_id uuid,
  note text check (char_length(btrim(note, ' ')) between 1 and 200),
  -- Satırın yazıldığı an: aynı işlemdeki satırlar da yazılış sırasıyla durur
  created_at timestamptz not null default clock_timestamp(),
  -- Tutarın işareti türün yönüyle aynıdır; admin_adjust iki yönlüdür
  check (
    case type
      when 'escrow_hold' then amount < 0
      when 'admin_adjust' then true
      else amount > 0
    end
  ),
  check (type <> 'admin_adjust' or (note is not null and ref_id is not null))
);

comment on table public.point_ledger is
  'Bütün kredi hareketlerinin değişmez kaydı. Yalnız ekleme yapılır; satır güncellenmez ve silinmez.';

alter table public.point_ledger enable row level security;

-- Aynı işlem anahtarıyla ikinci kredi düzeltme yazılamaz
create unique index on public.point_ledger (ref_id)
  where type = 'admin_adjust';

create index on public.point_ledger (user_id, created_at desc);


-- ---------------------------------------------------------------------------
-- Ekonomi ayarları
-- ---------------------------------------------------------------------------

create table public.economy_settings (
  key text primary key,
  value integer not null,
  description text not null
    check (char_length(btrim(description, ' ')) >= 1),
  updated_by uuid references public.profiles (id),
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  -- Yedi sabit anahtar ve her birinin sınırları
  check (
    case key
      when 'signup_bonus' then value between 0 and 1000
      when 'game_reward' then value between 0 and 20
      when 'daily_game_reward_limit' then value between 0 and 3
      when 'streak_days' then value between 2 and 30
      when 'streak_bonus' then value between 0 and 500
      when 'platform_fee_percent' then value between 0 and 50
      when 'auto_complete_hours' then value between 1 and 168
      else false
    end
  )
);

comment on table public.economy_settings is
  'Adminin değiştirebildiği yedi ekonomi ayarı; sınırları tablo kısıtıdır.';

alter table public.economy_settings enable row level security;


-- ---------------------------------------------------------------------------
-- Oyunlar
-- ---------------------------------------------------------------------------

create table public.games (
  id uuid primary key default gen_random_uuid(),
  code text not null unique
    check (code in ('sudoku', 'sudoku_mini', 'queensguard')),
  name text not null
    check (char_length(btrim(name, ' ')) >= 1),
  -- {tarih} olduğu gibi saklanır; bulmacayı çeken görev yıl-ay-gün ile değiştirir
  source_path text not null
    check (char_length(btrim(source_path, ' ')) >= 1),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

comment on table public.games is
  'Günlük bulmacası olan oyunlar ve kaynak adreslerinin yolu.';

alter table public.games enable row level security;


-- ---------------------------------------------------------------------------
-- Günlük bulmacalar
-- ---------------------------------------------------------------------------

create table public.daily_puzzles (
  id uuid primary key default gen_random_uuid(),
  game_id uuid not null references public.games (id),
  puzzle_date date not null,
  -- Kaynaktaki id, ör. sudoku-daily-2026-12-19
  external_id text not null
    check (char_length(btrim(external_id, ' ')) >= 1),
  difficulty text not null
    check (difficulty in ('easy', 'medium', 'hard', 'expert')),
  -- Sudoku: givens. Queensguard: size ve regions
  puzzle_data jsonb not null,
  created_at timestamptz not null default now(),
  unique (game_id, puzzle_date)
);

comment on table public.daily_puzzles is
  'Oyunların günlük bulmacaları. Çözüm burada değil, private.puzzle_solutions tablosundadır.';

alter table public.daily_puzzles enable row level security;


-- ---------------------------------------------------------------------------
-- Bulmaca çözümleri
-- ---------------------------------------------------------------------------

create table private.puzzle_solutions (
  id uuid primary key default gen_random_uuid(),
  puzzle_id uuid not null unique references public.daily_puzzles (id),
  solution jsonb not null,
  created_at timestamptz not null default now()
);

comment on table private.puzzle_solutions is
  'Günlük bulmacaların çözümleri; istemci hiçbir rolle okuyamaz.';

alter table private.puzzle_solutions enable row level security;


-- ---------------------------------------------------------------------------
-- Kazanılan bulmacalar
-- ---------------------------------------------------------------------------

create table public.game_plays (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id),
  puzzle_id uuid not null references public.daily_puzzles (id),
  rewarded boolean not null default false,
  -- Günlük ödülün defter satırı
  ledger_id uuid references public.point_ledger (id),
  -- İlk başarı yanıtı; çözüm dizisini içermez
  result_snapshot jsonb not null,
  -- Kazanma anı
  created_at timestamptz not null default now(),
  unique (user_id, puzzle_id)
);

comment on table public.game_plays is
  'Kazanılan bulmacalar. Yanlış çözüm, süre ve deneme sayısı saklanmaz.';

alter table public.game_plays enable row level security;


-- ---------------------------------------------------------------------------
-- Sohbetler
-- ---------------------------------------------------------------------------

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  user_a_id uuid not null references public.profiles (id),
  user_b_id uuid not null references public.profiles (id),
  user_a_last_read_at timestamptz,
  user_a_last_read_message_id uuid,
  user_b_last_read_at timestamptz,
  user_b_last_read_message_id uuid,
  last_message_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_a_id, user_b_id),
  -- İki kişinin tek sohbeti olsun diye küçük kimlik hep A'dır
  check (user_a_id < user_b_id),
  -- Okuma anı ve okunan mesaj birlikte boş ya da birlikte doludur
  check ((user_a_last_read_at is null) = (user_a_last_read_message_id is null)),
  check ((user_b_last_read_at is null) = (user_b_last_read_message_id is null))
);

comment on table public.conversations is
  'İki kullanıcı arasındaki birebir sohbet ve tarafların okuma sınırı.';

alter table public.conversations enable row level security;

create index on public.conversations (user_b_id);


-- ---------------------------------------------------------------------------
-- Mesajlar
-- ---------------------------------------------------------------------------

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id),
  sender_id uuid references public.profiles (id),
  kind public.message_kind not null,
  body text check (char_length(btrim(body, ' ')) >= 1),
  booking_id uuid references public.bookings (id),
  -- Gönderen sildiyse dolu
  deleted_at timestamptz,
  -- Moderatör kaldırdıysa dolu
  removed_at timestamptz,
  created_at timestamptz not null default now(),
  check (kind <> 'text' or char_length(btrim(body, ' ')) <= 2000),
  check (
    kind <> 'text'
    or (
      sender_id is not null
      and booking_id is null
      and (body is not null or deleted_at is not null or removed_at is not null)
    )
  ),
  check (
    kind <> 'system'
    or (sender_id is null and booking_id is not null and body is not null)
  )
);

comment on table public.messages is
  'Sohbet mesajları ve rezervasyonların sistem mesajları. Silinen ya da kaldırılan mesajın metni boşaltılır.';

alter table public.messages enable row level security;

create index on public.messages (conversation_id, created_at desc);
create index on public.messages (booking_id);


-- ---------------------------------------------------------------------------
-- Silinen mesajların metinleri
-- ---------------------------------------------------------------------------

create table private.removed_message_texts (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null unique references public.messages (id),
  body text not null
    check (char_length(btrim(body, ' ')) >= 1),
  created_at timestamptz not null default now()
);

comment on table private.removed_message_texts is
  'Silinen ya da kaldırılan mesajların özgün metni; istemci hiçbir rolle okuyamaz.';

alter table private.removed_message_texts enable row level security;


-- ---------------------------------------------------------------------------
-- Bildirimler
-- ---------------------------------------------------------------------------

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id),
  type text not null
    check (type in (
      'booking_requested', 'booking_accepted', 'booking_rejected',
      'booking_withdrawn', 'booking_cancelled', 'booking_delivered',
      'booking_completed', 'booking_auto_completed',
      'dispute_opened', 'dispute_resolved',
      'new_message', 'review_received', 'streak_bonus'
    )),
  -- Alanları türe göre değişir; satırı yazan fonksiyon doldurur
  payload jsonb not null check (jsonb_typeof(payload) = 'object'),
  -- Boşsa okunmamıştır
  read_at timestamptz,
  created_at timestamptz not null default now()
);

comment on table public.notifications is
  'Uygulama içi bildirimler. Yalnız backend yazar.';

alter table public.notifications enable row level security;

create index on public.notifications (user_id, created_at desc);


-- ---------------------------------------------------------------------------
-- Şikâyetler
-- ---------------------------------------------------------------------------

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles (id),
  target_type public.report_target not null,
  target_id uuid not null,
  reason public.report_reason not null,
  details text check (char_length(btrim(details, ' ')) <= 500),
  status public.report_status not null default 'open',
  handled_by uuid references public.profiles (id),
  handled_at timestamptz,
  created_at timestamptz not null default now(),
  -- "Diğer" seçildiyse açıklama yazılır
  check (
    reason <> 'other'
    or coalesce(char_length(btrim(details, ' ')), 0) >= 1
  )
);

comment on table public.reports is
  'Kullanıcı, ilan, mesaj ve değerlendirme şikâyetleri.';

alter table public.reports enable row level security;

-- Aynı kişinin aynı içerik hakkında tek açık şikâyeti olur
create unique index on public.reports (reporter_id, target_type, target_id)
  where status = 'open';

create index on public.reports (status, created_at);


-- ---------------------------------------------------------------------------
-- Engellemeler
-- ---------------------------------------------------------------------------

create table public.blocks (
  blocker_id uuid not null references public.profiles (id),
  blocked_id uuid not null references public.profiles (id),
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

comment on table public.blocks is 'Kullanıcıların birbirini engellemesi.';

alter table public.blocks enable row level security;


-- ---------------------------------------------------------------------------
-- Favoriler
-- ---------------------------------------------------------------------------

create table public.favorites (
  user_id uuid not null references public.profiles (id),
  listing_id uuid not null references public.listings (id),
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

comment on table public.favorites is 'Kullanıcıların favoriye eklediği ilanlar.';

alter table public.favorites enable row level security;


-- ---------------------------------------------------------------------------
-- Bakiye, defter ve emanet: doğrudan yazma kapalı
-- ---------------------------------------------------------------------------

-- Supabase yeni tablolarda bağlantı rollerine yazma izni verebilir. service_role
-- RLS'i atlar ve truncate RLS'e bağlı değildir; bu yüzden izin burada geri alınır.
revoke insert, update, delete, truncate
  on public.wallets, public.point_ledger, public.escrows
  from public, anon, authenticated, service_role;
