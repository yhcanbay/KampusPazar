-- Yetki kuralları ve askı kontrolü.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(209);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

-- Test kayıtlarının okunur adları. Bütün roller okuyabilir.
create temporary table ids (name text primary key, id uuid not null unique);

grant select on ids to public;

create function pg_temp.id(p_name text)
returns uuid
language plpgsql
stable
as $$
declare
  v_id uuid;
begin
  select ids.id into strict v_id from ids where ids.name = p_name;
  return v_id;
end;
$$;

-- Çağıranın tabloda görebildiği test kayıtlarının adları.
create function pg_temp.visible(p_table text)
returns text
language plpgsql
as $$
declare
  v_names text;
begin
  execute format(
    'select string_agg(ids.name, '', '' order by ids.name collate "C")
     from ids where exists (select 1 from public.%I as row where row.id = ids.id)',
    p_table
  ) into v_names;

  return coalesce(v_names, 'hiçbiri');
end;
$$;

create function pg_temp.affected_rows(p_sql text)
returns integer
language plpgsql
as $$
declare
  v_count integer;
begin
  execute p_sql;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- İşlemi yapmaya izin yoktur; satıra hiç bakılmaz.
create function pg_temp.no_permission(p_sql text, p_table text, p_description text)
returns text
language sql
as $$
  select throws_ok(
    p_sql, '42501', format('permission denied for table %s', p_table), p_description
  );
$$;

-- İzin vardır ama politika bu satırı reddeder.
create function pg_temp.policy_rejects(p_sql text, p_table text, p_description text)
returns text
language sql
as $$
  select throws_ok(
    p_sql, '42501',
    format('new row violates row-level security policy for table "%s"', p_table),
    p_description
  );
$$;


-- ---------------------------------------------------------------------------
-- Test verisi
-- ---------------------------------------------------------------------------

-- Ayşe ilan sahibi, Burak ve Emre onunla iş yapmış öğrencilerdir. Ceren hiçbir
-- işin tarafı değildir. Deniz'i Ayşe engellemiştir. Sena askıdadır.
insert into ids values
  ('ayse', tests.create_user('p04.ayse@ogr.ornekuni.edu.tr', 'Ayşe Test')),
  ('burak', tests.create_user('p04.burak@ogr.ornekuni.edu.tr', 'Burak Test')),
  ('ceren', tests.create_user('p04.ceren@ogr.ornekuni.edu.tr', 'Ceren Test')),
  ('deniz', tests.create_user('p04.deniz@ogr.ornekuni.edu.tr', 'Deniz Test')),
  ('emre', tests.create_user('p04.emre@ogr.ornekuni.edu.tr', 'Emre Test')),
  ('sena', tests.create_user('p04.sena@ogr.ornekuni.edu.tr', 'Sena Test')),
  ('moderator', tests.create_user('p04.mert@ogr.ornekuni.edu.tr', 'Mert Test', '{student,moderator}')),
  ('admin', tests.create_user('p04.ada@ogr.ornekuni.edu.tr', 'Ada Test', '{student,admin}'));

update public.profiles set status = 'suspended' where id = pg_temp.id('sena');

select tests.set_balance(pg_temp.id('ayse'), 100);
select tests.set_balance(pg_temp.id('burak'), 40);

insert into ids values
  ('ayse_active', tests.create_listing(pg_temp.id('ayse'), 'offer', 30, 5)),
  ('ayse_other', tests.create_listing(pg_temp.id('ayse'), 'offer', 30, 5)),
  ('ayse_paused', tests.create_listing(pg_temp.id('ayse'), 'offer', 30, 5)),
  ('ayse_removed', tests.create_listing(pg_temp.id('ayse'), 'offer', 30, 5)),
  ('burak_closed_offer', tests.create_listing(pg_temp.id('burak'), 'offer', 30, 5)),
  ('burak_closed_request', tests.create_listing(pg_temp.id('burak'), 'request', 30, 1)),
  ('deniz_active', tests.create_listing(pg_temp.id('deniz'), 'offer', 30, 5)),
  ('sena_active', tests.create_listing(pg_temp.id('sena'), 'offer', 30, 5));

update public.listings set status = 'paused' where id = pg_temp.id('ayse_paused');
update public.listings set status = 'removed' where id = pg_temp.id('ayse_removed');
update public.listings set status = 'closed'
where id in (pg_temp.id('burak_closed_offer'), pg_temp.id('burak_closed_request'));

-- Kalan kayıtların kimlikleri önceden üretilir.
insert into ids
select name, gen_random_uuid()
from unnest(array[
  'booking_accepted', 'booking_completed', 'booking_disputed', 'booking_request',
  'booking_reviewed',
  'escrow_accepted', 'escrow_completed', 'escrow_disputed', 'escrow_request',
  'escrow_reviewed',
  'review_kept', 'review_removed',
  'ledger_ayse', 'ledger_burak',
  'conversation_blocked', 'conversation_open', 'conversation_sena',
  'message_blocked', 'message_sena', 'message_system', 'message_text',
  'notification_ayse', 'notification_burak',
  'report_admin', 'report_listing', 'report_moderator',
  'puzzle_today', 'puzzle_tomorrow', 'play_ayse',
  'nobody'
]) as name;

insert into public.bookings (
  id, listing_id, applicant_id, buyer_id, seller_id, price_snapshot,
  fee_percent_snapshot, status, dispute_reason
)
values
  (pg_temp.id('booking_accepted'), pg_temp.id('ayse_active'), pg_temp.id('deniz'),
    pg_temp.id('deniz'), pg_temp.id('ayse'), 30, 10, 'accepted', null),
  (pg_temp.id('booking_completed'), pg_temp.id('ayse_active'), pg_temp.id('burak'),
    pg_temp.id('burak'), pg_temp.id('ayse'), 30, 10, 'completed', null),
  (pg_temp.id('booking_reviewed'), pg_temp.id('ayse_active'), pg_temp.id('emre'),
    pg_temp.id('emre'), pg_temp.id('ayse'), 30, 10, 'completed', null),
  (pg_temp.id('booking_disputed'), pg_temp.id('burak_closed_offer'), pg_temp.id('ayse'),
    pg_temp.id('ayse'), pg_temp.id('burak'), 30, 10, 'disputed', 'Yardım yapılmadı.'),
  -- Talep ilanında ilan sahibi alıcı, başvuran satıcıdır
  (pg_temp.id('booking_request'), pg_temp.id('burak_closed_request'), pg_temp.id('emre'),
    pg_temp.id('burak'), pg_temp.id('emre'), 30, 10, 'accepted', null);

insert into public.escrows (id, booking_id, amount, status, fee_amount)
values
  (pg_temp.id('escrow_accepted'), pg_temp.id('booking_accepted'), 30, 'held', null),
  (pg_temp.id('escrow_completed'), pg_temp.id('booking_completed'), 30, 'released', 3),
  (pg_temp.id('escrow_reviewed'), pg_temp.id('booking_reviewed'), 30, 'released', 3),
  (pg_temp.id('escrow_disputed'), pg_temp.id('booking_disputed'), 30, 'held', null),
  (pg_temp.id('escrow_request'), pg_temp.id('booking_request'), 30, 'held', null);

insert into public.reviews (
  id, booking_id, reviewer_id, reviewee_id, rating, removed_at
)
values
  (pg_temp.id('review_kept'), pg_temp.id('booking_reviewed'),
    pg_temp.id('ayse'), pg_temp.id('emre'), 5, null),
  (pg_temp.id('review_removed'), pg_temp.id('booking_reviewed'),
    pg_temp.id('emre'), pg_temp.id('ayse'), 1, now());

insert into public.point_ledger (id, user_id, amount, balance_after, type)
values
  (pg_temp.id('ledger_ayse'), pg_temp.id('ayse'), 2, 100, 'game_reward'),
  (pg_temp.id('ledger_burak'), pg_temp.id('burak'), 2, 40, 'game_reward');

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.id('ayse'), pg_temp.id('deniz'));

insert into public.favorites (user_id, listing_id)
values (pg_temp.id('ceren'), pg_temp.id('ayse_active'));

insert into public.conversations (id, user_a_id, user_b_id)
select
  pg_temp.id(name),
  least(pg_temp.id(first_user), pg_temp.id(second_user)),
  greatest(pg_temp.id(first_user), pg_temp.id(second_user))
from (values
  ('conversation_open', 'ayse', 'burak'),
  ('conversation_blocked', 'ayse', 'deniz'),
  ('conversation_sena', 'burak', 'sena')
) as conversation (name, first_user, second_user);

insert into public.messages (id, conversation_id, sender_id, kind, body, booking_id)
values
  (pg_temp.id('message_text'), pg_temp.id('conversation_open'),
    pg_temp.id('ayse'), 'text', 'Merhaba', null),
  (pg_temp.id('message_system'), pg_temp.id('conversation_open'),
    null, 'system', 'İtiraz açıldı.', pg_temp.id('booking_disputed')),
  (pg_temp.id('message_blocked'), pg_temp.id('conversation_blocked'),
    pg_temp.id('deniz'), 'text', 'Merhaba', null),
  (pg_temp.id('message_sena'), pg_temp.id('conversation_sena'),
    pg_temp.id('burak'), 'text', 'Merhaba', null);

insert into public.notifications (id, user_id, type, payload)
values
  (pg_temp.id('notification_ayse'), pg_temp.id('ayse'), 'streak_bonus', '{}'),
  (pg_temp.id('notification_burak'), pg_temp.id('burak'), 'streak_bonus', '{}');

insert into public.reports (id, reporter_id, target_type, target_id, reason)
values
  (pg_temp.id('report_listing'), pg_temp.id('ceren'), 'listing', pg_temp.id('ayse_active'), 'spam'),
  (pg_temp.id('report_moderator'), pg_temp.id('ceren'), 'user', pg_temp.id('moderator'), 'abuse'),
  (pg_temp.id('report_admin'), pg_temp.id('ceren'), 'user', pg_temp.id('admin'), 'abuse');

-- Türkiye'de 20 Aralık 2026, 23.59.59.
create or replace function private.clock_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select '2026-12-20T20:59:59Z'::timestamptz;
$$;

insert into public.daily_puzzles (
  id, game_id, puzzle_date, external_id, difficulty, puzzle_data
)
select
  pg_temp.id(puzzle.name), game.id, puzzle.puzzle_date,
  'sudoku-daily-' || puzzle.puzzle_date, 'easy', '{"givens": []}'
from (values
  ('puzzle_today', date '2026-12-20'),
  ('puzzle_tomorrow', date '2026-12-21')
) as puzzle (name, puzzle_date)
join public.games as game on game.code = 'sudoku';

insert into private.puzzle_solutions (puzzle_id, solution)
values (pg_temp.id('puzzle_today'), '[]');

insert into public.game_plays (id, user_id, puzzle_id, result_snapshot)
values (pg_temp.id('play_ayse'), pg_temp.id('ayse'), pg_temp.id('puzzle_today'), '{}');


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

-- İstemci rollerinin yazma izinleri, "rol tablo izin" satırları hâlinde.
select is(
  (
    select string_agg(
      concat_ws(' ', grantee::regrole, tables.relname, privilege_type), E'\n'
      order by tables.relname, privilege_type
    )
    from pg_class as tables, aclexplode(tables.relacl)
    where tables.relnamespace = 'public'::regnamespace
      and tables.relkind = 'r'
      and grantee in (0, 'anon'::regrole, 'authenticated'::regrole)
      and privilege_type <> 'SELECT'
  ),
  concat_ws(E'\n',
    'authenticated blocks DELETE',
    'authenticated blocks INSERT',
    'authenticated favorites DELETE',
    'authenticated favorites INSERT'
  ),
  'Tablo düzeyindeki yazma izinleri yalnız engelleme ve favoridedir'
);

select is(
  (
    select string_agg(grants.line, E'\n' order by grants.line collate "C")
    from (
      select concat(
        grantee::regrole, ' ', tables.relname, ' ', privilege_type, ': ',
        string_agg(columns.attname, ', ' order by columns.attnum)
      ) as line
      from pg_class as tables
      join pg_attribute as columns on columns.attrelid = tables.oid,
        aclexplode(columns.attacl)
      where tables.relnamespace = 'public'::regnamespace
        and tables.relkind = 'r'
        and grantee in (0, 'anon'::regrole, 'authenticated'::regrole)
      group by grantee, tables.relname, privilege_type
    ) as grants
  ),
  concat_ws(E'\n',
    'authenticated listings INSERT: id, owner_id, type, category_id, title, description, price, capacity, delivery_mode, location_text',
    'authenticated listings UPDATE: category_id, title, description, price, capacity, delivery_mode, location_text',
    'authenticated messages INSERT: id, conversation_id, sender_id, kind, body',
    'authenticated notifications UPDATE: read_at',
    'authenticated profiles UPDATE: department_id, full_name, class_year, bio, avatar_url',
    'authenticated reports INSERT: reporter_id, target_type, target_id, reason, details',
    'authenticated reviews INSERT: booking_id, reviewer_id, reviewee_id, rating, comment'
  ),
  'İstemci öteki tablolarda yalnız sayılan sütunlara yazabilir'
);

select is_empty($$
  select role_name, tablename
  from unnest(array['anon', 'authenticated', 'service_role']) as role_name
  cross join pg_tables
  where schemaname = 'public'
    and not has_table_privilege(role_name, format('public.%I', tablename), 'select')
$$, 'Üç bağlantı rolünün de bütün public tablolarında okuma izni vardır');

select is_empty($$
  select tablename, privilege
  from pg_tables
  cross join unnest(array['insert', 'update', 'delete']) as privilege
  where schemaname = 'public'
    and tablename not in ('wallets', 'point_ledger', 'escrows')
    and not has_table_privilege('service_role', format('public.%I', tablename), privilege)
$$, 'service_role kredi tabloları dışındaki tablolara yazabilir');

select is_empty($$
  select role_name, table_name, privilege
  from unnest(array['anon', 'authenticated', 'service_role']) as role_name
  cross join unnest(array['public.wallets', 'public.point_ledger', 'public.escrows']) as table_name
  cross join unnest(array['insert', 'update', 'delete', 'truncate']) as privilege
  where has_table_privilege(role_name, table_name, privilege)
$$, 'Hiçbir bağlantı rolü kredi tablolarına yazamaz ve onları boşaltamaz');

select is_empty($$
  select tablename, policyname, roles
  from pg_policies
  where schemaname = 'public'
    and roles <> case
      when tablename in ('universities', 'departments') then '{anon,authenticated}'::name[]
      else '{authenticated}'::name[]
    end
$$, 'Üniversite ve bölüm listesi dışındaki politikalar yalnız oturumlu istemci içindir');

-- Politikaların ve sonraki migration'ların kullandığı fonksiyonlar.
create temporary table helpers (signature text, volatility "char");

insert into helpers values
  ('private.is_active(uuid)', 's'),
  ('private.has_role(text, uuid)', 's'),
  ('private.is_staff()', 's'),
  ('private.is_blocked_between(uuid, uuid)', 's'),
  ('private.is_party_to_listing(uuid)', 's'),
  ('private.can_see_booking(uuid)', 's'),
  ('private.is_participant(uuid)', 's'),
  ('private.is_conversation_closed(uuid)', 's'),
  ('private.report_subject(public.report_target, uuid)', 's'),
  ('private.can_see_listing(uuid)', 's'),
  ('private.turkey_today()', 's'),
  ('private.tr_lower(text)', 'i');

select is_empty($$
  select helpers.signature
  from helpers
  join pg_proc on pg_proc.oid = helpers.signature::regprocedure
  where not pg_proc.prosecdef
    or pg_proc.provolatile <> helpers.volatility
    or pg_proc.proconfig is distinct from array['search_path=""']
$$, 'Yardımcılar sahibinin yetkisiyle ve boş search_path ile çalışır');

select is_empty($$
  select signature
  from helpers
  where has_function_privilege('public', signature, 'execute')
    or not has_function_privilege('anon', signature, 'execute')
    or not has_function_privilege('authenticated', signature, 'execute')
$$, 'Yardımcıları yalnız adı verilen roller çalıştırır');


-- ---------------------------------------------------------------------------
-- Oturumsuz okuma
-- ---------------------------------------------------------------------------

-- Çağıranın en az bir satırını görebildiği tablolar.
create function pg_temp.tables_with_rows()
returns text
language plpgsql
as $$
declare
  v_table text;
  v_found boolean;
  v_tables text[] := '{}';
begin
  for v_table in
    select tablename from pg_tables
    where schemaname = 'public'
    order by tablename collate "C"
  loop
    execute format('select exists (select 1 from public.%I)', v_table) into v_found;
    if v_found then
      v_tables := v_tables || v_table;
    end if;
  end loop;

  return array_to_string(v_tables, ', ');
end;
$$;

select is(
  pg_temp.tables_with_rows(),
  (
    select string_agg(tablename, ', ' order by tablename collate "C")
    from pg_tables where schemaname = 'public'
  ),
  'Her tabloda en az bir test satırı vardır'
);

select tests.login_anon();

select is(
  pg_temp.tables_with_rows(), 'departments, universities',
  '[T24, T25] Oturumsuz istek yalnız üniversite ve bölüm listesini okur'
);

select pg_temp.no_permission(
  format('insert into public.favorites values (%L, %L)', pg_temp.id('ceren'), pg_temp.id('ayse_other')),
  'favorites', 'Oturumsuz istek yazamaz'
);


-- ---------------------------------------------------------------------------
-- Ortak listeler ve profiller
-- ---------------------------------------------------------------------------

-- Ortak listelerin çağırana görünen satır sayıları.
create function pg_temp.list_sizes()
returns text
language sql
as $$
  select concat_ws(', ',
    'universities ' || (select count(*) from public.universities),
    'departments ' || (select count(*) from public.departments),
    'categories ' || (select count(*) from public.categories),
    'games ' || (select count(*) from public.games),
    'roles ' || (select count(*) from public.roles),
    'economy_settings ' || (select count(*) from public.economy_settings)
  );
$$;

select tests.logout();

create temporary table full_lists as select pg_temp.list_sizes() as sizes;

grant select on full_lists to public;

select tests.login(pg_temp.id('ceren'));

select is(
  pg_temp.list_sizes(), (select sizes from full_lists),
  '[SEC-017, SEC-025] Öğrenci ortak listelerin ve ekonomi ayarlarının tamamını okur'
);

select is(
  pg_temp.visible('profiles'),
  'admin, ayse, burak, ceren, deniz, emre, moderator, sena',
  'Öğrenci bütün profilleri görür'
);

select is(
  pg_temp.affected_rows(format(
    'update public.profiles set full_name = ''Ceren Yeni'', bio = ''Merhaba'' where id = %L',
    pg_temp.id('ceren')
  )), 1, 'Öğrenci kendi profilini düzenler'
);

select is(
  pg_temp.affected_rows(format(
    'update public.profiles set full_name = ''Başkası'' where id = %L', pg_temp.id('burak')
  )), 0, 'Öğrenci başkasının profilini düzenleyemez'
);

select pg_temp.no_permission(
  format('update public.profiles set rating_avg = 5 where id = %L', pg_temp.id('ceren')),
  'profiles', '[T23] Öğrenci kendi puan ortalamasını değiştiremez'
);

select pg_temp.no_permission(
  format('update public.profiles set status = ''active'' where id = %L', pg_temp.id('ceren')),
  'profiles', 'Öğrenci hesap durumunu değiştiremez'
);

select tests.login(pg_temp.id('admin'));

select is(
  pg_temp.affected_rows(format(
    'update public.profiles set full_name = ''Başkası'' where id = %L', pg_temp.id('burak')
  )), 0, 'Admin başkasının profilini düzenleyemez'
);


-- ---------------------------------------------------------------------------
-- Roller
-- ---------------------------------------------------------------------------

-- Çağıranın rollerini görebildiği test kullanıcıları.
create function pg_temp.visible_role_owners()
returns text
language sql
as $$
  select string_agg(distinct ids.name, ', ' order by ids.name)
  from public.user_roles
  join ids on ids.id = user_roles.user_id;
$$;

select tests.login(pg_temp.id('ceren'));

select is(pg_temp.visible_role_owners(), 'ceren', '[T38] Öğrenci yalnız kendi rolünü okur');

select pg_temp.no_permission(
  format(
    'insert into public.user_roles (user_id, role_id) select %L, id from public.roles where code = ''admin''',
    pg_temp.id('ceren')
  ), 'user_roles', 'Öğrenci kendine rol veremez'
);

select tests.login(pg_temp.id('moderator'));

select is(
  pg_temp.visible_role_owners(),
  'admin, ayse, burak, ceren, deniz, emre, moderator, sena',
  'Moderatör bütün rolleri okur'
);

select tests.login(pg_temp.id('admin'));

select is(
  pg_temp.visible_role_owners(),
  'admin, ayse, burak, ceren, deniz, emre, moderator, sena',
  'Admin bütün rolleri okur'
);

select pg_temp.no_permission(
  format('delete from public.user_roles where user_id = %L', pg_temp.id('moderator')),
  'user_roles', 'Admin rolleri doğrudan tablodan değiştiremez'
);


-- ---------------------------------------------------------------------------
-- Bakiye ve defter: okuma
-- ---------------------------------------------------------------------------

-- Çağıranın görebildiği, bakiyesi belirlenmiş test cüzdanları.
create function pg_temp.visible_balances()
returns text
language sql
as $$
  select coalesce(
    string_agg(ids.name || ' ' || wallets.balance, ', ' order by ids.name), 'hiçbiri'
  )
  from public.wallets
  join ids on ids.id = wallets.user_id
  where ids.name in ('ayse', 'burak');
$$;

select tests.login(pg_temp.id('ayse'));
select is(pg_temp.visible_balances(), 'ayse 100', 'Öğrenci yalnız kendi bakiyesini okur');
select is(pg_temp.visible('point_ledger'), 'ledger_ayse', 'Öğrenci yalnız kendi defterini okur');

select tests.login(pg_temp.id('ceren'));
select is(pg_temp.visible_balances(), 'hiçbiri', '[T12] Öğrenci başkasının bakiyesini okuyamaz');
select is(pg_temp.visible('point_ledger'), 'hiçbiri', 'Öğrenci başkasının defterini okuyamaz');

select tests.login(pg_temp.id('moderator'));
select is(pg_temp.visible_balances(), 'hiçbiri', 'Moderatör başkasının bakiyesini okuyamaz');
select is(pg_temp.visible('point_ledger'), 'hiçbiri', 'Moderatör başkasının defterini okuyamaz');

select tests.login(pg_temp.id('admin'));
select is(pg_temp.visible_balances(), 'ayse 100, burak 40', 'Admin bütün bakiyeleri okur');
select is(
  pg_temp.visible('point_ledger'), 'ledger_ayse, ledger_burak', 'Admin bütün defterleri okur'
);


-- ---------------------------------------------------------------------------
-- Bakiye, defter ve emanet: yazma
-- ---------------------------------------------------------------------------

-- O anki rolün üç kredi tablosuna doğrudan yapabileceği bütün yazmaları dener.
create function pg_temp.cannot_write_credit(p_who text)
returns setof text
language plpgsql
as $$
declare
  v_table text;
  v_sql text;
begin
  for v_table, v_sql in
    values
      ('wallets', format('insert into public.wallets (user_id, balance) values (%L, 500)', pg_temp.id('nobody'))),
      ('wallets', format('update public.wallets set balance = 500 where user_id = %L', pg_temp.id('ayse'))),
      ('wallets', format('delete from public.wallets where user_id = %L', pg_temp.id('ayse'))),
      ('wallets', 'truncate public.wallets cascade'),
      ('point_ledger', format(
        'insert into public.point_ledger (user_id, amount, balance_after, type) values (%L, 5, 105, ''game_reward'')',
        pg_temp.id('ayse'))),
      ('point_ledger', format('update public.point_ledger set amount = 500 where id = %L', pg_temp.id('ledger_ayse'))),
      ('point_ledger', format('delete from public.point_ledger where id = %L', pg_temp.id('ledger_ayse'))),
      ('point_ledger', 'truncate public.point_ledger cascade'),
      ('escrows', format('insert into public.escrows (booking_id, amount) values (%L, 30)', pg_temp.id('nobody'))),
      ('escrows', format('update public.escrows set amount = 500 where id = %L', pg_temp.id('escrow_accepted'))),
      ('escrows', format('delete from public.escrows where id = %L', pg_temp.id('escrow_accepted'))),
      ('escrows', 'truncate public.escrows cascade')
  loop
    return next pg_temp.no_permission(
      v_sql, v_table,
      format('%s doğrudan yazamaz: %s %s', p_who, split_part(v_sql, ' ', 1), v_table)
    );
  end loop;
end;
$$;

select tests.login(pg_temp.id('ayse'));
select pg_temp.cannot_write_credit('[T3] Öğrenci');

select tests.login(pg_temp.id('moderator'));
select pg_temp.cannot_write_credit('Moderatör');

select tests.login(pg_temp.id('admin'));
select pg_temp.cannot_write_credit('[T10] Admin');

select tests.login_anon();
select pg_temp.cannot_write_credit('Oturumsuz istek');

select tests.logout();
set local role service_role;
select pg_temp.cannot_write_credit('service_role');

select is(
  pg_temp.visible('point_ledger'), 'ledger_ayse, ledger_burak', 'service_role defteri okur'
);

select tests.logout();

select results_eq($$
  select user_id, amount, balance_after, type::text
  from public.point_ledger where id = pg_temp.id('ledger_ayse')
$$, $$
  values (pg_temp.id('ayse'), 2, 100, 'game_reward')
$$, 'Denemelerden sonra defter satırı aynıdır');


-- ---------------------------------------------------------------------------
-- İlanlar: okuma
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.visible('listings'), 'ayse_active, ayse_other, deniz_active',
  'Öğrenci yalnız yayındaki ve sahibi askıda olmayan ilanları görür'
);

select tests.login(pg_temp.id('ayse'));
select is(
  pg_temp.visible('listings'),
  'ayse_active, ayse_other, ayse_paused, ayse_removed, burak_closed_offer',
  'İlan sahibi kendi ilanlarını her durumda, alıcısı olduğu işin ilanını kapalıyken de görür; engellediği kişinin ilanını görmez'
);

select tests.login(pg_temp.id('deniz'));
select is(
  pg_temp.visible('listings'), 'ayse_active, deniz_active',
  'Engellenen kullanıcı süren rezervasyonunun ilanını görür, sahibin öteki ilanını görmez'
);

select tests.login(pg_temp.id('emre'));
select is(
  pg_temp.visible('listings'),
  'ayse_active, ayse_other, burak_closed_request, deniz_active',
  'Satıcısı olunan işin ilanı kapalıyken de görünür'
);

select tests.login(pg_temp.id('sena'));
select is(
  pg_temp.visible('listings'), 'ayse_active, ayse_other, deniz_active, sena_active',
  'Sahibi, askıdayken de kendi ilanını görür'
);

select tests.login(pg_temp.id('moderator'));
select is(
  pg_temp.visible('listings'),
  'ayse_active, ayse_other, ayse_paused, ayse_removed, burak_closed_offer, burak_closed_request, deniz_active, sena_active',
  'Moderatör bütün ilanları görür'
);

select tests.login(pg_temp.id('admin'));
select is(
  pg_temp.visible('listings'),
  'ayse_active, ayse_other, ayse_paused, ayse_removed, burak_closed_offer, burak_closed_request, deniz_active, sena_active',
  'Admin bütün ilanları görür'
);

select tests.logout();

-- Fonksiyonun yanıtı ile tablodan okunan satırlar her kullanıcı için aynı mı?
create function pg_temp.rule_mismatches(p_table text, p_function text)
returns setof text
language plpgsql
as $$
declare
  v_user record;
  v_from_table text;
  v_from_function text;
begin
  for v_user in
    select ids.name, ids.id from ids join public.profiles on profiles.id = ids.id
  loop
    perform tests.login(v_user.id);
    v_from_table := pg_temp.visible(p_table);

    -- Yalnız rol değişir; oturumdaki kullanıcı aynı kalır.
    perform set_config('role', 'postgres', true);
    execute format(
      'select coalesce(string_agg(ids.name, '', '' order by ids.name collate "C"), ''hiçbiri'')
       from ids where %s(ids.id)', p_function
    ) into v_from_function;

    if v_from_table <> v_from_function then
      return next format('%s: %s / %s', v_user.name, v_from_table, v_from_function);
    end if;
  end loop;

  perform tests.logout();
end;
$$;

select is_empty(
  $$select pg_temp.rule_mismatches('listings', 'private.can_see_listing')$$,
  'can_see_listing, listings politikasıyla aynı yanıtı verir'
);

select is_empty(
  $$select pg_temp.rule_mismatches('bookings', 'private.can_see_booking')$$,
  'can_see_booking, bookings politikasıyla aynı yanıtı verir'
);

select is(
  private.can_see_listing(pg_temp.id('ayse_active')), false,
  'can_see_listing oturumsuz çağrıda ilan göstermez'
);


-- ---------------------------------------------------------------------------
-- İlanlar: yazma
-- ---------------------------------------------------------------------------

-- İlan ekleme isteği; istemci eklediği satırı geri ister.
create function pg_temp.insert_listing_sql(p_owner text)
returns text
language sql
as $$
  select format(
    'insert into public.listings (
       id, owner_id, type, category_id, title, description, price, capacity, delivery_mode
     )
     select gen_random_uuid(), %L, ''offer'', id, ''Deneme ilanı'',
       ''Deneme ilanının açıklaması.'', 10, 1, ''online''
     from public.categories limit 1
     returning id',
    pg_temp.id(p_owner)
  );
$$;

select tests.login(pg_temp.id('ayse'));

select is(
  pg_temp.affected_rows(pg_temp.insert_listing_sql('ayse')), 1, 'Öğrenci ilan ekler'
);

select pg_temp.policy_rejects(
  pg_temp.insert_listing_sql('burak'), 'listings', 'Öğrenci başkası adına ilan ekleyemez'
);

select is(
  pg_temp.affected_rows(format(
    'update public.listings set title = ''Yeni başlık'', price = 40 where id = %L',
    pg_temp.id('ayse_active')
  )), 1, '[T1] Öğrenci kendi ilanını düzenler'
);

select is(
  pg_temp.affected_rows(format(
    'update public.listings set title = ''Yeni başlık'' where id = %L', pg_temp.id('ayse_removed')
  )), 0, 'Kaldırılmış ilan düzenlenemez'
);

select pg_temp.no_permission(
  format('update public.listings set status = ''closed'' where id = %L', pg_temp.id('ayse_active')),
  'listings', 'Sahibi ilanın durumunu doğrudan değiştiremez'
);

select pg_temp.no_permission(
  format('update public.listings set type = ''request'' where id = %L', pg_temp.id('ayse_active')),
  'listings', 'Sahibi ilanın türünü değiştiremez'
);

select pg_temp.no_permission(
  format('delete from public.listings where id = %L', pg_temp.id('ayse_active')),
  'listings', 'İlan silinemez'
);

select tests.login(pg_temp.id('ceren'));

select is(
  pg_temp.affected_rows(format(
    'update public.listings set title = ''Yeni başlık'' where id = %L', pg_temp.id('ayse_active')
  )), 0, '[T2] Öğrenci başkasının ilanını düzenleyemez'
);

select tests.login(pg_temp.id('admin'));

select is(
  pg_temp.affected_rows(format(
    'update public.listings set title = ''Yeni başlık'' where id = %L', pg_temp.id('ayse_active')
  )), 0, '[T39] Admin başkasının ilanını düzenleyemez'
);


-- ---------------------------------------------------------------------------
-- Rezervasyonlar ve emanetler
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('ayse'));
select is(
  pg_temp.visible('bookings'),
  'booking_accepted, booking_completed, booking_disputed, booking_reviewed',
  'Öğrenci alıcısı ve satıcısı olduğu rezervasyonları okur'
);
select is(
  pg_temp.visible('escrows'),
  'escrow_accepted, escrow_completed, escrow_disputed, escrow_reviewed',
  'Öğrenci tarafı olduğu rezervasyonların emanetini okur'
);
select pg_temp.no_permission(
  format('update public.bookings set status = ''completed'' where id = %L', pg_temp.id('booking_accepted')),
  'bookings', 'Rezervasyonun durumu doğrudan değiştirilemez'
);

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.visible('bookings'), 'hiçbiri', '[T35] Öğrenci taraf olmadığı rezervasyonu okuyamaz'
);
select is(
  pg_temp.visible('escrows'), 'hiçbiri', '[T35] Öğrenci taraf olmadığı emaneti okuyamaz'
);

select tests.login(pg_temp.id('moderator'));
select is(
  pg_temp.visible('bookings'), 'booking_disputed',
  '[T36, T37] Moderatör taraf olmadığı rezervasyonlardan yalnız itirazlı olanı okur'
);
select is(
  pg_temp.visible('escrows'), 'escrow_disputed', 'Moderatör yalnız itirazlı emaneti okur'
);

select tests.login(pg_temp.id('admin'));
select is(
  pg_temp.visible('bookings'), 'booking_disputed',
  'Admin taraf olmadığı rezervasyonlardan yalnız itirazlı olanı okur'
);
select is(
  pg_temp.visible('escrows'), 'escrow_disputed', 'Admin yalnız itirazlı emaneti okur'
);


-- ---------------------------------------------------------------------------
-- Değerlendirmeler
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.visible('reviews'), 'review_kept', 'Öğrenci kaldırılmamış değerlendirmeleri okur'
);

select tests.login(pg_temp.id('emre'));
select is(
  pg_temp.visible('reviews'), 'review_kept, review_removed',
  'Yazan, kaldırılmış değerlendirmesini okumayı sürdürür'
);

select tests.login(pg_temp.id('moderator'));
select is(
  pg_temp.visible('reviews'), 'review_kept', 'Moderatör kaldırılmış değerlendirmeyi tablodan okuyamaz'
);

create function pg_temp.insert_review_sql(p_booking text, p_reviewer text, p_reviewee text)
returns text
language sql
as $$
  select format(
    'insert into public.reviews (booking_id, reviewer_id, reviewee_id, rating)
     values (%L, %L, %L, 5)',
    pg_temp.id(p_booking), pg_temp.id(p_reviewer), pg_temp.id(p_reviewee)
  );
$$;

select tests.login(pg_temp.id('ceren'));
select pg_temp.policy_rejects(
  pg_temp.insert_review_sql('booking_completed', 'ceren', 'ayse'),
  'reviews', '[SEC-020] Taraf olmayan değerlendirme yazamaz'
);

select tests.login(pg_temp.id('deniz'));
select pg_temp.policy_rejects(
  pg_temp.insert_review_sql('booking_accepted', 'deniz', 'ayse'),
  'reviews', '[SEC-020] Tamamlanmamış iş değerlendirilemez'
);

select tests.login(pg_temp.id('ayse'));
select pg_temp.policy_rejects(
  pg_temp.insert_review_sql('booking_completed', 'burak', 'ayse'),
  'reviews', 'Karşı taraf adına değerlendirme yazılamaz'
);
select pg_temp.policy_rejects(
  pg_temp.insert_review_sql('booking_completed', 'ayse', 'ceren'),
  'reviews', 'Satıcı işin tarafı olmayan birini değerlendiremez'
);
select lives_ok(
  pg_temp.insert_review_sql('booking_completed', 'ayse', 'burak'),
  'Satıcı alıcıyı değerlendirir'
);

select tests.login(pg_temp.id('burak'));
select pg_temp.policy_rejects(
  pg_temp.insert_review_sql('booking_completed', 'burak', 'ceren'),
  'reviews', 'Alıcı işin tarafı olmayan birini değerlendiremez'
);
select lives_ok(
  pg_temp.insert_review_sql('booking_completed', 'burak', 'ayse'),
  'Alıcı satıcıyı değerlendirir'
);
select pg_temp.no_permission(
  format('update public.reviews set rating = 1 where booking_id = %L', pg_temp.id('booking_completed')),
  'reviews', 'Yazılmış değerlendirme değiştirilemez'
);


-- ---------------------------------------------------------------------------
-- Oyunlar
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('ceren'));

select is(
  pg_temp.visible('daily_puzzles'), 'puzzle_today',
  'Yarının bulmacası Türkiye''de gece yarısından önce görünmez'
);

select is(
  (
    select string_agg(key, ', ' order by key collate "C")
    from public.daily_puzzles, jsonb_object_keys(to_jsonb(daily_puzzles) || puzzle_data) as key
    where daily_puzzles.id = pg_temp.id('puzzle_today')
  ),
  'created_at, difficulty, external_id, game_id, givens, id, puzzle_data, puzzle_date',
  '[FR-061 AC1] İstemcinin aldığı bulmaca verisinde çözüm yoktur'
);

select pg_temp.no_permission(
  format('delete from public.daily_puzzles where id = %L', pg_temp.id('puzzle_today')),
  'daily_puzzles', 'İstemci bulmaca tablosuna yazamaz'
);

select is(pg_temp.visible('game_plays'), 'hiçbiri', 'Öğrenci başkasının oyun kaydını okuyamaz');

select throws_ok(
  'select solution from private.puzzle_solutions', '42501',
  'permission denied for schema private', '[FR-061 AC2] Öğrenci çözümü okuyamaz'
);

select tests.login(pg_temp.id('moderator'));
select throws_ok(
  'select solution from private.puzzle_solutions', '42501',
  'permission denied for schema private', '[FR-061 AC2] Moderatör çözümü okuyamaz'
);

select tests.login(pg_temp.id('admin'));
select throws_ok(
  'select solution from private.puzzle_solutions', '42501',
  'permission denied for schema private', '[T11] Admin çözümü okuyamaz'
);

select tests.login_anon();
select throws_ok(
  'select solution from private.puzzle_solutions', '42501',
  'permission denied for schema private', '[FR-061 AC2] Oturumsuz istek çözümü okuyamaz'
);

select tests.login(pg_temp.id('ayse'));
select is(pg_temp.visible('game_plays'), 'play_ayse', 'Öğrenci kendi oyun kaydını okur');

-- Bir saniye sonra Türkiye'de 21 Aralık başlar.
select tests.logout();

create or replace function private.clock_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select '2026-12-20T21:00:00Z'::timestamptz;
$$;

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.visible('daily_puzzles'), 'puzzle_today, puzzle_tomorrow',
  'Bulmaca, günü Türkiye''de başlayınca görünür'
);


-- ---------------------------------------------------------------------------
-- Sohbet: okuma
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('ayse'));
select is(
  pg_temp.visible('conversations'), 'conversation_blocked, conversation_open',
  'Öğrenci katılımcısı olduğu sohbetleri görür'
);
select is(
  pg_temp.visible('messages'), 'message_blocked, message_system, message_text',
  'Öğrenci katılımcısı olduğu sohbetin mesajlarını okur; engel eski mesajları gizlemez'
);

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.visible('conversations'), 'hiçbiri', '[T4] Öğrenci katılımcısı olmadığı sohbeti göremez'
);
select is(
  pg_temp.visible('messages'), 'hiçbiri',
  '[T4] Öğrenci katılımcısı olmadığı sohbetin mesajlarını okuyamaz'
);

select tests.login(pg_temp.id('moderator'));
select is(
  pg_temp.visible('conversations'), 'hiçbiri', '[T7] Moderatör katılımcısı olmadığı sohbeti göremez'
);
select is(
  pg_temp.visible('messages'), 'hiçbiri',
  '[T7] Moderatör katılımcısı olmadığı sohbetin mesajlarını tablodan okuyamaz'
);

select tests.login(pg_temp.id('admin'));
select is(
  pg_temp.visible('messages'), 'hiçbiri',
  'Admin katılımcısı olmadığı sohbetin mesajlarını tablodan okuyamaz'
);

select tests.login(pg_temp.id('sena'));
select is(
  pg_temp.visible('messages'), 'hiçbiri', 'Askıdaki kullanıcı kendi sohbetinin mesajlarını okuyamaz'
);

select tests.login(pg_temp.id('burak'));
select is(
  pg_temp.visible('conversations'), 'conversation_open, conversation_sena',
  'Sohbeti iki katılımcısı da görür'
);
select is(
  pg_temp.visible('messages'), 'message_sena, message_system, message_text',
  'Askıdaki kullanıcının karşı tarafı mesajları okumayı sürdürür'
);


-- ---------------------------------------------------------------------------
-- Sohbet: yazma
-- ---------------------------------------------------------------------------

-- Satır geri istenmez: istenirse reddi okuma politikası da verebilir ve yazma
-- politikası sınanmamış olur.
create function pg_temp.insert_message_sql(
  p_conversation text, p_sender text, p_kind text default 'text'
)
returns text
language sql
as $$
  select format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body)
     values (gen_random_uuid(), %L, %L, %L, ''Selam'')',
    pg_temp.id(p_conversation), pg_temp.id(p_sender), p_kind
  );
$$;

select tests.login(pg_temp.id('ayse'));
select is(
  pg_temp.affected_rows(
    pg_temp.insert_message_sql('conversation_open', 'ayse') || ' returning id'
  ), 1, 'Katılımcı mesaj yazar ve yazdığını geri okur'
);
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_open', 'burak'),
  'messages', 'Başkası adına mesaj yazılamaz'
);
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_open', 'ayse', 'system'),
  'messages', 'İstemci sistem mesajı yazamaz'
);
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_blocked', 'ayse'),
  'messages', 'Engelleyen, kapalı sohbete yazamaz'
);
select pg_temp.no_permission(
  format('update public.messages set body = ''Değişti'' where id = %L', pg_temp.id('message_text')),
  'messages', 'Yazılmış mesaj değiştirilemez'
);

select tests.login(pg_temp.id('deniz'));
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_blocked', 'deniz'),
  'messages', 'Engellenen, kapalı sohbete yazamaz'
);

select tests.login(pg_temp.id('ceren'));
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_open', 'ceren'),
  'messages', '[SEC-015] Katılımcı olmayan mesaj yazamaz'
);

select tests.login(pg_temp.id('sena'));
select pg_temp.policy_rejects(
  pg_temp.insert_message_sql('conversation_sena', 'sena'),
  'messages', 'Askıdaki kullanıcı mesaj yazamaz'
);


-- ---------------------------------------------------------------------------
-- Bildirimler
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.id('burak'));

select is(
  pg_temp.visible('notifications'), 'notification_burak',
  '[T26] Öğrenci başkasının bildirimini okuyamaz'
);
select is(
  pg_temp.affected_rows(format(
    'update public.notifications set read_at = now() where id = %L', pg_temp.id('notification_burak')
  )), 1, 'Öğrenci kendi bildirimini okundu işaretler'
);
select is(
  pg_temp.affected_rows(format(
    'update public.notifications set read_at = now() where id = %L', pg_temp.id('notification_ayse')
  )), 0, 'Öğrenci başkasının bildirimini okundu işaretleyemez'
);
select pg_temp.no_permission(
  format('update public.notifications set payload = ''{}'' where id = %L', pg_temp.id('notification_burak')),
  'notifications', 'Bildirimin içeriği değiştirilemez'
);
select pg_temp.no_permission(
  format(
    'insert into public.notifications (user_id, type, payload) values (%L, ''streak_bonus'', ''{}'')',
    pg_temp.id('burak')
  ), 'notifications', 'İstemci bildirim ekleyemez'
);


-- Koşulsuz güncelleme ve silme okuma politikasına takılmaz; başkasının satırını
-- yalnız yazma politikası korur.
update public.notifications set read_at = now();

select tests.logout();
select is(
  (select read_at from public.notifications where id = pg_temp.id('notification_ayse')),
  null, 'Koşulsuz güncelleme başkasının bildirimine dokunmaz'
);

select tests.login(pg_temp.id('admin'));
select is(
  pg_temp.visible('notifications'), 'hiçbiri', 'Admin başkasının bildirimini okuyamaz'
);


-- ---------------------------------------------------------------------------
-- Şikâyetler
-- ---------------------------------------------------------------------------

select tests.logout();

select is(
  array[
    private.report_subject('user', pg_temp.id('burak')),
    private.report_subject('listing', pg_temp.id('deniz_active')),
    private.report_subject('message', pg_temp.id('message_text')),
    private.report_subject('review', pg_temp.id('review_removed'))
  ],
  array[pg_temp.id('burak'), pg_temp.id('deniz'), pg_temp.id('ayse'), pg_temp.id('emre')],
  'report_subject içeriğin sahibini döner'
);

select is(
  coalesce(
    private.report_subject('message', pg_temp.id('message_system')),
    private.report_subject('user', pg_temp.id('nobody')),
    private.report_subject('listing', pg_temp.id('nobody')),
    private.report_subject('message', pg_temp.id('nobody')),
    private.report_subject('review', pg_temp.id('nobody'))
  ),
  null, 'report_subject sistem mesajında ve olmayan kayıtta null döner'
);

select tests.login(pg_temp.id('moderator'));
select is(
  pg_temp.visible('reports'), 'report_admin, report_listing',
  '[T32] Moderatör kendisi hakkındaki şikâyeti göremez, ötekileri görür'
);

select tests.login(pg_temp.id('admin'));
select is(
  pg_temp.visible('reports'), 'report_listing, report_moderator',
  '[SEC-029] Admin kendisi hakkındaki şikâyeti göremez, ötekileri görür'
);

select tests.login(pg_temp.id('ceren'));
select is(pg_temp.visible('reports'), 'hiçbiri', '[T33] Öğrenci kendi yazdığı şikâyeti okuyamaz');

create function pg_temp.insert_report_sql(p_reporter text, p_type text, p_target text)
returns text
language sql
as $$
  select format(
    'insert into public.reports (reporter_id, target_type, target_id, reason)
     values (%L, %L, %L, ''spam'')',
    pg_temp.id(p_reporter), p_type, pg_temp.id(p_target)
  );
$$;

select lives_ok(
  pg_temp.insert_report_sql('ceren', 'user', 'burak'), '[SEC-011] Öğrenci kullanıcı şikâyet eder'
);
select lives_ok(
  pg_temp.insert_report_sql('ceren', 'review', 'review_kept'), 'Öğrenci değerlendirme şikâyet eder'
);
select pg_temp.policy_rejects(
  pg_temp.insert_report_sql('burak', 'user', 'ayse'),
  'reports', 'Başkası adına şikâyet yazılamaz'
);
select pg_temp.policy_rejects(
  pg_temp.insert_report_sql('ceren', 'user', 'nobody'),
  'reports', 'Olmayan içerik şikâyet edilemez'
);
select pg_temp.policy_rejects(
  pg_temp.insert_report_sql('ceren', 'message', 'message_text'),
  'reports', 'Katılımcısı olunmayan sohbetin mesajı şikâyet edilemez'
);
select pg_temp.no_permission(
  format(
    'insert into public.reports (reporter_id, target_type, target_id, reason, status)
     values (%L, ''user'', %L, ''spam'', ''dismissed'')',
    pg_temp.id('ceren'), pg_temp.id('emre')
  ), 'reports', 'Şikâyetin durumu istemciden yazılamaz'
);

select tests.login(pg_temp.id('burak'));
select lives_ok(
  pg_temp.insert_report_sql('burak', 'message', 'message_text'), 'Katılımcı mesajı şikâyet eder'
);
select pg_temp.policy_rejects(
  pg_temp.insert_report_sql('burak', 'message', 'message_system'),
  'reports', 'Sistem mesajı şikâyet edilemez'
);


-- ---------------------------------------------------------------------------
-- Favoriler
-- ---------------------------------------------------------------------------

-- Çağıranın favorilerini görebildiği test kullanıcıları.
create function pg_temp.visible_favorite_owners()
returns text
language sql
as $$
  select coalesce(string_agg(distinct ids.name, ', '), 'hiçbiri')
  from public.favorites
  join ids on ids.id = favorites.user_id;
$$;

select is(pg_temp.visible_favorite_owners(), 'hiçbiri', '[T26] Öğrenci başkasının favorisini okuyamaz');

select is(
  pg_temp.affected_rows('delete from public.favorites'),
  0, 'Koşulsuz silme başkasının favorisine dokunmaz'
);
select lives_ok(
  format('insert into public.favorites (user_id, listing_id) values (%L, %L)',
    pg_temp.id('burak'), pg_temp.id('ayse_active')),
  'Öğrenci favori ekler'
);
select pg_temp.policy_rejects(
  format('insert into public.favorites (user_id, listing_id) values (%L, %L)',
    pg_temp.id('ceren'), pg_temp.id('ayse_other')),
  'favorites', 'Başkası adına favori eklenemez'
);
select is(pg_temp.visible_favorite_owners(), 'burak', 'Öğrenci kendi favorisini görür');

select tests.login(pg_temp.id('moderator'));
select is(pg_temp.visible_favorite_owners(), 'hiçbiri', 'Moderatör başkasının favorisini okuyamaz');

select tests.login(pg_temp.id('ceren'));
select is(
  pg_temp.affected_rows(format('delete from public.favorites where user_id = %L', pg_temp.id('ceren'))),
  1, 'Öğrenci kendi favorisini çıkarır'
);


-- ---------------------------------------------------------------------------
-- Engellemeler
-- ---------------------------------------------------------------------------

-- Çağıranın görebildiği engeller, "engelleyen > engellenen" biçiminde.
create function pg_temp.visible_blocks()
returns text
language sql
as $$
  select coalesce(string_agg(blocker.name || ' > ' || blocked.name, ', '), 'hiçbiri')
  from public.blocks
  join ids as blocker on blocker.id = blocks.blocker_id
  join ids as blocked on blocked.id = blocks.blocked_id;
$$;

select tests.login(pg_temp.id('deniz'));
select is(pg_temp.visible_blocks(), 'hiçbiri', 'Engellenen kişi engellendiğini tablodan okuyamaz');
select is(
  pg_temp.affected_rows('delete from public.blocks'),
  0, 'Engellenen kişi, koşulsuz silmeyle de engeli kaldıramaz'
);
select pg_temp.policy_rejects(
  format('insert into public.blocks (blocker_id, blocked_id) values (%L, %L)',
    pg_temp.id('ayse'), pg_temp.id('ceren')),
  'blocks', 'Başkası adına engel konamaz'
);

select tests.login(pg_temp.id('moderator'));
select is(pg_temp.visible_blocks(), 'hiçbiri', 'Moderatör başkasının engelini göremez');

select tests.login(pg_temp.id('ayse'));
select is(pg_temp.visible_blocks(), 'ayse > deniz', 'Engelleyen kendi engelini görür');
select is(
  pg_temp.affected_rows(format('delete from public.blocks where blocked_id = %L', pg_temp.id('deniz'))),
  1, 'Engelleyen engeli kaldırır'
);
select lives_ok(
  pg_temp.insert_message_sql('conversation_blocked', 'ayse'), 'Engel kalkınca sohbet yeniden açılır'
);
select is(
  pg_temp.visible('listings'),
  'ayse_active, ayse_other, ayse_paused, ayse_removed, burak_closed_offer, deniz_active',
  'Engel kalkınca ilan yeniden görünür'
);
select lives_ok(
  format('insert into public.blocks (blocker_id, blocked_id) values (%L, %L)',
    pg_temp.id('ayse'), pg_temp.id('deniz')),
  'Öğrenci engel koyar'
);


-- ---------------------------------------------------------------------------
-- Askı kontrolü
-- ---------------------------------------------------------------------------

select lives_ok(
  'select public.check_request()', '[SEC-101] check_request etkin kullanıcıyı geçirir'
);
select is(public.check_session(), true, '[SEC-101] check_session etkin hesapta true döner');

select tests.login(pg_temp.id('sena'));
select throws_ok(
  'select public.check_request()', 'P0001', 'account_suspended',
  '[SEC-101] check_request askıdaki kullanıcıyı reddeder'
);
select throws_ok(
  'select public.check_session()', 'P0001', 'account_suspended',
  '[SEC-101] check_session askıdaki hesabı reddeder'
);

select tests.login(pg_temp.id('nobody'));
select throws_ok(
  'select public.check_session()', 'P0001', 'forbidden',
  '[SEC-101] check_session profili olmayan hesabı reddeder'
);

select tests.login_anon();
select lives_ok(
  'select public.check_request()', '[SEC-101] check_request oturumsuz isteği geçirir'
);
select throws_ok(
  'select public.check_session()', '42501', 'permission denied for function check_session',
  '[SEC-101] check_session oturumsuz çağrılamaz'
);

select tests.logout();
set local role service_role;
select lives_ok(
  'select public.check_request()', '[SEC-101] check_request service_role isteğini geçirir'
);

select tests.logout();

select ok(
  (
    select 'pgrst.db_pre_request=public.check_request' = any (rolconfig)
    from pg_roles where rolname = 'authenticator'
  ),
  '[SEC-101] check_request her API isteğinden önce çalışacak biçimde ayarlıdır'
);

select is_empty($$
  select oid::regprocedure
  from pg_proc
  where oid in ('public.check_request()'::regprocedure, 'public.check_session()'::regprocedure)
    and (not prosecdef or proconfig is distinct from array['search_path=""'])
$$, 'Askı fonksiyonları sahibinin yetkisiyle ve boş search_path ile çalışır');

select ok(
  not has_function_privilege('public', 'public.check_session()', 'execute')
    and not has_function_privilege('service_role', 'public.check_session()', 'execute'),
  'check_session yalnız oturumlu istemciye açıktır'
);


-- ---------------------------------------------------------------------------
-- Türkçe küçük harf
-- ---------------------------------------------------------------------------

select is(
  private.tr_lower('İNGİLİZCE IŞIK'), 'ingilizce ışık', 'tr_lower Türkçe harfleri doğru küçültür'
);
select is(
  private.tr_lower('ÇĞIİÖŞÜ çğıiöşü'), 'çğıiöşü çğıiöşü', 'tr_lower bütün Türkçe harfleri tanır'
);


select * from finish();

rollback;
