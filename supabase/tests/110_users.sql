-- Kullanıcı arama, moderatör rolü ve adminin kredi düzeltmesi.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(62);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

insert into people values
  ('elif', tests.create_user('p15.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p15.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p15.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p15.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('mert', tests.create_user(
    'p15.mert@ogr.ornekuni.edu.tr', 'Mert Aksoy', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p15.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
  )),
  ('nil', tests.create_user(
    'p15.nil@ogr.ornekuni.edu.tr', 'Nil Er', '{student,admin}'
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
end;
$$;

-- Çağrı bu kodla reddedilir.
create function pg_temp.rejected(
  p_who text,
  p_sql text,
  p_code text,
  p_description text
)
returns text
language plpgsql
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.person(p_who));
  v_result := throws_ok(p_sql, 'P0001', p_code, p_description);
  perform tests.logout();
  return v_result;
end;
$$;

-- Aramada gelen adlar, geldikleri sırayla.
create function pg_temp.found(
  p_who text,
  p_query text default '',
  p_filter text default 'all',
  p_page integer default 0
)
returns text
language plpgsql
as $$
begin
  return pg_temp.run(p_who, format(
    $sql$
      select coalesce(string_agg(full_name, ', ' order by place), '')
      from public.search_users(%L, %L, %L)
        with ordinality as found (
          id, full_name, department_name, class_year, university_name,
          avatar_url, suspended, roles, email, balance, place
        )
    $sql$,
    p_query, p_filter, p_page
  ));
end;
$$;

create function pg_temp.roles(p_name text)
returns text
language sql
stable
security definer
as $$
  select string_agg(role.code, ',' order by role.code)
  from public.user_roles as user_role
  join public.roles as role on role.id = user_role.role_id
  where user_role.user_id = pg_temp.person(p_name);
$$;

create function pg_temp.set_moderator(p_who text, p_target text, p_value boolean)
returns text
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.set_moderator_role(%L, %L)', pg_temp.person(p_target), p_value
  ));
$$;


-- ---------------------------------------------------------------------------
-- Aramanın kapsamı
-- ---------------------------------------------------------------------------

select is(
  pg_temp.found('ece'),
  'Burak Şen, Ece Yıldız, Elif Aydın, Kerem Tunç, Mert Aksoy, Nil Er, Selin Koç',
  '[SEC-028] Admin bütün kullanıcıları ada göre sıralı görür'
);

select is(
  pg_temp.found('burak'), 'Elif Aydın, Kerem Tunç, Selin Koç',
  '[T29, FR-074 AC7] Moderatöre moderatör ve admin hesapları gelmez'
);

select pg_temp.rejected(
  'elif', $$select public.search_users('', 'all', 0)$$,
  'forbidden', '[T30] Öğrenci kullanıcı arayamaz'
);

select is(
  pg_temp.run('ece', $$
    select to_jsonb(found) - 'id' - 'department_name' - 'university_name'
    from public.search_users('burak', 'all', 0) as found
  $$)::jsonb,
  jsonb_build_object(
    'full_name', 'Burak Şen', 'class_year', 1, 'avatar_url', null,
    'suspended', false, 'roles', array['moderator', 'student'],
    'email', 'p15.burak@ogr.ornekuni.edu.tr', 'balance', 0
  ),
  'Admin e-postayı, rolleri ve bakiyeyi görür'
);

select results_eq($$
  select
    (pg_temp.run('ece', $sql$
      select id from public.search_users('burak', 'all', 0)
    $sql$))::uuid,
    pg_temp.run('ece', $sql$
      select department_name || ' / ' || university_name
      from public.search_users('burak', 'all', 0)
    $sql$)
$$, $$
  select profile.id, department.name || ' / ' || university.name
  from public.profiles as profile
  join public.departments as department on department.id = profile.department_id
  join public.universities as university on university.id = profile.university_id
  where profile.id = pg_temp.person('burak')
$$, 'Satırda kullanıcının kimliği, bölümü ve üniversitesi bulunur');

select is(
  pg_temp.run('burak', $$
    select jsonb_build_object('email', email, 'balance', balance, 'roles', roles)
    from public.search_users('elif', 'all', 0)
  $$)::jsonb,
  '{"email": null, "balance": null, "roles": ["student"]}'::jsonb,
  '[FR-080 AC4] Moderatöre e-posta ve bakiye dönmez'
);


-- ---------------------------------------------------------------------------
-- Arama metni
-- ---------------------------------------------------------------------------

select is(
  pg_temp.found('burak', 'p15.elif@ogr.ornekuni.edu.tr'), '',
  '[T31, FR-080 AC4] Moderatörün e-postayla araması sonuç getirmez'
);
select is(
  pg_temp.found('ece', 'p15.elif@ogr.ornekuni.edu.tr'), 'Elif Aydın',
  '[FR-080] Admin e-postayla arar'
);
select is(
  pg_temp.found('ece', 'P15.ELIF@OGR'), 'Elif Aydın',
  'E-postada büyük ve küçük harf ayrılmaz'
);
select is(
  pg_temp.found('burak', 'KOÇ'), 'Selin Koç',
  '[FR-080] Adda büyük ve küçük harf ayrılmaz'
);
select is(
  pg_temp.found('burak', 'SELİN'), 'Selin Koç', 'Büyük "İ", "i" ile eşleşir'
);
select is(
  pg_temp.found('burak', 'AYDIN'), 'Elif Aydın', 'Büyük "I", "ı" ile eşleşir'
);
select is(
  pg_temp.found('burak', 'if ay'), 'Elif Aydın', 'Arama adın ortasında da bulur'
);
select is(
  pg_temp.found('burak', '  koç  '), 'Selin Koç', 'Aramanın kenar boşlukları atılır'
);
select is(
  pg_temp.found('burak', '   '), 'Elif Aydın, Kerem Tunç, Selin Koç',
  'Yalnız boşluktan oluşan arama boş aramadır'
);
select is(
  pg_temp.found('ece', '%r%') || pg_temp.found('ece', '__'), '',
  'Yüzde ve alt çizgi sıradan karakterdir'
);
select is(pg_temp.found('ece', 'zz'), '', 'Uyan kullanıcı yoksa boş sonuç döner');

select pg_temp.rejected(
  'ece', $$select public.search_users('e', 'all', 0)$$,
  'invalid_input', '[FR-080] Tek harfle arama yapılmaz'
);
select pg_temp.rejected(
  'ece', $$select public.search_users(' ş ', 'all', 0)$$,
  'invalid_input', 'Kenar boşlukları harf sayılmaz'
);


-- ---------------------------------------------------------------------------
-- Süzgeçler
-- ---------------------------------------------------------------------------

update public.profiles
set status = 'suspended'
where id in (pg_temp.person('kerem'), pg_temp.person('mert'));

select is(
  pg_temp.found('ece', '', 'moderators'), 'Burak Şen, Mert Aksoy',
  '[FR-080] Admin yalnız moderatörleri listeler'
);
select is(
  pg_temp.found('ece', '', 'suspended'), 'Kerem Tunç, Mert Aksoy',
  '[FR-080] Admin yalnız askıdakileri listeler'
);
select is(
  pg_temp.found('burak', '', 'suspended'), 'Kerem Tunç',
  '[FR-080] Moderatör yalnız askıdaki öğrencileri listeler'
);
select is(
  pg_temp.found('ece', 'mert', 'suspended'), 'Mert Aksoy',
  'Arama ve süzgeç birlikte uygulanır'
);
select is(
  pg_temp.found('ece', 'burak', 'suspended'), '',
  'Süzgece uymayan kullanıcı aramayla da gelmez'
);
select is(
  pg_temp.run('ece', $$
    select string_agg(full_name, ', ' order by full_name)
    from public.search_users('', 'all', 0)
    where suspended
  $$),
  'Kerem Tunç, Mert Aksoy', 'Satırda hesabın askıda olduğu yazar'
);

select pg_temp.rejected(
  'burak', $$select public.search_users('', 'moderators', 0)$$,
  'invalid_input', '[SEC-028] Moderatör, moderatörleri listeleyemez'
);

select pg_temp.rejected('ece', sql, 'invalid_input', description)
from (values
  ($$select public.search_users('', 'admins', 0)$$, 'Bilinmeyen süzgeç reddedilir'),
  ($$select public.search_users('', null, 0)$$, 'Boş süzgeç reddedilir'),
  ($$select public.search_users(null, 'all', 0)$$, 'Değeri olmayan arama reddedilir'),
  ($$select public.search_users('', 'all', -1)$$, 'Eksi sayfa reddedilir'),
  ($$select public.search_users('', 'all', null)$$, 'Boş sayfa reddedilir')
) as cases (sql, description);

update public.profiles
set status = 'active'
where id in (pg_temp.person('kerem'), pg_temp.person('mert'));


-- ---------------------------------------------------------------------------
-- Moderatör rolü
-- ---------------------------------------------------------------------------

insert into public.reports (reporter_id, target_type, target_id, reason)
values
  (pg_temp.person('selin'), 'user', pg_temp.person('kerem'), 'spam'),
  (pg_temp.person('elif'), 'user', pg_temp.person('kerem'), 'spam');

-- Kerem hakkındaki ilk açık şikâyeti kapatır.
create function pg_temp.dismiss_report()
returns text
language sql
stable
security definer
as $$
  select format('select public.resolve_report(%L, %L)', report.id, 'dismiss')
  from public.reports as report
  where report.target_id = pg_temp.person('kerem') and report.status = 'open'
  order by report.id
  limit 1;
$$;

select pg_temp.rejected(
  'elif', pg_temp.dismiss_report(), 'forbidden', 'Öğrenci şikâyet çözemez'
);

select pg_temp.set_moderator('ece', 'elif', true);

select results_eq($$
  select user_role.granted_by, pg_temp.roles('elif')
  from public.user_roles as user_role
  join public.roles as role on role.id = user_role.role_id
  where user_role.user_id = pg_temp.person('elif') and role.code = 'moderator'
$$, $$
  values (pg_temp.person('ece'), 'moderator,student')
$$, '[FR-080, T28] Admin yalnız moderatör rolünü ekler; kimin verdiği kaydedilir');

select lives_ok(
  $$select pg_temp.run('elif', pg_temp.dismiss_report())$$,
  '[FR-080 AC1] Moderatör yapılan öğrenci şikâyet çözer'
);

select pg_temp.rejected(
  'ece', $$select public.set_moderator_role(pg_temp.person('elif'), true)$$,
  'state_changed', 'Zaten moderatör olan yeniden moderatör yapılamaz'
);

select pg_temp.set_moderator('ece', 'elif', false);

select is(
  pg_temp.roles('elif'), 'student',
  '[FR-080] Moderatörlüğü geri alınan kullanıcı öğrenci olarak kalır'
);

insert into public.reports (reporter_id, target_type, target_id, reason)
values (pg_temp.person('selin'), 'user', pg_temp.person('kerem'), 'spam')
on conflict do nothing;

select pg_temp.rejected(
  'elif', pg_temp.dismiss_report(), 'forbidden',
  '[FR-080 AC1] Rolü geri alınan kullanıcı şikâyet çözemez'
);

select pg_temp.rejected(
  'ece', $$select public.set_moderator_role(pg_temp.person('elif'), false)$$,
  'state_changed', 'Moderatör olmayanın rolü geri alınamaz'
);

select is(
  pg_temp.roles('burak') || ' ' || pg_temp.roles('mert'),
  'moderator,student moderator,student',
  'Öteki moderatörlerin rolü değişmez'
);

select pg_temp.rejected(who, sql, 'forbidden', description)
from (values
  ('burak', $$select public.set_moderator_role(pg_temp.person('elif'), true)$$,
    '[FR-080 AC3] Moderatör rol veremez'),
  ('burak', $$select public.set_moderator_role(pg_temp.person('mert'), false)$$,
    '[FR-080 AC3] Moderatör rol geri alamaz'),
  ('elif', $$select public.set_moderator_role(pg_temp.person('elif'), true)$$,
    '[SEC-009] Öğrenci kendini moderatör yapamaz'),
  ('elif', $$select public.set_moderator_role(null, null)$$,
    'Yetkisiz çağrıda önce yetkiye bakılır'),
  ('ece', $$select public.set_moderator_role(pg_temp.person('ece'), true)$$,
    '[FR-080] Admin kendi rolünü değiştiremez'),
  ('ece', $$select public.set_moderator_role(pg_temp.person('nil'), true)$$,
    '[FR-080 AC5] Admin, başka bir adminin rolünü değiştiremez')
) as cases (who, sql, description);

select pg_temp.rejected('ece', sql, 'invalid_input', description)
from (values
  ($$select public.set_moderator_role(null, true)$$, 'Boş kullanıcı reddedilir'),
  ($$select public.set_moderator_role(gen_random_uuid(), true)$$,
    'Olmayan kullanıcı reddedilir'),
  ($$select public.set_moderator_role(pg_temp.person('elif'), null)$$,
    'Boş rol durumu reddedilir')
) as cases (sql, description);

select tests.login(pg_temp.person('ece'));

select throws_ok($$
  insert into public.user_roles (user_id, role_id)
  select pg_temp.person('elif'), id from public.roles where code = 'admin'
$$, '42501', null, '[T28, FR-080 AC2] Admin rolü uygulamadan verilemez');

select tests.logout();

select is(pg_temp.roles('elif'), 'student', '[T28] Reddedilen denemeler rolü değiştirmez');


-- ---------------------------------------------------------------------------
-- Kredi düzeltme
-- ---------------------------------------------------------------------------

select tests.set_balance(pg_temp.person('elif'), 85);

select is(
  pg_temp.run('ece', $$
    select public.admin_adjust_balance(
      pg_temp.person('elif'), 20, 'Test düzeltmesi',
      '50000000-0000-4000-8000-000000000015'
    )
  $$),
  '105', '[T9] Admin gerekçe yazarak kredi ekler'
);

select is(
  pg_temp.run('ece', $$
    select public.admin_adjust_balance(
      pg_temp.person('elif'), 20, 'Test düzeltmesi',
      '50000000-0000-4000-8000-000000000015'
    )
  $$),
  '105', '[FR-025 AC4] Aynı anahtarla yeniden gönderilen düzeltme bir kez uygulanır'
);

select is(
  pg_temp.run('ece', $$
    select balance from public.search_users('elif', 'all', 0)
  $$),
  '105', 'Listede güncel bakiye görünür'
);

-- Pencere, değişen kaydı bu tablolardan okur.
select is(
  pg_temp.run('ece', $$
    select wallet.balance || ' ' || profile.status || ' ' || count(*)
    from public.profiles as profile
    join public.wallets as wallet on wallet.user_id = profile.id
    join public.user_roles as user_role on user_role.user_id = profile.id
    where profile.id = pg_temp.person('burak')
    group by wallet.balance, profile.status
  $$),
  '0 active 2', '[SEC-006, SEC-031] Admin bir kullanıcının bakiyesini, durumunu ve rollerini okur'
);


-- ---------------------------------------------------------------------------
-- Sayfalama ve sıra
-- ---------------------------------------------------------------------------

-- "Çağla 01" … "Çağla 21" ve aynı adlı iki kişi.
insert into people
select
  'cagla' || n,
  tests.create_user(
    'p15.cagla' || n || '@ogr.ornekuni.edu.tr', 'Çağla ' || lpad(n::text, 2, '0')
  )
from generate_series(1, 21) as n;

insert into people values
  ('can', tests.create_user('p15.can@ogr.ornekuni.edu.tr', 'Can Demir')),
  ('ismail', tests.create_user('p15.ismail@ogr.ornekuni.edu.tr', 'İsmail Ak')),
  ('irmak', tests.create_user('p15.irmak@ogr.ornekuni.edu.tr', 'Irmak Ak')),
  ('hale', tests.create_user('p15.hale@ogr.ornekuni.edu.tr', 'Hale Ak')),
  ('cem', tests.create_user('p15.cem@ogr.ornekuni.edu.tr', 'Cem Ak')),
  ('cagan', tests.create_user('p15.cagan@ogr.ornekuni.edu.tr', 'Çağan Ak')),
  ('ipek', tests.create_user('p15.ipek@ogr.ornekuni.edu.tr', 'İpek Ak')),
  ('can2', tests.create_user('p15.can2@ogr.ornekuni.edu.tr', 'Can Demir'));

select is(
  pg_temp.found('burak', 'çağla', 'all', 0),
  (select string_agg('Çağla ' || lpad(n::text, 2, '0'), ', ' order by n)
   from generate_series(1, 20) as n),
  'İlk sayfada 20 kullanıcı vardır'
);
select is(
  pg_temp.found('burak', 'çağla', 'all', 1), 'Çağla 21', 'Kalanı ikinci sayfadadır'
);
select is(pg_temp.found('burak', 'çağla', 'all', 2), '', 'Son sayfadan sonrası boştur');
select is(
  pg_temp.found('burak', 'çağla', 'all', 2147483647), '',
  'En büyük sayfa numarası hata vermez'
);
select is(
  pg_temp.found('burak', ' ak'),
  'Cem Ak, Çağan Ak, Hale Ak, Irmak Ak, İpek Ak, İsmail Ak',
  'Ad sırası Türkçedir: C, Ç, H, I, İ'
);

select is(
  pg_temp.run('burak', $$
    select string_agg(id::text, ',' order by place)
    from public.search_users('can demir', 'all', 0)
      with ordinality as found (
        id, full_name, department_name, class_year, university_name,
        avatar_url, suspended, roles, email, balance, place
      )
  $$),
  (select string_agg(id::text, ',' order by id) from people where name in ('can', 'can2')),
  'Aynı addakiler kimliğe göre sıralanır'
);


-- ---------------------------------------------------------------------------
-- Fonksiyonların güvenliği
-- ---------------------------------------------------------------------------

create temporary table functions (signature text, volatility "char");

insert into functions values
  ('public.search_users(text, text, integer)', 's'),
  ('public.set_moderator_role(uuid, boolean)', 'v');

select is_empty($$
  select signature
  from functions
  join pg_proc on pg_proc.oid = functions.signature::regprocedure
  where not pg_proc.prosecdef
    or pg_proc.provolatile <> functions.volatility
    or pg_proc.proconfig is distinct from array['search_path=""']
$$, 'Fonksiyonlar sahibinin yetkisiyle ve boş search_path ile çalışır');

select is_empty($$
  select signature, role_name
  from functions
  cross join unnest(array['public', 'anon', 'authenticated', 'service_role']) as role_name
  where has_function_privilege(role_name, signature, 'execute')
    <> (role_name = 'authenticated')
$$, '[SEC-009, SEC-028] Fonksiyonlar yalnız oturumlu istemciye açıktır');

select * from finish();

rollback;
