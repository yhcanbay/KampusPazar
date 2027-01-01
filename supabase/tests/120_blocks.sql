-- Engelleme: engelin süren işe, ilanlara ve sohbete etkisi; engeli koyma,
-- kaldırma ve listeleme.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(37);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan, rezervasyon ve sohbetin testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

-- Alıcı Elif, satıcı Selin; Kerem'in onlarla işi yoktur.
insert into people values
  ('elif', tests.create_user('p16.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p16.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p16.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p16.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  ));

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

-- Aşağıdaki üç işlem, istemcinin gönderdiği sorgulardır.
create function pg_temp.block(p_who text, p_whom text)
returns text
language sql
as $$
  select pg_temp.run(p_who, format(
    'insert into public.blocks (blocker_id, blocked_id) values (%L, %L)
     returning ''ok''',
    pg_temp.person(p_who), pg_temp.person(p_whom)
  ));
$$;

-- Silinen satır sayısı.
create function pg_temp.unblock(p_who text, p_blocker text, p_blocked text)
returns text
language sql
as $$
  select pg_temp.run(p_who, format(
    'with gone as (
       delete from public.blocks
       where blocker_id = %L and blocked_id = %L
       returning 1
     )
     select count(*) from gone',
    pg_temp.person(p_blocker), pg_temp.person(p_blocked)
  ));
$$;

create function pg_temp.send(p_who text, p_body text)
returns text
language sql
as $$
  select pg_temp.run(p_who, format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body)
     values (%L, %L, %L, ''text'', %L) returning body',
    gen_random_uuid(), pg_temp.ref('sohbet'), pg_temp.person(p_who), p_body
  ));
$$;

-- Kişinin İlanlar listesinde gördüğü test ilanları.
create function pg_temp.listed(p_who text)
returns text
language sql
as $$
  select pg_temp.run(p_who, $sql$
    select coalesce(string_agg(refs.name, ' ' order by refs.name), 'hiçbiri')
    from public.get_listed_listings() as listing
    join refs on refs.id = listing.id
  $sql$);
$$;

-- Kişi ilanı kimliğiyle açabiliyor mu?
create function pg_temp.opens(p_who text, p_listing text)
returns text
language sql
as $$
  select pg_temp.run(p_who, format(
    'select count(*) from public.listings where id = %L', pg_temp.ref(p_listing)
  ));
$$;

create function pg_temp.status(p_booking text)
returns text
language sql
as $$
  select status::text from public.bookings where id = pg_temp.ref(p_booking);
$$;


-- ---------------------------------------------------------------------------
-- Selin'in iki ilanı, Elif'in bir ilanı ve kabul edilmiş bir iş
-- ---------------------------------------------------------------------------

insert into refs values
  ('selin_is', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('selin_bos', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('elif_ilan', tests.create_listing(pg_temp.person('elif'), 'offer', 20, 1));

select tests.set_balance(pg_temp.person('elif'), 100);

insert into refs values ('is', pg_temp.run('elif', format(
  'select public.apply_booking(%L, 30, null)', pg_temp.ref('selin_is')
))::uuid);

select pg_temp.run('selin', format(
  'select public.accept_booking(%L)', pg_temp.ref('is')
));

insert into refs
select 'sohbet', id from public.conversations
where pg_temp.person('elif') in (user_a_id, user_b_id)
  and pg_temp.person('selin') in (user_a_id, user_b_id);

select is(pg_temp.status('is'), 'accepted', 'Engellemeden önce iş kabul edilmiştir');
select is(
  pg_temp.listed('elif'), 'elif_ilan selin_bos selin_is',
  'Engellemeden önce Elif bütün ilanları görür'
);
select is(pg_temp.send('elif', 'Merhaba'), 'Merhaba', 'Engellemeden önce Elif yazar');


-- ---------------------------------------------------------------------------
-- Engeli koyma
-- ---------------------------------------------------------------------------

select throws_ok(
  $$select pg_temp.block('selin', 'selin')$$,
  '23514', null, '[FR-072 AC2] Kullanıcı kendisini engelleyemez'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'insert into public.blocks (blocker_id, blocked_id) values (%L, %L)',
    pg_temp.person('selin'), pg_temp.person('kerem')
  ))$$,
  '42501', null, '[SEC-023] Başkasının adına engel konamaz'
);
select is(pg_temp.block('selin', 'elif'), 'ok', 'Selin Elif''i engeller');
select throws_ok(
  $$select pg_temp.block('selin', 'elif')$$,
  '23505', null, 'Yinelenen engel benzersizlik hatası verir; istemci başarı sayar'
);


-- ---------------------------------------------------------------------------
-- İlanlar
-- ---------------------------------------------------------------------------

select is(
  pg_temp.listed('elif'), 'elif_ilan',
  '[FR-033 AC2] Engelleyenin ilanları engellenene listelenmez'
);
select is(
  pg_temp.listed('selin'), 'selin_bos selin_is',
  '[FR-033 AC2] Engellenenin ilanları engelleyene listelenmez'
);
select is(
  pg_temp.listed('kerem'), 'elif_ilan selin_bos selin_is',
  '[FR-033] Engelleme üçüncü kişiyi etkilemez'
);
select is(
  pg_temp.opens('elif', 'selin_is'), '1',
  '[FR-033 AC3] Engellenen, süren işinin ilanını açar'
);
select is(
  pg_temp.opens('elif', 'selin_bos'), '0',
  '[FR-033] Engellenen, işi olmayan ilanı kimliğiyle de açamaz'
);
select is(
  pg_temp.opens('selin', 'elif_ilan'), '0',
  '[FR-033] Engelleyen de engellediğinin ilanını açamaz'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.apply_booking(%L, 30, null)', pg_temp.ref('selin_bos')
  ))$$,
  'P0001', 'state_changed', '[FR-072] Engellenen, engelleyenin ilanına başvuramaz'
);
select throws_ok(
  $$select pg_temp.run('selin', format(
    'select public.apply_booking(%L, 20, null)', pg_temp.ref('elif_ilan')
  ))$$,
  'P0001', 'state_changed', '[FR-033] Engelleyen, engellediğinin ilanına başvuramaz'
);


-- ---------------------------------------------------------------------------
-- Sohbet
-- ---------------------------------------------------------------------------

select throws_ok(
  $$select pg_temp.send('elif', 'Orada mısın?')$$,
  '42501', null, '[FR-052 AC2] Engellenen yazamaz'
);
select throws_ok(
  $$select pg_temp.send('selin', 'Merhaba')$$,
  '42501', null, '[FR-052 AC2] Engelleyen yazamaz'
);
select is(
  pg_temp.run(name, format(
    'select count(*) from public.messages
     where conversation_id = %L and body = ''Merhaba''', pg_temp.ref('sohbet')
  )),
  '1', '[FR-052 AC2] Eski mesajı okur: ' || name
)
from (values ('elif'), ('selin')) as reader (name);


-- ---------------------------------------------------------------------------
-- Süren iş
-- ---------------------------------------------------------------------------

select lives_ok(
  $$select pg_temp.run('selin', format(
    'select public.mark_delivered(%L)', pg_temp.ref('is')
  ))$$,
  '[FR-072 AC1] Engelleme sürerken iş teslim edilir'
);
select lives_ok(
  $$select pg_temp.run('elif', format(
    'select public.confirm_received(%L)', pg_temp.ref('is')
  ))$$,
  '[FR-072 AC1] Engelleme sürerken teslim onaylanır'
);
select is(
  pg_temp.status('is'), 'completed', '[FR-072 AC1] İş engellemeye rağmen tamamlanır'
);
select is(
  (select balance from public.wallets where user_id = pg_temp.person('elif')),
  70, '[FR-072 AC1] Kredi alıcıdan bir kez çıkar'
);


-- ---------------------------------------------------------------------------
-- Engeli görme ve kaldırma
-- ---------------------------------------------------------------------------

select is(
  pg_temp.run(name, 'select count(*) from public.blocks'), expected,
  '[SEC-023] Engel listesi yalnız koyanındır: ' || name
)
from (values ('selin', '1'), ('elif', '0'), ('burak', '0')) as viewer (name, expected);

-- Engellenenler ekranının sorgusu kişinin adını ve bölümünü de okur.
select is(
  pg_temp.run('selin', $$
    select profile.full_name || ' ' || (department.name is not null)
    from public.blocks as block
    join public.profiles as profile on profile.id = block.blocked_id
    join public.departments as department on department.id = profile.department_id
  $$),
  'Elif Aydın true', 'Engelleyen, engellediğinin adını ve bölümünü okur'
);

select is(
  pg_temp.unblock('elif', 'selin', 'elif'), '0',
  '[FR-072 AC3] Engellenen engeli kaldıramaz'
);
select throws_ok(
  $$select pg_temp.send('elif', 'Orada mısın?')$$,
  '42501', null, '[FR-072 AC3] Reddedilen denemeden sonra sohbet kapalı kalır'
);

select is(pg_temp.block('elif', 'selin'), 'ok', 'Elif de Selin''i engeller');
select is(
  pg_temp.unblock('selin', 'selin', 'elif'), '1', 'Selin kendi engelini kaldırır'
);
select throws_ok(
  $$select pg_temp.send('selin', 'Merhaba')$$,
  '42501', null, 'İki engelden biri kalkınca sohbet kapalı kalır'
);
select is(
  pg_temp.unblock('elif', 'elif', 'selin') || pg_temp.unblock('elif', 'elif', 'selin'),
  '10', 'İkinci kaldırma hata vermez, satır silmez'
);

select is(
  pg_temp.send('elif', 'Engel kalktı') || ', ' || pg_temp.send('selin', 'Gördüm'),
  'Engel kalktı, Gördüm', '[FR-072 AC3] Engeller kalkınca iki taraf da yazar'
);
select is(
  pg_temp.listed('elif') || ' | ' || pg_temp.listed('selin'),
  'elif_ilan selin_bos selin_is | elif_ilan selin_bos selin_is',
  '[FR-072] Engeller kalkınca ilanlar yeniden görünür'
);

select is(pg_temp.block('selin', 'elif'), 'ok', 'Kaldırılan engel yeniden konabilir');
select tests.login_anon();
select is_empty(
  'select * from public.blocks', '[SEC-023] Oturumsuz istek engelleri okuyamaz'
);
select tests.logout();

select * from finish();

rollback;
