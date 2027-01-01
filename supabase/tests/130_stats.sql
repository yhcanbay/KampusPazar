-- İstatistikler: sayıların kapsamı, kredi toplamları ve yalnız adminin okuması.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(16);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

create function pg_temp.person(p_name text)
returns uuid
language plpgsql
stable
as $$
declare
  v_id uuid;
begin
  select people.id into strict v_id from people where people.name = p_name;
  return v_id;
end;
$$;

create function pg_temp.ref(p_name text)
returns uuid
language plpgsql
stable
as $$
declare
  v_id uuid;
begin
  select refs.id into strict v_id from refs where refs.name = p_name;
  return v_id;
end;
$$;

-- Sorguyu bu kişinin oturumuyla çalıştırır, ilk değerini döner.
create function pg_temp.run(p_who text, p_sql text)
returns text
language plpgsql
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.person(p_who));
  execute p_sql into v_result;
  perform tests.logout();
  return v_result;
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

-- Her ölçümde okunan değerler. Testler önceki ölçümden farka bakar; böylece
-- veritabanında daha önce kayıt olması sonucu değiştirmez.
create temporary table readings (
  place integer generated always as identity,
  stats jsonb not null
);

create function pg_temp.read_stats()
returns void
language sql
as $$
  insert into readings (stats)
  values (pg_temp.run('ece', 'select public.get_admin_stats()')::jsonb);
$$;

-- Son iki ölçüm arasında değişen alanlar.
create function pg_temp.changes()
returns jsonb
language sql
as $$
  with latest as (
    select stats, lag(stats) over (order by place) as before, place from readings
  )
  select coalesce(jsonb_object_agg(field.key, field.value::bigint - (before ->> field.key)::bigint), '{}')
  from (select * from latest order by place desc limit 1) as last_one
  cross join jsonb_each_text(stats) as field
  where field.value <> before ->> field.key;
$$;

-- Ekranın gösterdiği fark.
create function pg_temp.difference()
returns bigint
language sql
as $$
  select (stats ->> 'circulating')::bigint + (stats ->> 'held')::bigint
    - ((stats ->> 'minted')::bigint - (stats ->> 'burned')::bigint)
  from readings
  order by place desc
  limit 1;
$$;

-- Elif, Selin'in yeni ilanına 30 krediyle başvurur; Selin kabul eder.
create function pg_temp.start_booking(p_name text)
returns void
language plpgsql
as $$
declare
  v_listing uuid := tests.create_listing(pg_temp.person('selin'), 'offer', 30, 1);
begin
  insert into refs values (p_name, pg_temp.run('elif', format(
    'select public.apply_booking(%L, 30, null)', v_listing
  ))::uuid);
  perform pg_temp.run('selin', format(
    'select public.accept_booking(%L)', pg_temp.ref(p_name)
  ));
end;
$$;

create function pg_temp.act(p_who text, p_function text, p_booking text)
returns void
language sql
as $$
  select pg_temp.run(
    p_who, format('select public.%I(%L)', p_function, pg_temp.ref(p_booking))
  );
$$;

insert into people values
  ('ece', tests.create_user(
    'p17.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
  ));

select pg_temp.read_stats();


-- ---------------------------------------------------------------------------
-- Sayılar
-- ---------------------------------------------------------------------------

select is(
  (select array_agg(key order by key) from readings, jsonb_object_keys(stats) as key),
  array[
    'active_listing_count', 'burned', 'circulating', 'completed_booking_count',
    'held', 'minted', 'open_report_count', 'user_count'
  ],
  '[FR-081] Yanıtta yalnız sekiz değer vardır'
);

insert into people values
  ('elif', tests.create_user('p17.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p17.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('burak', tests.create_user(
    'p17.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('onur', tests.create_user('p17.onur@ogr.ornekuni.edu.tr', 'Onur Tekin')),
  ('nil', tests.create_user('p17.nil@ogr.ornekuni.edu.tr', 'Nil Er'));

update auth.users set email_confirmed_at = null where id = pg_temp.person('nil');

insert into refs values
  ('yayinda', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('askida', tests.create_listing(pg_temp.person('onur'), 'offer', 30, 3)),
  ('duraklatilan', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('kapatilan', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('kaldirilan', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3));

update public.listings
set status = changed.status::public.listing_status
from (values
  ('duraklatilan', 'paused'), ('kapatilan', 'closed'), ('kaldirilan', 'removed')
) as changed (name, status)
where id = pg_temp.ref(changed.name);

update public.profiles set status = 'suspended' where id = pg_temp.person('onur');

insert into public.reports (reporter_id, target_type, target_id, reason)
select pg_temp.person(who), 'listing', pg_temp.ref(target), 'spam'
from (values
  ('elif', 'yayinda'), ('burak', 'yayinda'), ('elif', 'kaldirilan'),
  ('elif', 'kapatilan')
) as report (who, target);

update public.reports set status = 'resolved' where target_id = pg_temp.ref('kaldirilan');
update public.reports set status = 'dismissed' where target_id = pg_temp.ref('kapatilan');

select pg_temp.read_stats();

select is(
  (pg_temp.changes() ->> 'user_count')::integer, 5,
  '[FR-081] Kullanıcı sayısına doğrulanmamış ve askıdaki hesaplar da girer'
);
select is(
  (pg_temp.changes() ->> 'active_listing_count')::integer, 2,
  '[FR-081] Yalnız yayındaki ilanlar sayılır; askıdaki kişininki de girer'
);
select is(
  (pg_temp.changes() ->> 'open_report_count')::integer, 2,
  '[FR-081] Aynı ilanın iki açık şikâyeti ayrı, kapanmış şikâyet hiç sayılmaz'
);


-- ---------------------------------------------------------------------------
-- Krediler ve denetim eşitliği
-- ---------------------------------------------------------------------------

select pg_temp.run(who, 'select public.claim_signup_bonus()')
from (values ('elif'), ('selin')) as bonus (who);

select pg_temp.run('ece', format(
  'select public.admin_adjust_balance(%L, %L, ''Test'', gen_random_uuid())',
  pg_temp.person(who), amount
))
from (values ('elif', 200), ('selin', -15)) as adjustment (who, amount);

select pg_temp.read_stats();

select is(
  pg_temp.changes(), '{"circulating": 285, "minted": 300, "burned": 15}',
  '[FR-024] Bonus ve artı düzeltme üretilen, eksi düzeltme yakılan krediye girer'
);

select pg_temp.start_booking('tamamlanan');
select pg_temp.read_stats();

select is(
  pg_temp.changes(),
  '{"active_listing_count": 1, "circulating": -30, "held": 30}',
  '[FR-024] Kabul edilen işin kredisi dolaşandan emanete geçer'
);

select pg_temp.act('selin', 'mark_delivered', 'tamamlanan');
select pg_temp.act('elif', 'confirm_received', 'tamamlanan');
select pg_temp.read_stats();

select is(
  pg_temp.changes(),
  '{"completed_booking_count": 1, "circulating": 27, "held": -30, "burned": 3}',
  '[FR-081 AC1] 30 kredilik iş %10 kesintiyle tamamlanınca yakılan 3 artar'
);
select is(
  pg_temp.difference(), 0::bigint, '[FR-081 AC1] Tamamlanan işten sonra fark 0''dır'
);

-- Biri taraflarca iptal edilir, ikisi itirazla biter, biri sürer.
select pg_temp.start_booking(name)
from (values ('iptal'), ('iade'), ('aktarma'), ('suren')) as booking (name);

select pg_temp.act('selin', 'cancel_booking', 'iptal');

select pg_temp.act('selin', 'mark_delivered', name)
from (values ('iade'), ('aktarma')) as booking (name);

select pg_temp.run('elif', format(
  'select public.open_dispute(%L, ''Anlaştığımız konu işlenmedi.'')', pg_temp.ref(name)
))
from (values ('iade'), ('aktarma')) as booking (name);

select pg_temp.run('burak', format(
  'select public.resolve_dispute(%L, %L, ''Test'')', pg_temp.ref(name), outcome
))
from (values ('iade', 'refunded'), ('aktarma', 'completed')) as decision (name, outcome);

select pg_temp.read_stats();

select is(
  pg_temp.changes(),
  '{"active_listing_count": 4, "completed_booking_count": 1, "circulating": -33, "held": 30, "burned": 3}',
  '[FR-024] İptal ve iade krediyi geri verir, itirazda aktarma kesinti yakar'
);
select is(
  pg_temp.difference(), 0::bigint,
  '[FR-024] Bonus, tamamlanan, iade edilen ve itirazlı işlerden sonra fark 0''dır'
);

-- Deftere yazılmadan değişen bakiye farkta görünür.
update public.wallets set balance = balance + 12 where user_id = pg_temp.person('elif');
select pg_temp.read_stats();

select is(
  pg_temp.difference(), 12::bigint, '[FR-024] Defterde olmayan 12 kredi fark olarak çıkar'
);


-- ---------------------------------------------------------------------------
-- Yetki
-- ---------------------------------------------------------------------------

select throws_ok(
  format($$select pg_temp.run(%L, 'select public.get_admin_stats()')$$, who),
  'P0001', 'forbidden', name
)
from (values
  ('burak', '[FR-081 AC2] [T27] Moderatör istatistikleri okuyamaz'),
  ('elif', '[FR-081 AC2] [SEC-026] Öğrenci istatistikleri okuyamaz')
) as caller (who, name);

select tests.login_anon();
select throws_ok(
  'select public.get_admin_stats()', '42501', null,
  '[SEC-026] Oturumsuz istek istatistikleri okuyamaz'
);
select tests.logout();

select ok(
  (
    select prosecdef and provolatile = 's' and proconfig = array['search_path=""']
    from pg_proc
    where oid = 'public.get_admin_stats()'::regprocedure
  ),
  'Fonksiyon sahibinin yetkisiyle, boş search_path ile ve yalnız okuyarak çalışır'
);

select is_empty($$
  select role_name
  from unnest(array['public', 'anon', 'authenticated', 'service_role']) as role_name
  where has_function_privilege(role_name, 'public.get_admin_stats()', 'execute')
    <> (role_name = 'authenticated')
$$, '[SEC-026] Fonksiyon yalnız oturumlu istemciye açıktır');

select * from finish();

rollback;
