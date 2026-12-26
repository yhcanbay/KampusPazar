-- Tablolar, kısıtlar, indeksler ve ilk veriler.
--
-- Bütün test verisi bu dosyanın sonunda geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(186);


-- ---------------------------------------------------------------------------
-- Test verisi ve yardımcılar
-- ---------------------------------------------------------------------------

-- Üç öğrenci. Kayıt bilgileri geçerlidir; profil ve cüzdanı kayıt trigger'ı
-- oluşturuyorsa aşağıdaki eklemeler atlanır.
create temporary table test_users (id uuid, email text, full_name text);

insert into test_users values
  ('a0000000-0000-4000-8000-000000000001', 'p03.ayse@ogr.ornekuni.edu.tr', 'Ayşe Test'),
  ('b0000000-0000-4000-8000-000000000002', 'p03.burak@ogr.ornekuni.edu.tr', 'Burak Test'),
  ('c0000000-0000-4000-8000-000000000003', 'p03.ceren@ogr.ornekuni.edu.tr', 'Ceren Test');

insert into auth.users (
  instance_id, id, aud, role, email, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at
)
select
  '00000000-0000-0000-0000-000000000000', test_user.id,
  'authenticated', 'authenticated', test_user.email, now(),
  '{"provider": "email", "providers": ["email"]}',
  jsonb_build_object(
    'full_name', test_user.full_name,
    'university_id', university.id,
    'department_id', department.id,
    'class_year', 3
  ),
  now(), now()
from test_users as test_user
join public.universities as university
  on university.email_domain = 'ogr.ornekuni.edu.tr'
join public.departments as department
  on department.university_id = university.id
  and department.name = 'Bilgisayar Mühendisliği';

insert into public.profiles (id, university_id, department_id, full_name, class_year)
select
  auth_user.id,
  (auth_user.raw_user_meta_data ->> 'university_id')::uuid,
  (auth_user.raw_user_meta_data ->> 'department_id')::uuid,
  auth_user.raw_user_meta_data ->> 'full_name',
  3
from auth.users as auth_user
join test_users as test_user on test_user.id = auth_user.id
on conflict do nothing;

insert into public.wallets (user_id)
select id from test_users
on conflict do nothing;

-- Her tablo için kurallara uyan bir satır. Testler bu satırın yalnız denenen
-- alanını değiştirir; böylece hatanın nedeni tek olur.
create temporary table valid_rows (table_name text primary key, valid_row jsonb);

insert into valid_rows values
  ('public.universities', '{"name": "Test Üniversitesi", "email_domain": "ogr.test.edu.tr"}'),
  ('public.departments', jsonb_build_object(
    'university_id', (select id from public.universities where email_domain = 'ogr.ornekuni.edu.tr'),
    'name', 'Test Bölümü')),
  ('public.profiles', jsonb_build_object(
    'id', 'd0000000-0000-4000-8000-000000000004',
    'university_id', (select id from public.universities where email_domain = 'ogr.ornekuni.edu.tr'),
    'department_id', (select department_id from public.profiles where id = 'a0000000-0000-4000-8000-000000000001'),
    'full_name', 'Deniz Test',
    'class_year', 1)),
  ('public.roles', '{"code": "student", "name": "Öğrenci"}'),
  ('public.categories', '{"parent_id": null, "name": "Test kategorisi", "sort_order": 10}'),
  ('public.listings', jsonb_build_object(
    'owner_id', 'a0000000-0000-4000-8000-000000000001',
    'type', 'offer',
    'category_id', (select id from public.categories where name = 'Programlama'),
    'title', 'Java dersi veriyorum',
    'description', 'Nesne yönelimli programlama konularını birlikte çalışırız.',
    'price', 10,
    'capacity', 2,
    'delivery_mode', 'online')),
  ('public.bookings', jsonb_build_object(
    'listing_id', '10000000-0000-4000-8000-000000000001',
    'applicant_id', 'b0000000-0000-4000-8000-000000000002',
    'buyer_id', 'b0000000-0000-4000-8000-000000000002',
    'seller_id', 'a0000000-0000-4000-8000-000000000001',
    'price_snapshot', 10,
    'fee_percent_snapshot', 10)),
  ('public.escrows', jsonb_build_object(
    'booking_id', '20000000-0000-4000-8000-000000000001',
    'amount', 10)),
  ('public.reviews', jsonb_build_object(
    'booking_id', '20000000-0000-4000-8000-000000000001',
    'reviewer_id', 'b0000000-0000-4000-8000-000000000002',
    'reviewee_id', 'a0000000-0000-4000-8000-000000000001',
    'rating', 5)),
  ('public.point_ledger', jsonb_build_object(
    'user_id', 'a0000000-0000-4000-8000-000000000001',
    'amount', 5,
    'balance_after', 5,
    'type', 'game_reward')),
  ('public.economy_settings', '{"key": "game_reward", "value": 2, "description": "Test"}'),
  ('public.games', '{"code": "sudoku", "name": "Sudoku", "source_path": "/test.json"}'),
  ('public.daily_puzzles', jsonb_build_object(
    'game_id', (select id from public.games where code = 'sudoku'),
    'puzzle_date', '2020-01-01',
    'external_id', 'sudoku-daily-2020-01-01',
    'difficulty', 'easy',
    'puzzle_data', '{"givens": []}'::jsonb)),
  ('private.puzzle_solutions', jsonb_build_object(
    'puzzle_id', '80000000-0000-4000-8000-000000000001',
    'solution', '[]'::jsonb)),
  ('public.game_plays', jsonb_build_object(
    'user_id', 'a0000000-0000-4000-8000-000000000001',
    'puzzle_id', '80000000-0000-4000-8000-000000000001',
    'result_snapshot', '{"correct": true}'::jsonb)),
  ('public.conversations', jsonb_build_object(
    'user_a_id', 'a0000000-0000-4000-8000-000000000001',
    'user_b_id', 'b0000000-0000-4000-8000-000000000002')),
  ('public.messages', jsonb_build_object(
    'conversation_id', '30000000-0000-4000-8000-000000000001',
    'sender_id', 'a0000000-0000-4000-8000-000000000001',
    'kind', 'text',
    'body', 'Merhaba')),
  ('private.removed_message_texts', jsonb_build_object(
    'message_id', '40000000-0000-4000-8000-000000000001',
    'body', 'Merhaba')),
  ('public.notifications', jsonb_build_object(
    'user_id', 'a0000000-0000-4000-8000-000000000001',
    'type', 'new_message',
    'payload', '{"conversation_id": "30000000-0000-4000-8000-000000000001"}'::jsonb)),
  ('public.reports', jsonb_build_object(
    'reporter_id', 'a0000000-0000-4000-8000-000000000001',
    'target_type', 'user',
    'target_id', 'b0000000-0000-4000-8000-000000000002',
    'reason', 'spam')),
  ('public.blocks', jsonb_build_object(
    'blocker_id', 'a0000000-0000-4000-8000-000000000001',
    'blocked_id', 'b0000000-0000-4000-8000-000000000002'));

-- Geçerli satırı verilen değişikliklerle ekler. Yazılmayan sütunlar varsayılan
-- değerini alır. JSON değeri sütun türüne, API'deki gibi metin üzerinden çevrilir.
create function pg_temp.add_row(p_table text, p_changes jsonb default '{}')
returns void
language plpgsql
as $$
declare
  v_row jsonb;
  v_columns text;
begin
  select valid_row || p_changes into strict v_row
  from valid_rows where table_name = p_table;

  select string_agg(quote_ident(column_name), ', ') into v_columns
  from jsonb_object_keys(v_row) as column_name;

  execute format(
    'insert into %1$s (%2$s) select %2$s from jsonb_populate_record(null::%1$s, $1)',
    p_table, v_columns
  ) using v_row;
end;
$$;

-- Eklemenin tam olarak adı verilen CHECK kısıtına takıldığını doğrular.
create function pg_temp.breaks_check(
  p_table text, p_changes jsonb, p_constraint text, p_description text
)
returns text
language sql
as $$
  select throws_ok(
    format('select pg_temp.add_row(%L, %L)', p_table, p_changes),
    '23514',
    format(
      'new row for relation "%s" violates check constraint "%s"',
      split_part(p_table, '.', 2), p_constraint
    ),
    p_description
  );
$$;

-- Eklemenin adı verilen benzersizlik kuralına takıldığını doğrular.
create function pg_temp.breaks_unique(
  p_table text, p_changes jsonb, p_constraint text, p_description text
)
returns text
language sql
as $$
  select throws_ok(
    format('select pg_temp.add_row(%L, %L)', p_table, p_changes),
    '23505',
    format('duplicate key value violates unique constraint "%s"', p_constraint),
    p_description
  );
$$;

create function pg_temp.accepts(p_table text, p_changes jsonb, p_description text)
returns text
language sql
as $$
  select lives_ok(
    format('select pg_temp.add_row(%L, %L)', p_table, p_changes),
    p_description
  );
$$;


-- ---------------------------------------------------------------------------
-- Kabul 1: tablolar ve RLS
-- ---------------------------------------------------------------------------

select tables_are('public', array[
  'universities', 'departments', 'profiles', 'roles', 'user_roles', 'categories',
  'listings', 'bookings', 'escrows', 'reviews', 'wallets', 'point_ledger',
  'economy_settings', 'games', 'daily_puzzles', 'game_plays', 'conversations',
  'messages', 'notifications', 'reports', 'blocks', 'favorites'
], 'public şemasında yalnız 22 tablo vardır');

select tables_are('private', array[
  'puzzle_solutions', 'removed_message_texts'
], 'private şemasında yalnız 2 tablo vardır');

select is_empty($$
  select schemaname || '.' || tablename
  from pg_tables
  where schemaname in ('public', 'private') and not rowsecurity
$$, 'RLS bütün tablolarda açıktır');

select is_empty($$
  select tables.schemaname || '.' || tables.tablename
  from pg_tables as tables
  where tables.schemaname in ('public', 'private')
    and coalesce(obj_description(
      format('%I.%I', tables.schemaname, tables.tablename)::regclass, 'pg_class'
    ), '') = ''
$$, 'Her tablonun amacını söyleyen bir açıklaması vardır');

select results_eq($$
  select table_name::text
  from information_schema.columns
  where table_schema in ('public', 'private')
    and column_name = 'created_at'
    and data_type = 'timestamp with time zone'
    and is_nullable = 'NO'
    and column_default = case table_name
      when 'point_ledger' then 'clock_timestamp()' else 'now()'
    end
  order by table_name::text collate "C"
$$, $$
  select tablename::text
  from pg_tables
  where schemaname in ('public', 'private')
  order by tablename::text collate "C"
$$, 'Her tabloda created_at vardır; yalnız defterde varsayılanı clock_timestamp()''tır');

select results_eq($$
  select conrelid::regclass::text, pg_get_constraintdef(oid)
  from pg_constraint
  where contype = 'p'
    and connamespace in ('public'::regnamespace, 'private'::regnamespace)
    and pg_get_constraintdef(oid) <> 'PRIMARY KEY (id)'
  order by conrelid::regclass::text collate "C"
$$, $$
  values
    ('blocks', 'PRIMARY KEY (blocker_id, blocked_id)'),
    ('economy_settings', 'PRIMARY KEY (key)'),
    ('favorites', 'PRIMARY KEY (user_id, listing_id)'),
    ('user_roles', 'PRIMARY KEY (user_id, role_id)'),
    ('wallets', 'PRIMARY KEY (user_id)')
$$, 'Beş tablonun birincil anahtarı id değildir');

select results_eq($$
  select tablename::text
  from pg_tables
  where schemaname in ('public', 'private')
    and tablename not in (
      'blocks', 'economy_settings', 'favorites', 'user_roles', 'wallets', 'profiles'
    )
  order by tablename::text collate "C"
$$, $$
  select columns.table_name::text
  from information_schema.columns as columns
  join pg_constraint as primary_key
    on primary_key.contype = 'p'
    and primary_key.conrelid = format('%I.%I', columns.table_schema, columns.table_name)::regclass
    and pg_get_constraintdef(primary_key.oid) = 'PRIMARY KEY (id)'
  where columns.table_schema in ('public', 'private')
    and columns.column_name = 'id'
    and columns.data_type = 'uuid'
    and columns.column_default = 'gen_random_uuid()'
  order by columns.table_name::text collate "C"
$$, 'Diğer tablolarda, profil dışında, kendiliğinden üretilen uuid id vardır');


-- ---------------------------------------------------------------------------
-- Enum türleri
-- ---------------------------------------------------------------------------

select enum_has_labels('public', 'account_status', array['active', 'suspended'], 'account_status değerleri');
select enum_has_labels('public', 'listing_type', array['offer', 'request'], 'listing_type değerleri');
select enum_has_labels('public', 'delivery_mode', array['online', 'in_person', 'both'], 'delivery_mode değerleri');
select enum_has_labels('public', 'listing_status', array['active', 'paused', 'closed', 'removed'], 'listing_status değerleri');
select enum_has_labels('public', 'booking_status', array[
  'requested', 'accepted', 'delivered', 'disputed',
  'completed', 'rejected', 'cancelled', 'refunded'
], 'booking_status değerleri');
select enum_has_labels('public', 'escrow_status', array['held', 'released', 'refunded'], 'escrow_status değerleri');
select enum_has_labels('public', 'ledger_type', array[
  'signup_bonus', 'game_reward', 'streak_bonus',
  'escrow_hold', 'escrow_release', 'escrow_refund', 'admin_adjust'
], 'ledger_type değerleri');
select enum_has_labels('public', 'message_kind', array['text', 'system'], 'message_kind değerleri');
select enum_has_labels('public', 'report_target', array['user', 'listing', 'message', 'review'], 'report_target değerleri');
select enum_has_labels('public', 'report_reason', array[
  'spam', 'abuse', 'fraud', 'academic_dishonesty', 'other'
], 'report_reason değerleri');
select enum_has_labels('public', 'report_status', array['open', 'resolved', 'dismissed'], 'report_status değerleri');


-- ---------------------------------------------------------------------------
-- Yabancı anahtarlar ve indeksler
-- ---------------------------------------------------------------------------

-- İstemci sorguları bu adları kullanır.
select is_empty($$
  values
    ('departments_university_id_fkey', 'public.universities'),
    ('profiles_id_fkey', 'auth.users'),
    ('profiles_university_id_fkey', 'public.universities'),
    ('profiles_department_id_fkey', 'public.departments'),
    ('user_roles_user_id_fkey', 'public.profiles'),
    ('user_roles_role_id_fkey', 'public.roles'),
    ('user_roles_granted_by_fkey', 'public.profiles'),
    ('categories_parent_id_fkey', 'public.categories'),
    ('listings_owner_id_fkey', 'public.profiles'),
    ('listings_category_id_fkey', 'public.categories'),
    ('bookings_listing_id_fkey', 'public.listings'),
    ('bookings_applicant_id_fkey', 'public.profiles'),
    ('bookings_buyer_id_fkey', 'public.profiles'),
    ('bookings_seller_id_fkey', 'public.profiles'),
    ('bookings_cancelled_by_fkey', 'public.profiles'),
    ('escrows_booking_id_fkey', 'public.bookings'),
    ('escrows_resolved_by_fkey', 'public.profiles'),
    ('reviews_booking_id_fkey', 'public.bookings'),
    ('reviews_reviewer_id_fkey', 'public.profiles'),
    ('reviews_reviewee_id_fkey', 'public.profiles'),
    ('wallets_user_id_fkey', 'public.profiles'),
    ('point_ledger_user_id_fkey', 'public.profiles'),
    ('economy_settings_updated_by_fkey', 'public.profiles'),
    ('daily_puzzles_game_id_fkey', 'public.games'),
    ('puzzle_solutions_puzzle_id_fkey', 'public.daily_puzzles'),
    ('game_plays_user_id_fkey', 'public.profiles'),
    ('game_plays_puzzle_id_fkey', 'public.daily_puzzles'),
    ('game_plays_ledger_id_fkey', 'public.point_ledger'),
    ('conversations_user_a_id_fkey', 'public.profiles'),
    ('conversations_user_b_id_fkey', 'public.profiles'),
    ('messages_conversation_id_fkey', 'public.conversations'),
    ('messages_sender_id_fkey', 'public.profiles'),
    ('messages_booking_id_fkey', 'public.bookings'),
    ('removed_message_texts_message_id_fkey', 'public.messages'),
    ('notifications_user_id_fkey', 'public.profiles'),
    ('reports_reporter_id_fkey', 'public.profiles'),
    ('reports_handled_by_fkey', 'public.profiles'),
    ('blocks_blocker_id_fkey', 'public.profiles'),
    ('blocks_blocked_id_fkey', 'public.profiles'),
    ('favorites_user_id_fkey', 'public.profiles'),
    ('favorites_listing_id_fkey', 'public.listings')
  except
  select constraint_row.conname::text, format('%s.%s', namespace.nspname, target.relname)
  from pg_constraint as constraint_row
  join pg_class as target on target.oid = constraint_row.confrelid
  join pg_namespace as namespace on namespace.oid = target.relnamespace
  where constraint_row.contype = 'f'
    and constraint_row.connamespace in ('public'::regnamespace, 'private'::regnamespace)
$$, 'Yabancı anahtarlar Postgres''in varsayılan adlarıyla vardır');

select is(
  (
    select string_agg(format('%s %s', conname, confdeltype), ', ')
    from pg_constraint
    where contype = 'f'
      and connamespace in ('public'::regnamespace, 'private'::regnamespace)
      and confdeltype <> 'a'
  ),
  'profiles_id_fkey c',
  'Silme kuralı yalnız profilde vardır: giriş hesabı silinince profil de silinir'
);

select is_empty($$
  values
    ('listings', 'status, created_at DESC'),
    ('listings', 'owner_id'),
    ('bookings', 'listing_id'),
    ('bookings', 'buyer_id, status'),
    ('bookings', 'seller_id, status'),
    ('bookings', 'status, delivered_at'),
    ('point_ledger', 'user_id, created_at DESC'),
    ('messages', 'conversation_id, created_at DESC'),
    ('messages', 'booking_id'),
    ('notifications', 'user_id, created_at DESC'),
    ('reviews', 'reviewee_id, created_at DESC'),
    ('reports', 'status, created_at'),
    ('conversations', 'user_b_id')
  except
  select tablename::text, substring(indexdef from 'USING btree \(([^)]*)\)$')
  from pg_indexes
  where schemaname = 'public'
$$, 'Sorgu indeksleri vardır');


-- ---------------------------------------------------------------------------
-- İstemciye kapalı şema ve doğrudan yazılamayan tablolar
-- ---------------------------------------------------------------------------

select is_empty($$
  select role_name
  from unnest(array['anon', 'authenticated']) as role_name
  where has_schema_privilege(role_name, 'private', 'usage, create')
$$, 'İstemci rolleri private şemasını kullanamaz');

select is_empty($$
  select role_name, table_name
  from unnest(array['anon', 'authenticated']) as role_name
  cross join unnest(array['private.puzzle_solutions', 'private.removed_message_texts']) as table_name
  where has_table_privilege(role_name, table_name, 'select, insert, update, delete, truncate')
$$, 'İstemci rollerinin private tablolarında hiçbir izni yoktur');

select is_empty($$
  select role_name
  from unnest(array['public', 'anon', 'authenticated']) as role_name
  where has_function_privilege(role_name, 'private.clock_now()', 'execute')
$$, 'İstemci rolleri private.clock_now() fonksiyonunu çalıştıramaz');

select is(
  private.clock_now(), transaction_timestamp(),
  'private.clock_now() işlemin başladığı anı döner'
);

select is_empty($$
  select role_name, table_name
  from unnest(array['anon', 'authenticated', 'service_role']) as role_name
  cross join unnest(array['public.wallets', 'public.point_ledger', 'public.escrows']) as table_name
  where has_table_privilege(role_name, table_name, 'insert, update, delete, truncate')
$$, 'Bağlantı rolleri bakiye, defter ve emanet tablolarına doğrudan yazamaz');


-- ---------------------------------------------------------------------------
-- Kabul 9 ve 10: ilk veriler
-- ---------------------------------------------------------------------------

select is((select count(*)::int from public.categories where parent_id is null), 9, '9 ana kategori vardır');
select is((select count(*)::int from public.categories where parent_id is not null), 5, '5 alt kategori vardır');
select is((select count(*)::int from public.universities), 2, '2 üniversite vardır');
select is((select count(*)::int from public.departments), 73, '73 bölüm vardır');
select is((select count(*)::int from public.games), 3, '3 oyun vardır');
select is((select count(*)::int from public.roles), 3, '3 rol vardır');
select is((select count(*)::int from public.economy_settings), 7, '7 ekonomi ayarı vardır');

select results_eq($$
  select category.sort_order, category.name, parent.name
  from public.categories as category
  left join public.categories as parent on parent.id = category.parent_id
  order by parent.name nulls first, category.sort_order
$$, $$
  values
    (1, 'Dersler', null),
    (2, 'Ödev ve proje', null),
    (3, 'Sınav hazırlık', null),
    (4, 'Yabancı dil', null),
    (5, 'Tasarım ve sunum', null),
    (6, 'Bilgisayar ve telefon', null),
    (7, 'Spor ve hobi', null),
    (8, 'Günlük işler', null),
    (9, 'Diğer', null),
    (1, 'Matematik', 'Dersler'),
    (2, 'Fizik', 'Dersler'),
    (3, 'Kimya', 'Dersler'),
    (4, 'Programlama', 'Dersler'),
    (5, 'İstatistik', 'Dersler')
$$, 'Kategoriler doğru sırada ve doğru ana kategoridedir');

select results_eq($$
  select university.name, university.email_domain, university.is_active, count(department.id)::int
  from public.universities as university
  left join public.departments as department on department.university_id = university.id
  group by university.id
  order by university.email_domain
$$, $$
  values
    ('İnönü Üniversitesi', 'ogr.inonu.edu.tr', true, 70),
    ('Örnek Üniversitesi', 'ogr.ornekuni.edu.tr', true, 3)
$$, 'Üniversiteler alan adları ve bölüm sayılarıyla yüklenmiştir');

select is(
  (select count(*)::int from public.departments where name = 'Radyo, Televizyon ve Sinema'),
  1, '"Radyo, Televizyon ve Sinema" tek bölümdür'
);

select results_eq($$
  select code, name from public.roles order by code
$$, $$
  values ('admin', 'Admin'), ('moderator', 'Moderatör'), ('student', 'Öğrenci')
$$, 'Rollerin ekranda görünen adları doğrudur');

select results_eq($$
  select code, name, source_path from public.games order by code
$$, $$
  values
    ('queensguard', 'Queensguard', '/games/queensguard/dailies/{tarih}.json'),
    ('sudoku', 'Sudoku', '/games/sudoku/dailies/{tarih}.json'),
    ('sudoku_mini', 'Mini Sudoku', '/games/sudoku/mini/dailies/{tarih}.json')
$$, 'Oyunların adları ve kaynak yolları doğrudur');

-- Queensguard ilk veride pasiftir; ekranıyla birlikte gelen 20261231000400
-- numaralı migration onu etkinleştirir.
select results_eq($$
  select code, is_active from public.games order by code
$$, $$
  values
    ('queensguard', exists (
      select 1 from supabase_migrations.schema_migrations
      where version = '20261231000400'
    )),
    ('sudoku', true),
    ('sudoku_mini', true)
$$, 'Yalnız Sudoku ve Mini Sudoku etkindir; Queensguard, ekranı gelene kadar pasiftir');

select results_eq($$
  select key, value, description from public.economy_settings order by key collate "C"
$$, $$
  values
    ('auto_complete_hours', 48, 'Teslimden sonra yanıt gelmezse'),
    ('daily_game_reward_limit', 3, 'Günde ödül alınan en çok bulmaca'),
    ('game_reward', 2, 'Kazanılan her bulmaca'),
    ('platform_fee_percent', 10, 'Tamamlanan işten yakılan'),
    ('signup_bonus', 50, 'İlk girişte, bir kez'),
    ('streak_bonus', 50, 'Seri tamamlanınca'),
    ('streak_days', 7, 'Bonus için gereken ardışık gün')
$$, 'Ekonomi ayarları başlangıç değerleriyle yüklenmiştir');


-- ---------------------------------------------------------------------------
-- Zorunlu metin yalnız boşluktan oluşamaz
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check(
  table_name, jsonb_build_object(column_name, '   '),
  format('%s_%s_check', split_part(table_name, '.', 2), column_name),
  format('%s.%s yalnız boşluktan oluşamaz', table_name, column_name)
)
from (values
  ('public.universities', 'name'),
  ('public.universities', 'email_domain'),
  ('public.departments', 'name'),
  ('public.profiles', 'full_name'),
  ('public.roles', 'name'),
  ('public.categories', 'name'),
  ('public.listings', 'title'),
  ('public.listings', 'description'),
  ('public.economy_settings', 'description'),
  ('public.games', 'name'),
  ('public.games', 'source_path'),
  ('public.daily_puzzles', 'external_id'),
  ('public.messages', 'body'),
  ('private.removed_message_texts', 'body')
) as required_text (table_name, column_name);


-- ---------------------------------------------------------------------------
-- Üniversite, rol, profil ve kategori
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.universities', '{"email_domain": "@ogr.test.edu.tr"}',
  'universities_email_domain_check', 'E-posta alan adı "@" ile başlayamaz');
select pg_temp.breaks_unique('public.universities', '{"name": "İnönü Üniversitesi"}',
  'universities_name_key', 'Aynı adlı ikinci üniversite eklenemez');
select pg_temp.breaks_unique('public.universities', '{"email_domain": "ogr.inonu.edu.tr"}',
  'universities_email_domain_key', 'Aynı alan adlı ikinci üniversite eklenemez');
select pg_temp.breaks_unique('public.departments', '{"name": "Fizik"}',
  'departments_university_id_name_key', 'Aynı üniversiteye aynı adlı ikinci bölüm eklenemez');

select pg_temp.breaks_check('public.roles', '{"code": "teacher"}',
  'roles_code_check', 'Üç rol dışında rol eklenemez');
select pg_temp.breaks_unique('public.roles', '{}',
  'roles_code_key', 'Aynı rol ikinci kez eklenemez');

select pg_temp.breaks_check('public.profiles', '{"full_name": " A "}',
  'profiles_full_name_check', 'Ad en az 2 karakterdir; kenardaki boşluk sayılmaz');
select pg_temp.breaks_check('public.profiles', jsonb_build_object('full_name', repeat('a', 61)),
  'profiles_full_name_check', 'Ad en çok 60 karakterdir');
select pg_temp.breaks_check('public.profiles', '{"class_year": 0}',
  'profiles_class_year_check', 'Sınıf 0 olamaz');
select pg_temp.breaks_check('public.profiles', '{"class_year": 7}',
  'profiles_class_year_check', 'Sınıf 7 olamaz');
select pg_temp.breaks_check('public.profiles', jsonb_build_object('bio', repeat('a', 301)),
  'profiles_bio_check', 'Tanıtım yazısı en çok 300 karakterdir');

-- Kabul 12
select pg_temp.breaks_unique('public.categories', '{"name": "Dersler"}',
  'categories_parent_id_name_key', 'İkinci bir "Dersler" ana kategorisi eklenemez');
select pg_temp.breaks_unique('public.categories',
  jsonb_build_object('name', 'Fizik', 'parent_id',
    (select id from public.categories where name = 'Dersler' and parent_id is null)),
  'categories_parent_id_name_key', 'Dersler altında ikinci bir "Fizik" eklenemez');
select pg_temp.accepts('public.categories',
  jsonb_build_object('name', 'Fizik', 'parent_id',
    (select id from public.categories where name = 'Sınav hazırlık' and parent_id is null)),
  'Başka bir ana kategorinin altında "Fizik" eklenebilir');


-- ---------------------------------------------------------------------------
-- Kabul 3, 6 ve 13: ilanlar
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.listings', '{"price": 0}',
  'listings_price_check', 'Fiyatı 0 olan ilan eklenemez');
select pg_temp.breaks_check('public.listings', '{"price": -5}',
  'listings_price_check', 'Fiyatı negatif olan ilan eklenemez');
select throws_ok(
  $$ select pg_temp.add_row('public.listings', '{"price": 10.5}') $$,
  '22P02', 'invalid input syntax for type integer: "10.5"',
  'Fiyatı ondalıklı olan ilan eklenemez'
);
select throws_ok(
  $$ select pg_temp.add_row('public.listings', '{"price": 2147483648}') $$,
  '22003', 'value "2147483648" is out of range for type integer',
  'Fiyatı üst sınırı aşan ilan eklenemez'
);
select pg_temp.accepts('public.listings', '{"price": 1}', 'Fiyat 1 olabilir');
select pg_temp.accepts('public.listings', '{"price": 2147483647}', 'Fiyat 2.147.483.647 olabilir');

select pg_temp.breaks_check('public.listings', '{"title": "Ders"}',
  'listings_title_check', '4 karakterlik başlık eklenemez');
select pg_temp.breaks_check('public.listings', '{"title": "  Ders  "}',
  'listings_title_check', 'Başlığın kenarındaki boşluk uzunluğa sayılmaz');
select pg_temp.breaks_check('public.listings', jsonb_build_object('title', repeat('a', 81)),
  'listings_title_check', 'Başlık en çok 80 karakterdir');
select pg_temp.breaks_check('public.listings', jsonb_build_object('description', repeat('a', 19)),
  'listings_description_check', 'Açıklama en az 20 karakterdir');
select pg_temp.breaks_check('public.listings', jsonb_build_object('description', repeat('a', 2001)),
  'listings_description_check', 'Açıklama en çok 2000 karakterdir');

select pg_temp.breaks_check('public.listings', '{"type": "request", "capacity": 2}',
  'listings_check', 'Kapasitesi 2 olan talep ilanı eklenemez');
select pg_temp.accepts('public.listings', '{"type": "request", "capacity": 1}',
  'Kapasitesi 1 olan talep ilanı eklenebilir');
select pg_temp.breaks_check('public.listings', '{"capacity": 0}',
  'listings_capacity_check', 'Kapasite en az 1''dir');

select pg_temp.breaks_check('public.listings', '{"delivery_mode": "in_person"}',
  'listings_check1', 'Konumsuz yüz yüze ilan eklenemez');
select pg_temp.breaks_check('public.listings', '{"delivery_mode": "both"}',
  'listings_check1', 'Konumsuz "ikisi de" ilanı eklenemez');
select pg_temp.breaks_check('public.listings', '{"delivery_mode": "in_person", "location_text": "   "}',
  'listings_check1', 'Konumu yalnız boşluk olan yüz yüze ilan eklenemez');
select pg_temp.accepts('public.listings', '{"delivery_mode": "in_person", "location_text": "Merkez kütüphane"}',
  'Konumu yazılan yüz yüze ilan eklenebilir');
select pg_temp.breaks_check('public.listings',
  jsonb_build_object('delivery_mode', 'both', 'location_text', repeat('a', 101)),
  'listings_location_text_check', 'Konum en çok 100 karakterdir');


-- ---------------------------------------------------------------------------
-- Kabul 5: rezervasyonlar
-- ---------------------------------------------------------------------------

select pg_temp.accepts('public.listings', '{"id": "10000000-0000-4000-8000-000000000001"}',
  'Rezervasyon testlerinin ilanı eklenir');

select pg_temp.breaks_check('public.bookings', '{"seller_id": "b0000000-0000-4000-8000-000000000002"}',
  'bookings_check', 'Alıcı ile satıcı aynı kişi olamaz');
select pg_temp.breaks_check('public.bookings', '{"applicant_id": "c0000000-0000-4000-8000-000000000003"}',
  'bookings_check1', 'Başvuran, alıcı ya da satıcıdır');
select pg_temp.breaks_check('public.bookings', '{"status": "disputed"}',
  'bookings_check2', 'Nedeni yazılmayan itiraz kaydedilemez');
select pg_temp.breaks_check('public.bookings', '{"status": "disputed", "dispute_reason": "   "}',
  'bookings_dispute_reason_check', 'İtiraz nedeni yalnız boşluktan oluşamaz');
select pg_temp.breaks_check('public.bookings', '{"fee_percent_snapshot": 51}',
  'bookings_fee_percent_snapshot_check', 'Rezervasyonun kesinti oranı en çok 50''dir');
select pg_temp.breaks_check('public.bookings', '{"price_snapshot": 0}',
  'bookings_price_snapshot_check', 'Rezervasyonun fiyatı en az 1''dir');
select pg_temp.breaks_check('public.bookings', jsonb_build_object('note', repeat('a', 501)),
  'bookings_note_check', 'Başvuru notu en çok 500 karakterdir');

select pg_temp.accepts('public.bookings', '{"id": "20000000-0000-4000-8000-000000000001"}',
  'İlk başvuru eklenir');
select pg_temp.breaks_unique('public.bookings', jsonb_build_object('status', open_status, 'dispute_reason', 'Test'),
  'bookings_listing_id_applicant_id_idx',
  format('Aynı başvuranın aynı ilanda ikinci açık (%s) rezervasyonu eklenemez', open_status))
from unnest(array['requested', 'accepted', 'delivered', 'disputed']) as open_status;

update public.bookings set status = 'rejected'
where id = '20000000-0000-4000-8000-000000000001';

select pg_temp.accepts('public.bookings', '{}',
  'İlk başvuru reddedilince aynı kişi yeniden başvurabilir');


-- ---------------------------------------------------------------------------
-- Kabul 13: emanetler
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.escrows', jsonb_build_object('status', escrow_status, 'fee_amount', 1),
  'escrows_check', format('Emanet %s iken kesinti dolu olamaz', escrow_status))
from unnest(array['held', 'refunded']) as escrow_status;
select pg_temp.breaks_check('public.escrows', '{"status": "released"}',
  'escrows_check', 'Emanet aktarılınca kesinti yazılır');
select pg_temp.breaks_check('public.escrows', '{"status": "released", "fee_amount": 11}',
  'escrows_check1', 'Kesinti emanet tutarını aşamaz');
select pg_temp.breaks_check('public.escrows', '{"status": "released", "fee_amount": -1}',
  'escrows_fee_amount_check', 'Kesinti negatif olamaz');
select pg_temp.breaks_check('public.escrows',
  '{"status": "refunded", "resolved_by": "c0000000-0000-4000-8000-000000000003"}',
  'escrows_check2', 'Gerekçesi olmayan itiraz kararı kaydedilemez');
select pg_temp.breaks_check('public.escrows',
  '{"status": "refunded", "resolved_by": "c0000000-0000-4000-8000-000000000003", "resolution_note": "   "}',
  'escrows_resolution_note_check', 'İtiraz kararının gerekçesi yalnız boşluktan oluşamaz');
select pg_temp.accepts('public.escrows', '{"status": "released", "fee_amount": 0}',
  'Kesintisi 0 olan aktarım kaydedilebilir');
select pg_temp.breaks_unique('public.escrows', '{}',
  'escrows_booking_id_key', 'Bir rezervasyonun ikinci emaneti olamaz');


-- ---------------------------------------------------------------------------
-- Değerlendirmeler
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.reviews', '{"reviewee_id": "b0000000-0000-4000-8000-000000000002"}',
  'reviews_check', 'Kullanıcı kendini değerlendiremez');
select pg_temp.breaks_check('public.reviews', '{"rating": 0}',
  'reviews_rating_check', 'Puan 0 olamaz');
select pg_temp.breaks_check('public.reviews', '{"rating": 6}',
  'reviews_rating_check', 'Puan 6 olamaz');
select pg_temp.breaks_check('public.reviews', jsonb_build_object('comment', repeat('a', 501)),
  'reviews_comment_check', 'Yorum en çok 500 karakterdir');
select pg_temp.accepts('public.reviews', '{}', 'İlk değerlendirme eklenir');
select pg_temp.breaks_unique('public.reviews', '{}',
  'reviews_booking_id_reviewer_id_key', 'Aynı kişi aynı rezervasyonu ikinci kez değerlendiremez');


-- ---------------------------------------------------------------------------
-- Kabul 2, 8 ve 11: cüzdan ve defter
-- ---------------------------------------------------------------------------

select throws_ok($$
  update public.wallets set balance = -1
  where user_id = 'a0000000-0000-4000-8000-000000000001'
$$, '23514',
  'new row for relation "wallets" violates check constraint "wallets_balance_check"',
  'Bakiye -1 yapılamaz');

select pg_temp.breaks_check('public.point_ledger',
  jsonb_build_object('type', ledger_type, 'amount', wrong_amount),
  'point_ledger_check',
  format('%s satırının tutarı %s olamaz', ledger_type, wrong_amount))
from (values
  ('signup_bonus', -5), ('game_reward', -5), ('streak_bonus', -5),
  ('escrow_hold', 5), ('escrow_release', -5), ('escrow_refund', -5)
) as wrong_direction (ledger_type, wrong_amount);

select pg_temp.breaks_check('public.point_ledger',
  '{"type": "admin_adjust", "amount": 0, "note": "Test", "ref_id": "50000000-0000-4000-8000-000000000001"}',
  'point_ledger_amount_check', 'Defter satırının tutarı 0 olamaz');
select pg_temp.breaks_check('public.point_ledger', '{"balance_after": -1}',
  'point_ledger_balance_after_check', 'İşlem sonrası bakiye negatif olamaz');
select pg_temp.breaks_check('public.point_ledger', '{"ref_type": "listing"}',
  'point_ledger_ref_type_check', 'Bilinmeyen kayıt türü yazılamaz');
select pg_temp.breaks_check('public.point_ledger',
  '{"type": "admin_adjust", "ref_id": "50000000-0000-4000-8000-000000000001"}',
  'point_ledger_check1', 'Gerekçesi olmayan kredi düzeltme yazılamaz');
select pg_temp.breaks_check('public.point_ledger',
  '{"type": "admin_adjust", "note": "   ", "ref_id": "50000000-0000-4000-8000-000000000001"}',
  'point_ledger_note_check', 'Kredi düzeltmenin gerekçesi yalnız boşluktan oluşamaz');
select pg_temp.breaks_check('public.point_ledger', '{"type": "admin_adjust", "note": "Test"}',
  'point_ledger_check1', 'İşlem anahtarı olmayan kredi düzeltme yazılamaz');

select pg_temp.accepts('public.point_ledger',
  '{"type": "admin_adjust", "amount": -5, "note": "Test", "ref_id": "50000000-0000-4000-8000-000000000001"}',
  'Kredi düzeltme eksi tutarla yazılabilir');
select pg_temp.breaks_unique('public.point_ledger',
  '{"type": "admin_adjust", "note": "Test", "ref_id": "50000000-0000-4000-8000-000000000001"}',
  'point_ledger_ref_id_idx', 'Aynı işlem anahtarıyla ikinci kredi düzeltme yazılamaz');

select pg_temp.accepts('public.point_ledger', '{"id": "60000000-0000-4000-8000-000000000001"}',
  'Art arda iki defter satırının ilki yazılır');
select pg_temp.accepts('public.point_ledger', '{"id": "60000000-0000-4000-8000-000000000002"}',
  'Art arda iki defter satırının ikincisi yazılır');
select cmp_ok(
  (select created_at from public.point_ledger where id = '60000000-0000-4000-8000-000000000002'),
  '>',
  (select created_at from public.point_ledger where id = '60000000-0000-4000-8000-000000000001'),
  'Aynı işlemde sonra yazılan defter satırının saati daha ileridir'
);


-- ---------------------------------------------------------------------------
-- Kabul 4: ekonomi ayarları
-- ---------------------------------------------------------------------------

create temporary table setting_limits (key text, lowest int, highest int);

insert into setting_limits values
  ('signup_bonus', 0, 1000),
  ('game_reward', 0, 20),
  ('daily_game_reward_limit', 0, 3),
  ('streak_days', 2, 30),
  ('streak_bonus', 0, 500),
  ('platform_fee_percent', 0, 50),
  ('auto_complete_hours', 1, 168);

select throws_ok(
  format('update public.economy_settings set value = %s where key = %L', wrong_value, key),
  '23514',
  'new row for relation "economy_settings" violates check constraint "economy_settings_check"',
  format('%s ayarı %s olamaz', key, wrong_value)
)
from setting_limits
cross join lateral (values (lowest - 1), (highest + 1)) as outside (wrong_value);

select lives_ok($$
  update public.economy_settings as setting set value = lowest
  from setting_limits where setting_limits.key = setting.key
$$, 'Bütün ayarlar alt sınırını alabilir');
select lives_ok($$
  update public.economy_settings as setting set value = highest
  from setting_limits where setting_limits.key = setting.key
$$, 'Bütün ayarlar üst sınırını alabilir');

select pg_temp.breaks_check('public.economy_settings', '{"key": "new_setting", "value": 1}',
  'economy_settings_check', 'Sekizinci bir ayar eklenemez');


-- ---------------------------------------------------------------------------
-- Oyunlar ve bulmacalar
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.games', '{"code": "chess"}',
  'games_code_check', 'Üç oyun dışında oyun eklenemez');
select pg_temp.breaks_unique('public.games', '{}',
  'games_code_key', 'Aynı oyun ikinci kez eklenemez');

select pg_temp.breaks_check('public.daily_puzzles', '{"difficulty": "extreme"}',
  'daily_puzzles_difficulty_check', 'Bilinmeyen zorluk yazılamaz');
select pg_temp.accepts('public.daily_puzzles', '{"id": "80000000-0000-4000-8000-000000000001"}',
  'Günün ilk bulmacası eklenir');
select pg_temp.breaks_unique('public.daily_puzzles', '{}',
  'daily_puzzles_game_id_puzzle_date_key', 'Bir oyunun aynı güne ikinci bulmacası eklenemez');

select pg_temp.accepts('private.puzzle_solutions', '{}', 'Bulmacanın çözümü eklenir');
select pg_temp.breaks_unique('private.puzzle_solutions', '{}',
  'puzzle_solutions_puzzle_id_key', 'Bir bulmacanın ikinci çözümü eklenemez');

select pg_temp.accepts('public.game_plays', '{}', 'Kazanılan bulmaca kaydedilir');
select pg_temp.breaks_unique('public.game_plays', '{}',
  'game_plays_user_id_puzzle_id_key', 'Aynı kişi aynı bulmacayı ikinci kez kazanamaz');


-- ---------------------------------------------------------------------------
-- Kabul 7: sohbet ve mesajlar
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.conversations',
  '{"user_a_id": "b0000000-0000-4000-8000-000000000002", "user_b_id": "a0000000-0000-4000-8000-000000000001"}',
  'conversations_check', 'Sohbette küçük kimlik A tarafındadır');
select pg_temp.breaks_check('public.conversations', '{"user_a_last_read_at": "2026-12-20T11:30:00Z"}',
  'conversations_check1', 'A tarafının okuma anı, okunan mesaj olmadan yazılamaz');
select pg_temp.breaks_check('public.conversations',
  '{"user_b_last_read_message_id": "40000000-0000-4000-8000-000000000001"}',
  'conversations_check2', 'B tarafının okuduğu mesaj, okuma anı olmadan yazılamaz');
select pg_temp.accepts('public.conversations', '{"id": "30000000-0000-4000-8000-000000000001"}',
  'Mesaj testlerinin sohbeti eklenir');
select pg_temp.breaks_unique('public.conversations', '{}',
  'conversations_user_a_id_user_b_id_key', 'Aynı iki kişinin ikinci sohbeti eklenemez');

select pg_temp.breaks_check('public.messages', '{"body": null}',
  'messages_check1', 'Metni olmayan mesaj eklenemez');
select pg_temp.breaks_check('public.messages', '{"body": ""}',
  'messages_body_check', 'Metni boş dize olan mesaj eklenemez');
select pg_temp.accepts('public.messages', '{"body": null, "deleted_at": "2026-12-20T11:30:00Z"}',
  'Gönderenin sildiği mesajın metni boş olabilir');
select pg_temp.accepts('public.messages', '{"body": null, "removed_at": "2026-12-20T11:30:00Z"}',
  'Moderatörün kaldırdığı mesajın metni boş olabilir');
select pg_temp.breaks_check('public.messages', jsonb_build_object('body', repeat('a', 2001)),
  'messages_check', 'Mesaj en çok 2000 karakterdir');
select pg_temp.breaks_check('public.messages', '{"sender_id": null}',
  'messages_check1', 'Göndereni olmayan kullanıcı mesajı eklenemez');
select pg_temp.breaks_check('public.messages', '{"booking_id": "20000000-0000-4000-8000-000000000001"}',
  'messages_check1', 'Kullanıcı mesajı rezervasyona bağlanamaz');
select pg_temp.breaks_check('public.messages',
  '{"kind": "system", "booking_id": "20000000-0000-4000-8000-000000000001"}',
  'messages_check2', 'Sistem mesajının göndereni olamaz');
select pg_temp.breaks_check('public.messages', '{"kind": "system", "sender_id": null}',
  'messages_check2', 'Sistem mesajı rezervasyona bağlıdır');
select pg_temp.accepts('public.messages',
  '{"kind": "system", "sender_id": null, "booking_id": "20000000-0000-4000-8000-000000000001"}',
  'Rezervasyona bağlı sistem mesajı eklenebilir');

select pg_temp.accepts('public.messages', '{"id": "40000000-0000-4000-8000-000000000001"}',
  'Metni olan mesaj eklenebilir');
select pg_temp.accepts('private.removed_message_texts', '{}', 'Silinen mesajın metni saklanır');
select pg_temp.breaks_unique('private.removed_message_texts', '{}',
  'removed_message_texts_message_id_key', 'Silinen mesajın ikinci metin kaydı olamaz');


-- ---------------------------------------------------------------------------
-- Bildirim, şikâyet ve engelleme
-- ---------------------------------------------------------------------------

select pg_temp.breaks_check('public.notifications', '{"type": "listing_removed"}',
  'notifications_type_check', 'Listede olmayan bildirim türü yazılamaz');
select pg_temp.breaks_check('public.notifications', '{"payload": []}',
  'notifications_payload_check', 'Bildirimin içeriği JSON nesnesidir');

select pg_temp.breaks_check('public.reports', '{"reason": "other", "details": "   "}',
  'reports_check', '"Diğer" nedeniyle yapılan şikâyetin açıklaması zorunludur');
select pg_temp.breaks_check('public.reports', jsonb_build_object('details', repeat('a', 501)),
  'reports_details_check', 'Şikâyet açıklaması en çok 500 karakterdir');
select pg_temp.accepts('public.reports', '{"id": "70000000-0000-4000-8000-000000000001"}',
  'İlk şikâyet eklenir');
select pg_temp.breaks_unique('public.reports', '{"reason": "fraud"}',
  'reports_reporter_id_target_type_target_id_idx',
  'Aynı kişi aynı içerik için ikinci açık şikâyeti ekleyemez');

update public.reports set status = 'dismissed'
where id = '70000000-0000-4000-8000-000000000001';

select pg_temp.accepts('public.reports', '{}',
  'Şikâyet sonuçlanınca aynı içerik yeniden şikâyet edilebilir');

select pg_temp.breaks_check('public.blocks', '{"blocked_id": "a0000000-0000-4000-8000-000000000001"}',
  'blocks_check', 'Kullanıcı kendini engelleyemez');


select * from finish();

rollback;
