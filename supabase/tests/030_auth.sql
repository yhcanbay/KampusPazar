-- Kayıt trigger'ı, oturumsuz okuma ve askı.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(31);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table school as
select university.id as university_id, department.id as department_id
from public.universities as university
join public.departments as department on department.university_id = university.id
where university.email_domain = 'ogr.ornekuni.edu.tr'
  and department.name = 'Matematik';

-- İkinci, etkin bir üniversite ve etkin olmayan bir üçüncüsü.
insert into public.universities (name, email_domain, is_active) values
  ('Test Kuzey Üniversitesi', 'ogr.kuzey.test', true),
  ('Test Kapalı Üniversite', 'ogr.kapali.test', false);

insert into public.departments (university_id, name)
select id, 'Fizik' from public.universities
where email_domain in ('ogr.kuzey.test', 'ogr.kapali.test');

create function pg_temp.university(p_domain text)
returns uuid
language sql
as $$
  select id from public.universities where email_domain = p_domain;
$$;

create function pg_temp.physics(p_domain text)
returns uuid
language sql
as $$
  select id from public.departments
  where university_id = pg_temp.university(p_domain) and name = 'Fizik';
$$;

-- Supabase Auth'un kayıtta yaptığı eklemeyi yapar. `p_data`, kurala uyan
-- bilgilerin yalnız verilen alanlarını değiştirir; `null` alanı siler.
create function pg_temp.sign_up(p_email text, p_data jsonb default '{}')
returns uuid
language plpgsql
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  insert into auth.users (
    instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at
  )
  select
    '00000000-0000-0000-0000-000000000000', v_id, 'authenticated',
    'authenticated', p_email, '{"provider": "email", "providers": ["email"]}',
    jsonb_strip_nulls(
      jsonb_build_object(
        'full_name', 'Elif Aydın',
        'university_id', school.university_id,
        'department_id', school.department_id,
        'class_year', 3
      ) || p_data
    ),
    now(), now()
  from school;

  return v_id;
end;
$$;

-- Kaydın reddedildiğini ve geriye hiçbir satır kalmadığını denetler.
create function pg_temp.rejected(p_email text, p_data jsonb, p_name text)
returns setof text
language plpgsql
as $$
declare
  v_before bigint[];
begin
  v_before := pg_temp.row_counts();

  return next throws_ok(
    format('select pg_temp.sign_up(%L, %L)', p_email, p_data),
    'P0001', 'invalid_input', p_name
  );
  return next is(
    pg_temp.row_counts(), v_before, p_name || ' (hiçbir satır kalmaz)'
  );
end;
$$;

create function pg_temp.row_counts()
returns bigint[]
language sql
as $$
  select array[
    (select count(*) from auth.users),
    (select count(*) from public.profiles),
    (select count(*) from public.user_roles),
    (select count(*) from public.wallets)
  ];
$$;


-- ---------------------------------------------------------------------------
-- Kurala uyan kayıt
-- ---------------------------------------------------------------------------

create temporary table elif as
select pg_temp.sign_up('elif.aydin@ogr.ornekuni.edu.tr', '{"full_name": "  Elif Aydın "}') as id;

select results_eq($$
  select profile.full_name, profile.university_id, profile.department_id,
    profile.class_year, profile.status::text, profile.signup_bonus_given
  from public.profiles as profile join elif on elif.id = profile.id
$$, $$
  select 'Elif Aydın', university_id, department_id, 3, 'active', false from school
$$, '[FR-001] Kayıt profili formdaki bilgilerle, adı kırparak oluşturur');

select results_eq($$
  select role.code, user_role.granted_by
  from public.user_roles as user_role
  join public.roles as role on role.id = user_role.role_id
  join elif on elif.id = user_role.user_id
$$, $$
  values ('student', null::uuid)
$$, '[FR-001] Kayıt yalnız student rolünü verir');

select results_eq($$
  select wallet.balance from public.wallets as wallet
  join elif on elif.id = wallet.user_id
$$, $$
  values (0)
$$, '[FR-001] Kayıt bakiyesi 0 olan bir cüzdan oluşturur');

select is(
  (
    select count(*) from public.point_ledger
    where user_id = (select id from elif)
  ),
  0::bigint, 'Kayıt kredi defterine satır yazmaz'
);

select lives_ok(
  $$select pg_temp.sign_up('KEREM@OGR.OrnekUni.edu.tr')$$,
  '[FR-002] Alan adında büyük ve küçük harf fark etmez'
);

select lives_ok(
  $$
    select pg_temp.sign_up('selin@ogr.kuzey.test', jsonb_build_object(
      'university_id', pg_temp.university('ogr.kuzey.test'),
      'department_id', pg_temp.physics('ogr.kuzey.test')
    ))
  $$,
  '[FR-001] Her etkin üniversite kendi alan adıyla kayıt alır'
);


-- ---------------------------------------------------------------------------
-- Reddedilen kayıt
-- ---------------------------------------------------------------------------

select pg_temp.rejected(
  'elif@gmail.com', '{}', '[FR-001 AC2, FR-002 AC1] Uymayan alan adı reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.kuzey.test', '{}',
  '[FR-002 AC1] Başka bir üniversitenin alan adı reddedilir'
);

select pg_temp.rejected(
  'elif@sahte-ogr.ornekuni.edu.tr', '{}',
  '[FR-002 AC1] Alan adıyla yalnız biten bir adres reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.kapali.test',
  jsonb_build_object(
    'university_id', pg_temp.university('ogr.kapali.test'),
    'department_id', pg_temp.physics('ogr.kapali.test')
  ),
  '[FR-001 AC3] Pasif üniversite reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr',
  jsonb_build_object('department_id', pg_temp.physics('ogr.kuzey.test')),
  '[FR-002 AC2] Başka bir üniversitenin bölümü reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr', '{"full_name": " A "}',
  '[FR-001] Kırpılınca 2 karakterden kısa ad reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr',
  jsonb_build_object('full_name', repeat('a', 61)),
  '[FR-001] 60 karakterden uzun ad reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr', '{"class_year": 7}',
  '[FR-001] 1–6 dışındaki sınıf reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr', '{"class_year": null}',
  '[FR-001] Eksik bilgi reddedilir'
);

select pg_temp.rejected(
  'elif@ogr.ornekuni.edu.tr', '{"university_id": "ornek"}',
  '[FR-002] Türü yanlış bilgi reddedilir'
);


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

select is(
  (
    select array_agg(role_name order by role_name)
    from unnest(array['anon', 'authenticated', 'service_role']) as role_name
    where has_function_privilege(role_name, 'private.handle_new_user()', 'execute')
  ),
  null, 'Trigger fonksiyonunu hiçbir istemci rolü çağıramaz'
);

select tests.login((select id from elif));

select lives_ok(
  $$
    update public.profiles
    set full_name = 'Elif Aydın Kaya', class_year = 4
    where id = auth.uid()
  $$,
  '[FR-001] Oturumdaki kullanıcı son formdaki bilgileri kendi profiline yazar'
);

select tests.logout();

select results_eq($$
  select profile.full_name, profile.class_year
  from public.profiles as profile join elif on elif.id = profile.id
$$, $$
  values ('Elif Aydın Kaya', 4)
$$, '[FR-001] Yazılan bilgiler profildedir');


-- ---------------------------------------------------------------------------
-- Oturumsuz okuma ve askı
-- ---------------------------------------------------------------------------

select tests.login_anon();

select ok(
  exists (select 1 from public.universities where email_domain = 'ogr.ornekuni.edu.tr')
    and exists (select 1 from public.departments where name = 'Matematik'),
  '[T24] Oturumsuz istek üniversite ve bölüm listesini okur'
);

select tests.logout();

update public.profiles set status = 'suspended' where id = (select id from elif);

select tests.login((select id from elif));

select throws_ok(
  'select public.check_request()', 'P0001', 'account_suspended',
  '[T17] Askıya alınan kullanıcının açık oturumuyla gelen istek reddedilir'
);

select tests.logout();

select * from finish();

rollback;
