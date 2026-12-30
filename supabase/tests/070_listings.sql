-- İlan listesi: görünürlük, arama, süzgeçler, sayfalama; ilan ekleme ve
-- düzenleme yetkisi; kontenjan sınırı.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(63);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p09.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p09.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p09.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('deniz', tests.create_user('p09.deniz@ogr.inonu.edu.tr', 'Deniz Ak')),
  ('burak', tests.create_user(
    'p09.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p09.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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

create function pg_temp.university(p_domain text)
returns uuid
language sql
stable
as $$
  select id from public.universities where email_domain = p_domain;
$$;

create function pg_temp.department(p_domain text, p_name text)
returns uuid
language sql
stable
as $$
  select id from public.departments
  where university_id = pg_temp.university(p_domain) and name = p_name;
$$;

-- "Dersler" ya da "Dersler › Matematik".
create function pg_temp.category(p_path text)
returns uuid
language sql
stable
as $$
  select category.id
  from public.categories as category
  left join public.categories as parent on parent.id = category.parent_id
  where concat_ws(' › ', parent.name, category.name) = p_path;
$$;

-- Verilmeyen alanlar: teklif, 30 kredi, uzaktan, "Dersler", yayında.
create function pg_temp.new_listing(
  p_ref text,
  p_owner text,
  p_changes jsonb default '{}'
)
returns void
language plpgsql
as $$
declare
  v_id uuid;
begin
  v_id := tests.create_listing(
    pg_temp.person(p_owner),
    coalesce(p_changes ->> 'type', 'offer')::public.listing_type,
    coalesce((p_changes ->> 'price')::integer, 30),
    1
  );

  update public.listings
  set title = coalesce(p_changes ->> 'title', 'İlan ' || p_ref),
    description = coalesce(p_changes ->> 'description', description),
    category_id = pg_temp.category(coalesce(p_changes ->> 'category', 'Dersler')),
    delivery_mode = coalesce(p_changes ->> 'mode', 'online')::public.delivery_mode,
    location_text = case when p_changes ->> 'mode' <> 'online' then 'Kütüphane' end,
    status = coalesce(p_changes ->> 'status', 'active')::public.listing_status
  where id = v_id;

  insert into refs values (p_ref, v_id);
end;
$$;

-- Bu kişinin listesindeki ilanların kısa adları, ada göre. p_filter, istemcinin
-- sorguya eklediği süzgeçtir.
create function pg_temp.listed(
  p_who text,
  p_search text default null,
  p_university uuid default null,
  p_department uuid default null,
  p_filter text default 'true'
)
returns text
language plpgsql
as $$
declare
  v_names text;
begin
  perform tests.login(pg_temp.person(p_who));

  execute format($query$
    select coalesce(string_agg(refs.name, ' ' order by refs.name), '')
    from public.get_listed_listings($1, $2, $3) as listing
    join refs on refs.id = listing.id
    where %s
  $query$, p_filter)
  into v_names
  using p_search, p_university, p_department;

  perform tests.logout();
  return v_names;
end;
$$;

-- Sorguyu bu kişinin oturumuyla çalıştırır ve etkilenen satır sayısını döner.
create function pg_temp.affected(p_who text, p_sql text)
returns integer
language plpgsql
as $$
declare
  v_count integer;
begin
  perform tests.login(pg_temp.person(p_who));
  execute p_sql;
  get diagnostics v_count = row_count;
  perform tests.logout();
  return v_count;
end;
$$;

create function pg_temp.insert_sql(p_owner text, p_changes jsonb default '{}')
returns text
language sql
stable
as $$
  select format(
    'insert into public.listings (
       id, owner_id, type, category_id, title, description, price, capacity,
       delivery_mode, location_text
     ) values (%L, %L, %L, %L, %L, %L, %L, %L, %L, %L)',
    coalesce(p_changes ->> 'id', gen_random_uuid()::text),
    pg_temp.person(p_owner),
    coalesce(p_changes ->> 'type', 'offer'),
    pg_temp.category('Dersler › Matematik'),
    'Calculus 1-2 eğitimi', 'Örnek sorular üzerinden çalışalım.',
    coalesce(p_changes ->> 'price', '30'),
    coalesce(p_changes ->> 'capacity', '1'),
    coalesce(p_changes ->> 'mode', 'online'),
    p_changes ->> 'location'
  );
$$;


-- ---------------------------------------------------------------------------
-- Görünürlük
-- ---------------------------------------------------------------------------

select pg_temp.new_listing(name, owner, changes::jsonb)
from (values
  ('kendi', 'elif', '{}'),
  ('selin1', 'selin', '{}'),
  ('selin2', 'selin', '{"type": "request"}'),
  ('duran', 'selin', '{"status": "paused"}'),
  ('kapali', 'selin', '{"status": "closed"}'),
  ('kalkmis', 'selin', '{"status": "removed"}'),
  ('deniz1', 'deniz', '{}')
) as listing (name, owner, changes);

select is(
  pg_temp.listed('elif'), 'deniz1 kendi selin1 selin2',
  '[FR-075] Yalnız yayındaki ilanlar listelenir; kendi ilanı da gelir'
);

select is(
  pg_temp.listed(name), 'deniz1 kendi selin1 selin2',
  '[FR-075] Liste ' || name || ' için de yalnız yayındaki ilanlardır'
)
from (values ('burak'), ('ece'), ('selin')) as viewer (name);

update public.profiles set status = 'suspended'
where id = pg_temp.person('deniz');

select is(
  pg_temp.listed(name), 'kendi selin1 selin2',
  '[FR-075] Sahibi askıda olan ilan ' || name || ' için listelenmez'
)
from (values ('elif'), ('burak'), ('ece')) as viewer (name);

update public.profiles set status = 'active'
where id = pg_temp.person('deniz');

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person('elif'), pg_temp.person('selin'));

select is(
  pg_temp.listed('selin'), 'deniz1 selin1 selin2',
  '[FR-033 AC2] Engelleyenin ilanları engellenene listelenmez'
);

select is(
  pg_temp.listed('elif'), 'deniz1 kendi',
  '[FR-033 AC2] Engellenenin ilanları engelleyene listelenmez'
);

select is(
  pg_temp.listed('kerem'), 'deniz1 kendi selin1 selin2',
  '[FR-033] Engelleme üçüncü kişinin listesini etkilemez'
);

delete from public.blocks;

select tests.login_anon();
select throws_ok(
  $$select * from public.get_listed_listings()$$, '42501', null,
  'Oturumsuz istek listeyi okuyamaz'
);
select tests.logout();


-- ---------------------------------------------------------------------------
-- Süren rezervasyon, engelleme ve duraklatma
-- ---------------------------------------------------------------------------

select tests.set_balance(pg_temp.person('elif'), 100);
select tests.login(pg_temp.person('elif'));
create temporary table applied as
select public.apply_booking(pg_temp.ref('selin1'), 30, null) as id;
select tests.logout();

grant select on applied to public;

select tests.login(pg_temp.person('selin'));
select lives_ok(
  $$select public.accept_booking((select id from applied))$$,
  'Selin başvuruyu kabul eder'
);
select tests.logout();

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person('selin'), pg_temp.person('elif'));

select is(
  pg_temp.listed('elif'), 'deniz1 kendi',
  '[FR-033 AC3] Süren işin ilanı engellemeden sonra listede görünmez'
);

select tests.login(pg_temp.person('elif'));
select results_eq(
  $$select title from public.listings where id = pg_temp.ref('selin1')$$,
  $$values ('İlan selin1')$$,
  '[FR-033 AC3] Süren işin ilanı engellemeden sonra açılır'
);
select is_empty(
  $$select 1 from public.listings where id = pg_temp.ref('selin2')$$,
  '[FR-033] Rezervasyonu olmayan ilanı engellemeden sonra açılmaz'
);
select tests.logout();

delete from public.blocks;

select tests.login(pg_temp.person('kerem'));
create temporary table waiting as
select public.apply_booking(pg_temp.ref('selin2'), 30, null) as id;
select tests.logout();

select tests.login(pg_temp.person('selin'));
select lives_ok(
  $$select public.set_listing_status(pg_temp.ref('selin2'), 'paused')$$,
  'Selin ilanını duraklatır'
);
select tests.logout();

select is(
  pg_temp.listed('elif'), 'deniz1 kendi selin1',
  '[FR-034 AC1] Duraklatılan ilan aramada görünmez'
);
select is(
  (select status::text from public.bookings where id = (select id from waiting)),
  'requested', '[FR-034 AC1] Bekleyen başvuru duraklatınca requested kalır'
);

select tests.login(pg_temp.person('elif'));
select throws_ok(
  $$select public.apply_booking(pg_temp.ref('selin2'), 30, null)$$,
  'P0001', 'state_changed', '[FR-034 AC1] Duraklatılan ilan başvuru almaz'
);
select throws_ok(
  $$select public.apply_booking(pg_temp.ref('kendi'), 30, null)$$,
  'P0001', 'forbidden', '[FR-033 AC1] Kendi ilanına başvuru reddedilir'
);
select tests.logout();


-- ---------------------------------------------------------------------------
-- Arama
-- ---------------------------------------------------------------------------

update public.listings set status = 'closed';
truncate refs;

select pg_temp.new_listing(name, 'selin', changes::jsonb)
from (values
  ('konusma', '{"title": "İngilizce konuşma pratiği"}'),
  ('isi', '{"title": "ISI TRANSFERİ dersi"}'),
  ('yuzde', '{"title": "%100 başarı sözü"}'),
  ('alt', '{"title": "Dosya_adı düzeltme"}'),
  ('aciklama', '{"description": "Python ile veri analizi anlatırım."}')
) as listing (name, changes);

select is(pg_temp.listed('elif', search), expected, name)
from (values
  ('ingilizce', 'konusma', '[FR-075 AC5] İ/i ayrımı yapılmaz'),
  ('PRATİĞİ', 'konusma', '[FR-075 AC5] Büyük harfli arama küçük harfli başlığı bulur'),
  ('ısı transferi', 'isi', '[FR-075] I/ı ayrımı yapılmaz'),
  ('isi', '', '[FR-075] ı ile i ayrı harflerdir'),
  ('PYTHON İLE', 'aciklama', '[FR-075] Arama açıklamaya da bakar'),
  ('%', 'yuzde', 'Yüzde işareti özel anlam taşımaz'),
  ('_', 'alt', 'Alt çizgi özel anlam taşımaz'),
  ('  konuşma  ', 'konusma', 'Aramanın başındaki ve sonundaki boşluk atılır'),
  ('   ', 'aciklama alt isi konusma yuzde', 'Yalnız boşluk olan arama süzmez'),
  ('', 'aciklama alt isi konusma yuzde', 'Boş arama süzmez'),
  ('kimya', '', 'Hiçbir metinde geçmeyen arama boş döner')
) as query (search, expected, name);


-- ---------------------------------------------------------------------------
-- Süzgeçler
-- ---------------------------------------------------------------------------

update public.listings set status = 'closed';
truncate refs;

update public.profiles
set department_id = pg_temp.department('ogr.ornekuni.edu.tr', 'Matematik')
where id = pg_temp.person('selin');
update public.profiles
set department_id = pg_temp.department('ogr.inonu.edu.tr', 'Matematik')
where id = pg_temp.person('deniz');
update public.profiles
set department_id = pg_temp.department('ogr.ornekuni.edu.tr', 'Fizik')
where id = pg_temp.person('kerem');

select pg_temp.new_listing(name, owner, changes::jsonb)
from (values
  ('a', 'selin', '{"category": "Dersler", "mode": "online", "price": 10}'),
  ('b', 'selin',
    '{"category": "Dersler › Matematik", "mode": "in_person", "price": 30}'),
  ('c', 'kerem',
    '{"category": "Dersler › Matematik", "mode": "both", "price": 40}'),
  ('d', 'deniz',
    '{"category": "Dersler › Fizik", "mode": "both", "price": 30, "type": "request"}'),
  ('e', 'deniz', '{"category": "Yabancı dil", "mode": "online", "price": 41}')
) as listing (name, owner, changes);

create temporary table filters (name text primary key, sql text not null);

insert into filters values
  ('dersler', format(
    'category_id in (select id from public.categories where %L in (id, parent_id))',
    pg_temp.category('Dersler')
  )),
  ('uzaktan', 'delivery_mode in (''online'', ''both'')'),
  ('yuz yuze', 'delivery_mode in (''in_person'', ''both'')'),
  ('10-40', 'price between 10 and 40'),
  ('istek', 'listing.type = ''request''');

create function pg_temp.filtered(variadic p_names text[])
returns text
language sql
stable
as $$
  select string_agg(sql, ' and ') from filters where name = any (p_names);
$$;

select is(pg_temp.listed('elif', p_filter => pg_temp.filtered(filter)), expected, name)
from (values
  ('dersler', 'a b c d',
    '[FR-075 AC4] Ana kategori, alt kategorilerindeki ilanları da getirir'),
  ('uzaktan', 'a c d e', '[FR-075 AC3] Uzaktan: online ve both gelir'),
  ('yuz yuze', 'b c d', '[FR-075] Yüz yüze: in_person ve both gelir'),
  ('10-40', 'a b c d', '[FR-075] Fiyat aralığının iki ucu da dahildir'),
  ('istek', 'd', '[FR-075] Tür süzgeci')
) as query (filter, expected, name);

select is(
  pg_temp.listed(
    'elif', null, pg_temp.university('ogr.ornekuni.edu.tr')
  ),
  'a b c', '[FR-075 AC6] Üniversite seçilince yalnız oradakilerin ilanları gelir'
);

select is(
  pg_temp.listed('elif', null, pg_temp.university('ogr.inonu.edu.tr')),
  'd e', '[FR-075 AC6] Başka üniversite seçilince onun ilanları gelir'
);

select is(
  pg_temp.listed(
    'elif', null, null, pg_temp.department('ogr.ornekuni.edu.tr', 'Matematik')
  ),
  'a b', 'Bölüm verilince başka üniversitedeki aynı adlı bölüm sayılmaz'
);

select is(
  pg_temp.listed(
    'elif', null, pg_temp.university('ogr.inonu.edu.tr'),
    pg_temp.department('ogr.ornekuni.edu.tr', 'Matematik')
  ),
  '', 'Üniversite ve bölüm birlikte uygulanır'
);

select is(
  pg_temp.listed(
    'elif', 'ilan', pg_temp.university('ogr.ornekuni.edu.tr'), null,
    pg_temp.filtered('dersler', 'yuz yuze', '10-40')
  ),
  'b c', '[FR-075 AC1] Birden çok süzgeçte yalnız hepsine uyan ilanlar gelir'
);

select is(
  pg_temp.listed(
    'elif', 'ilan c', pg_temp.university('ogr.ornekuni.edu.tr'), null,
    pg_temp.filtered('dersler', 'yuz yuze', '10-40')
  ),
  'c', '[FR-075 AC1] Arama öteki süzgeçlerle birlikte uygulanır'
);


-- ---------------------------------------------------------------------------
-- Sayfalama
-- ---------------------------------------------------------------------------

update public.listings set status = 'closed';
truncate refs;

select pg_temp.new_listing(to_char(number, 'FM00'), 'selin')
from generate_series(1, 45) as number;

-- Büyük numara daha yenidir. 20 ile 21'in tarihi aynıdır.
update public.listings
set created_at = timestamptz '2026-12-20 12:00+03'
  + least(refs.name::integer, case when refs.name = '21' then 20 else 45 end)
    * interval '1 minute'
from refs
where refs.id = listings.id;

create temporary table pages as
select page, listing.id, listing.position
from generate_series(0, 2) as page
cross join lateral (
  select id, row_number() over (order by created_at desc, id desc) as position
  from public.get_listed_listings()
  order by created_at desc, id desc
  limit 20 offset page * 20
) as listing;

select results_eq(
  $$select page, count(*) from pages group by page order by page$$,
  $$values (0, 20::bigint), (1, 20::bigint), (2, 5::bigint)$$,
  '[FR-075 AC2] 45 ilan 20, 20 ve 5 satırlık sayfalarda gelir'
);

select is(
  (select count(distinct id) from pages), 45::bigint,
  '[FR-075 AC2] Hiçbir ilan iki sayfada birden gelmez'
);

select results_eq(
  $$
    select refs.name from pages join refs using (id)
    where page = 0 order by position
  $$,
  $$
    select to_char(number, 'FM00')
    from generate_series(45, 26, -1) as number
  $$,
  '[FR-075 AC2] İlk sayfa en yeni 20 ilandır'
);


-- ---------------------------------------------------------------------------
-- İlan ekleme ve düzenleme
-- ---------------------------------------------------------------------------

update public.listings set status = 'closed';
truncate refs;

select is(
  pg_temp.affected('elif', pg_temp.insert_sql('elif')), 1,
  '[FR-030 AC1] Sınırlara uyan ilan eklenir'
);
select results_eq(
  $$
    select owner_id, title, status::text
    from public.listings
    where owner_id = pg_temp.person('elif') and status = 'active'
  $$,
  $$values (pg_temp.person('elif'), 'Calculus 1-2 eğitimi', 'active')$$,
  '[FR-030 AC1] İlan sahibinin ilanları arasında ve yayındadır'
);

select throws_ok(
  format('select pg_temp.affected(''elif'', %L)', pg_temp.insert_sql(owner, changes::jsonb)),
  code, null, name
)
from (values
  ('selin', '{}', '42501', '[SEC-001] Başkasının adına ilan eklenemez'),
  ('elif', '{"mode": "in_person"}', '23514',
    '[FR-030 AC2] Yüz yüze ilan konumsuz eklenemez'),
  ('elif', '{"price": "0"}', '23514', '[FR-032 AC1] Fiyat 0 olamaz'),
  ('elif', '{"capacity": "0"}', '23514', '[FR-031 AC8] Kapasite 0 olamaz'),
  ('elif', '{"capacity": "100"}', '23514', '[FR-031 AC8] Kapasite 100 olamaz')
) as call (owner, changes, code, name);

select tests.logout();

select is(
  pg_temp.affected('elif', pg_temp.insert_sql('elif', changes::jsonb)), 1, name
)
from (values
  ('{"capacity": "1"}', '[FR-031 AC8] Kapasite 1 olabilir'),
  ('{"capacity": "99"}', '[FR-031 AC8] Kapasite 99 olabilir')
) as call (changes, name);

select pg_temp.new_listing('ilan', 'elif');

select throws_ok(
  $$
    select pg_temp.affected('elif',
      'update public.listings set capacity = 100 where id = pg_temp.ref(''ilan'')')
  $$,
  '23514', null, '[FR-031 AC8] Kapasite düzenlenirken de 100 olamaz'
);
select tests.logout();

select throws_ok(
  $$
    select pg_temp.affected('elif',
      'update public.listings set type = ''request'' where id = pg_temp.ref(''ilan'')')
  $$,
  '42501', null, '[FR-030 AC3] Yayınlanan ilanın türü değiştirilemez'
);
select tests.logout();

select is(
  pg_temp.affected(who, $$
    update public.listings set title = 'Yeni başlık' where id = pg_temp.ref('ilan')
  $$),
  expected, name
)
from (values
  ('elif', 1, '[T1] Öğrenci kendi ilanını düzenler'),
  ('selin', 0, '[T2] Öğrenci başkasının ilanını düzenleyemez'),
  ('ece', 0, '[T39] Admin başkasının ilanını düzenleyemez')
) as call (who, expected, name);

update public.listings set status = 'removed' where id = pg_temp.ref('ilan');

select is(
  pg_temp.affected('elif', $$
    update public.listings set title = 'Geri gelsin' where id = pg_temp.ref('ilan')
  $$),
  0, 'Kaldırılan ilan düzenlenemez; hiçbir satır değişmez'
);

select tests.login(pg_temp.person('elif'));
select throws_ok(
  $$select public.set_listing_status(pg_temp.ref('ilan'), 'active')$$,
  'P0001', null, '[T18] Kaldırılan ilan sahibi tarafından yeniden açılamaz'
);
select tests.logout();


-- ---------------------------------------------------------------------------
-- Fonksiyonun yetkisi
-- ---------------------------------------------------------------------------

select is_empty($$
  select 1 from pg_proc
  where oid = 'public.get_listed_listings(text, uuid, uuid)'::regprocedure
    and (
      not prosecdef or provolatile <> 's'
      or proconfig is distinct from array['search_path=""']
    )
$$, 'Fonksiyon sahibinin yetkisiyle ve boş search_path ile çalışır');

select results_eq($$
  select role_name
  from unnest(array['public', 'anon', 'authenticated', 'service_role']) as role_name
  where has_function_privilege(
    role_name, 'public.get_listed_listings(text, uuid, uuid)', 'execute'
  )
$$, $$values ('authenticated')$$, 'Listeyi yalnız oturumlu istemci okur');

select * from finish();

rollback;
