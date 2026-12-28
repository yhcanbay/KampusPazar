-- Profil: fotoğraf kovası ve politikaları, fotoğraf yolu, bölüm değişikliği.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(42);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

insert into people values
  ('elif', tests.create_user('p07.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('burak', tests.create_user('p07.burak@ogr.ornekuni.edu.tr', 'Burak Şen')),
  ('sena', tests.create_user('p07.sena@ogr.ornekuni.edu.tr', 'Sena Ak')),
  ('admin', tests.create_user(
    'p07.admin@ogr.ornekuni.edu.tr', 'Admin Test', '{student,admin}'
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

-- Kişinin klasöründe, sabit adlı bir dosyanın yolu.
create function pg_temp.photo(p_name text, p_extension text default 'jpg')
returns text
language sql
stable
as $$
  select pg_temp.person(p_name)
    || '/0b7f2c1e-3d4a-4f5b-8c6d-9e0f1a2b3c4d.' || p_extension;
$$;

create function pg_temp.insert_file(p_path text, p_bucket text default 'avatars')
returns text
language sql
immutable
as $$
  select format(
    'insert into storage.objects (bucket_id, name) values (%L, %L)',
    p_bucket, p_path
  );
$$;

create function pg_temp.set_photo(p_name text, p_path text)
returns text
language sql
stable
as $$
  select format(
    'update public.profiles set avatar_url = %L where id = %L',
    p_path, pg_temp.person(p_name)
  );
$$;

-- Etkilenen satır sayısını döner.
create function pg_temp.affected(p_sql text)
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

create function pg_temp.files()
returns bigint
language sql
stable
as $$
  select count(*) from storage.objects where bucket_id = 'avatars';
$$;


-- ---------------------------------------------------------------------------
-- Fotoğraf kovası
-- ---------------------------------------------------------------------------

select results_eq(
  $$
    select public, file_size_limit, allowed_mime_types
    from storage.buckets
    where id = 'avatars'
  $$,
  $$ values (false, 2097152::bigint, array['image/jpeg', 'image/png']) $$,
  '[FR-007 AC4] Kova özeldir; en çok 2 MB, yalnız JPG ve PNG kabul eder'
);

insert into storage.buckets (id, name) values ('p07_baska', 'p07_baska');
insert into storage.objects (bucket_id, name)
values ('p07_baska', pg_temp.photo('elif'));

select tests.login(pg_temp.person('elif'));

select lives_ok(
  pg_temp.insert_file(pg_temp.photo('elif')),
  'Kullanıcı kendi klasörüne dosya yükler'
);

select throws_ok(
  pg_temp.insert_file(pg_temp.photo('burak')), '42501', null,
  'Kullanıcı başkasının klasörüne dosya yükleyemez'
);

select throws_ok(
  pg_temp.insert_file('0b7f2c1e-3d4a-4f5b-8c6d-9e0f1a2b3c4d.jpg'), '42501',
  null, 'Klasörsüz dosya yüklenemez'
);

select throws_ok(
  pg_temp.insert_file(pg_temp.photo('elif'), 'p07_baska'), '42501', null,
  'Başka kovaya dosya yüklenemez'
);

select is_empty(
  $$ select 1 from storage.objects where bucket_id = 'p07_baska' $$,
  'Başka kovanın dosyası görünmez'
);

select is(
  pg_temp.affected(
    'update storage.objects set metadata = ''{}'' where bucket_id = ''avatars'''
  ),
  0, 'Yüklenmiş dosya değiştirilemez'
);

select tests.login(pg_temp.person('burak'));

select is(pg_temp.files(), 1::bigint, 'Kullanıcı başkasının fotoğrafını görür');

-- Storage API silerken bu ayarı açar; politikalar yine geçerlidir.
select set_config('storage.allow_delete_query', 'true', true);

select is(
  pg_temp.affected(
    'delete from storage.objects where bucket_id = ''avatars'''
  ),
  0, 'Kullanıcı başkasının fotoğrafını silemez'
);

select tests.login_anon();

select is(pg_temp.files(), 0::bigint, 'Oturumsuz istek fotoğraf göremez');

select throws_ok(
  pg_temp.insert_file(pg_temp.photo('elif', 'png')), '42501', null,
  'Oturumsuz istek dosya yükleyemez'
);

select tests.logout();
insert into storage.objects (bucket_id, name)
values ('avatars', pg_temp.photo('sena'));
select tests.login(pg_temp.person('sena'));

select is(pg_temp.files(), 2::bigint, 'Etkin hesap fotoğrafları görür');

select tests.logout();
update public.profiles
set status = 'suspended'
where id = pg_temp.person('sena');
select tests.login(pg_temp.person('sena'));

select is(
  pg_temp.files(), 0::bigint, '[SEC-101] Askıdaki kullanıcı dosya okuyamaz'
);

select throws_ok(
  pg_temp.insert_file(pg_temp.photo('sena', 'png')), '42501', null,
  '[SEC-101] Askıdaki kullanıcı dosya yükleyemez'
);

select is(
  pg_temp.affected(
    'delete from storage.objects where bucket_id = ''avatars'''
  ),
  0, '[SEC-101] Askıdaki kullanıcı kendi dosyasını da silemez'
);

select tests.login(pg_temp.person('elif'));

select is(
  pg_temp.affected(
    'delete from storage.objects where bucket_id = ''avatars'''
  ),
  1, 'Kullanıcı yalnız kendi fotoğrafını siler'
);


-- ---------------------------------------------------------------------------
-- [DM-PROFILES] Fotoğraf yolu
-- ---------------------------------------------------------------------------

select is(
  pg_temp.affected(pg_temp.set_photo('elif', pg_temp.photo('elif', extension))),
  1, 'Kendi klasöründeki .' || extension || ' yolu yazılır'
)
from unnest(array['jpg', 'png']) as extension;

select is(
  pg_temp.affected(pg_temp.set_photo('elif', null)),
  1, 'Fotoğraf alanı boşaltılır'
);

select throws_ok(pg_temp.set_photo('elif', path), '23514', null, title)
from (
  values
    (pg_temp.photo('burak'), 'Başkasının fotoğrafı profile yazılamaz'),
    ('', 'Boş metin yazılamaz'),
    ('https://example.com/a.jpg', 'Dış bağlantı yazılamaz'),
    (pg_temp.photo('elif', 'gif'), 'Başka uzantı yazılamaz'),
    (upper(pg_temp.photo('elif')), 'Büyük harfli yol yazılamaz'),
    (pg_temp.person('elif') || '/foto.jpg', 'UUID olmayan ad yazılamaz'),
    ('x' || pg_temp.photo('elif'), 'Yolun önüne metin eklenemez'),
    (pg_temp.photo('elif') || E'\n', 'Yolun sonuna satır eklenemez'),
    (
      pg_temp.photo('elif') || '/' || pg_temp.photo('elif'),
      'İç içe yol yazılamaz'
    )
) as invalid (path, title);


-- ---------------------------------------------------------------------------
-- [FR-007] Profil düzenleme
-- ---------------------------------------------------------------------------

select is(
  pg_temp.affected(format(
    $sql$
      update public.profiles
      set
        full_name = 'Elif Yeni',
        class_year = 4,
        bio = 'Merhaba',
        department_id = (
          select departments.id
          from public.departments
          where departments.university_id = profiles.university_id
            and departments.id <> profiles.department_id
          order by departments.name
          limit 1
        )
      where id = %L
    $sql$,
    pg_temp.person('elif')
  )),
  1, '[FR-007 AC1] Ad, sınıf, hakkında yazısı ve bölüm birlikte değişir'
);

select results_eq(
  format(
    $sql$
      select full_name, class_year, bio, department.university_id
      from public.profiles
      join public.departments as department on department.id = department_id
      where profiles.id = %L
    $sql$,
    pg_temp.person('elif')
  ),
  format(
    $sql$
      select 'Elif Yeni', 4, 'Merhaba', university_id
      from public.profiles
      where id = %L
    $sql$,
    pg_temp.person('elif')
  ),
  '[FR-007 AC1] Yeni bilgiler okunur; üniversite aynı kalır'
);

select throws_ok(
  format(
    $sql$
      update public.profiles
      set department_id = (
        select departments.id
        from public.departments
        where departments.university_id <> profiles.university_id
        limit 1
      )
      where id = %L
    $sql$,
    pg_temp.person('elif')
  ),
  'P0001', 'invalid_input', 'Başka üniversitenin bölümüne geçilemez'
);

select throws_ok(
  format(
    'update public.profiles set department_id = %L where id = %L',
    gen_random_uuid(), pg_temp.person('elif')
  ),
  'P0001', 'invalid_input', 'Olmayan bölüm seçilemez'
);

select throws_ok(
  format(
    'update public.profiles set %s where id = %L',
    assignment, pg_temp.person('elif')
  ),
  '42501', null, '[FR-007 AC2] Doğrudan yazılamaz: ' || assignment
)
from unnest(array[
  'university_id = university_id',
  'rating_avg = 5',
  'rating_count = 9',
  'current_streak = 7',
  'status = ''active''',
  'signup_bonus_given = false'
]) as assignment;

select is(
  pg_temp.affected(format(
    'update public.profiles set full_name = ''Başkası'' where id = %L',
    pg_temp.person('burak')
  )),
  0, '[FR-007 AC3] Öğrenci başkasının profilini güncelleyemez'
);

select tests.login(pg_temp.person('admin'));

select is(
  pg_temp.affected(format(
    'update public.profiles set full_name = ''Başkası'' where id = %L',
    pg_temp.person('burak')
  )),
  0, '[SEC-016] Admin de başkasının profilini güncelleyemez'
);

select tests.logout();

select is(
  (select full_name from public.profiles where id = pg_temp.person('burak')),
  'Burak Şen', 'Reddedilen denemeler profili değiştirmez'
);

select ok(
  not has_function_privilege(
    'authenticated', 'private.check_profile_department()', 'execute'
  ),
  'Bölüm denetimi istemciden çağrılamaz'
);

select * from finish();

rollback;
