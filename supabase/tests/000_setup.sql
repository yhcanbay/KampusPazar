-- Test yardımcıları.
--
-- `tests` şeması yalnız yerel test veritabanında bulunur, migration'a girmez.
-- Sonraki dosyalar kullanabilsin diye bu dosyada kalıcı olarak oluşturulur;
-- öteki test dosyaları bütün verilerini geri alır.

begin;

set local client_min_messages = warning;

drop schema if exists tests cascade;

create schema tests;

comment on schema tests is 'pgTAP yardımcıları; yalnız yerel veritabanında.';

grant usage on schema tests to anon, authenticated, service_role;

-- Kullanıcıyı kayıt formundaki bilgilerle ekler. Üniversite e-postanın alan
-- adından, bölüm o üniversitenin ada göre ilk bölümünden gelir. Kayıt trigger'ı
-- varsa profili, cüzdanı ve öğrenci rolünü o oluşturur; burada kalanlar eklenir.
create function tests.create_user(
  p_email text,
  p_full_name text,
  p_roles text[] default '{student}'
)
returns uuid
language plpgsql
as $$
declare
  v_user_id uuid := gen_random_uuid();
  v_university_id uuid;
  v_department_id uuid;
begin
  select id into strict v_university_id
  from public.universities
  where email_domain = lower(split_part(p_email, '@', 2));

  select id into strict v_department_id
  from public.departments
  where university_id = v_university_id
  order by name
  limit 1;

  insert into auth.users (
    instance_id, id, aud, role, email, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at
  )
  values (
    '00000000-0000-0000-0000-000000000000', v_user_id,
    'authenticated', 'authenticated', p_email, now(),
    '{"provider": "email", "providers": ["email"]}',
    jsonb_build_object(
      'full_name', p_full_name,
      'university_id', v_university_id,
      'department_id', v_department_id,
      'class_year', 1
    ),
    now(), now()
  );

  insert into public.profiles (
    id, university_id, department_id, full_name, class_year
  )
  values (v_user_id, v_university_id, v_department_id, p_full_name, 1)
  on conflict do nothing;

  insert into public.wallets (user_id)
  values (v_user_id)
  on conflict do nothing;

  -- Bilinmeyen rol kodunda role_id boş kalır ve ekleme hata verir.
  insert into public.user_roles (user_id, role_id)
  select v_user_id, role.id
  from unnest(p_roles) as wanted (code)
  left join public.roles as role on role.code = wanted.code
  on conflict do nothing;

  return v_user_id;
end;
$$;

-- Sonraki sorgular, API'den gelen istek gibi bu kullanıcıyla çalışır.
create function tests.login(p_user uuid)
returns void
language plpgsql
as $$
begin
  perform set_config(
    'request.jwt.claims',
    json_build_object('sub', p_user, 'role', 'authenticated')::text,
    true
  );
  perform set_config('role', 'authenticated', true);
end;
$$;

-- Sonraki sorgular oturumsuz istek gibi çalışır.
create function tests.login_anon()
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('role', 'anon', true);
end;
$$;

-- Veritabanı sahibine döner; test verisi bu rolle hazırlanır.
create function tests.logout()
returns void
language plpgsql
as $$
begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('role', 'postgres', true);
end;
$$;

create function tests.set_balance(p_user uuid, p_amount integer)
returns void
language plpgsql
as $$
begin
  update public.wallets set balance = p_amount where user_id = p_user;

  if not found then
    raise exception 'Cüzdan yok: %', p_user;
  end if;
end;
$$;

-- Uzaktan yapılan, ilk ana kategoride, yayında bir ilan ekler.
create function tests.create_listing(
  p_owner uuid,
  p_type public.listing_type,
  p_price integer,
  p_capacity integer
)
returns uuid
language plpgsql
as $$
declare
  v_listing_id uuid;
begin
  insert into public.listings (
    owner_id, type, category_id, title, description, price, capacity,
    delivery_mode
  )
  values (
    p_owner, p_type,
    (
      select id from public.categories
      where parent_id is null
      order by sort_order, name
      limit 1
    ),
    'Integral alıştırması',
    'Örnek sorular üzerinden çalışalım.',
    p_price, p_capacity, 'online'
  )
  returning id into v_listing_id;

  return v_listing_id;
end;
$$;

commit;


-- ---------------------------------------------------------------------------
-- Yardımcıların kendi testleri
-- ---------------------------------------------------------------------------

begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create temporary table created_user as
select tests.create_user(
  'p04.kurulum@ogr.ornekuni.edu.tr', 'Kurulum Test', '{student,moderator}'
) as id;

grant select on created_user to public;

select results_eq($$
  select profile.full_name, university.email_domain, profile.status::text
  from public.profiles as profile
  join public.universities as university on university.id = profile.university_id
  join created_user on created_user.id = profile.id
$$, $$
  values ('Kurulum Test', 'ogr.ornekuni.edu.tr', 'active')
$$, 'create_user profili e-postanın üniversitesiyle oluşturur');

select is(
  (
    select department.name
    from public.profiles as profile
    join public.departments as department on department.id = profile.department_id
    join created_user on created_user.id = profile.id
  ),
  (
    select department.name
    from public.departments as department
    join public.universities as university on university.id = department.university_id
    where university.email_domain = 'ogr.ornekuni.edu.tr'
    order by department.name
    limit 1
  ),
  'create_user üniversitenin ilk bölümünü seçer'
);

select is(
  (
    select string_agg(role.code, ', ' order by role.code)
    from public.user_roles as user_role
    join public.roles as role on role.id = user_role.role_id
    join created_user on created_user.id = user_role.user_id
  ),
  'moderator, student', 'create_user istenen rolleri verir'
);

select throws_ok(
  $$select tests.create_user('p04.hata@ogr.ornekuni.edu.tr', 'Hatalı Rol', '{teacher}')$$,
  '23502', null, 'create_user bilinmeyen rolde hata verir'
);

select lives_ok(
  $$select tests.set_balance((select id from created_user), 25)$$,
  'set_balance çalışır'
);

select is(
  (select balance from public.wallets where user_id = (select id from created_user)),
  25, 'set_balance bakiyeyi yazar'
);

create temporary table created_listing as
select tests.create_listing((select id from created_user), 'offer', 30, 3) as id;

select results_eq($$
  select listing.owner_id, listing.type::text, listing.price, listing.capacity,
    listing.status::text
  from public.listings as listing
  join created_listing on created_listing.id = listing.id
$$, $$
  select id, 'offer', 30, 3, 'active' from created_user
$$, 'create_listing yayında bir ilan ekler ve kimliğini döndürür');

select tests.login((select id from created_user));

select is(current_user::text, 'authenticated', 'login rolü authenticated yapar');
select is(auth.uid(), (select id from created_user), 'login oturumdaki kullanıcıyı ayarlar');

select tests.login_anon();

select is(
  current_user::text || coalesce(auth.uid()::text, ''), 'anon',
  'login_anon rolü anon yapar ve oturumu boşaltır'
);

select tests.login((select id from created_user));
select tests.logout();

select is(current_user::text, 'postgres', 'logout postgres rolüne döner');
select is(auth.uid(), null, 'logout oturumu boşaltır');

select * from finish();

rollback;
