-- Favoriler: ekleme, çıkarma, listede görünme, sıra ve yetki.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(19);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlanların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p18.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p18.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('burak', tests.create_user(
    'p18.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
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

-- Favoriler ekranının sorgusu: Elif'in gördüğü ilanlar, sırasıyla.
create function pg_temp.listed()
returns text
language plpgsql
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.person('elif'));
  select coalesce(
    string_agg(refs.name, ', ' order by listing.created_at desc, listing.id desc),
    'hiçbiri'
  )
  into v_result
  from public.get_listed_listings() as listing
  join public.favorites on favorites.listing_id = listing.id
  join refs on refs.id = listing.id
  where favorites.user_id = auth.uid();
  perform tests.logout();
  return v_result;
end;
$$;

-- Elif'in okuyabildiği favori satırları; listede görünmeyenler de sayılır.
create function pg_temp.stored()
returns bigint
language plpgsql
as $$
declare
  v_count bigint;
begin
  perform tests.login(pg_temp.person('elif'));
  select count(*) into v_count from public.favorites;
  perform tests.logout();
  return v_count;
end;
$$;

create function pg_temp.favorite(p_who text, p_listing text)
returns void
language plpgsql
as $$
begin
  perform tests.login(pg_temp.person(p_who));
  insert into public.favorites (user_id, listing_id)
  values (pg_temp.person(p_who), pg_temp.ref(p_listing));
  perform tests.logout();
end;
$$;

create function pg_temp.set_status(p_listing text, p_status text)
returns void
language plpgsql
as $$
begin
  perform tests.login(pg_temp.person('selin'));
  perform public.set_listing_status(pg_temp.ref(p_listing), p_status);
  perform tests.logout();
end;
$$;

insert into refs values
  ('eski', tests.create_listing(pg_temp.person('selin'), 'offer', 30, 3)),
  ('yeni', tests.create_listing(pg_temp.person('selin'), 'request', 20, 1)),
  ('öteki', tests.create_listing(pg_temp.person('selin'), 'offer', 10, 1));

update public.listings
set created_at = case id
  when pg_temp.ref('eski') then timestamptz '2026-12-18 10:00+03'
  when pg_temp.ref('yeni') then timestamptz '2026-12-20 10:00+03'
  else timestamptz '2026-12-19 10:00+03'
end
where id in (select id from refs);


-- ---------------------------------------------------------------------------
-- Ekleme, çıkarma ve sıra
-- ---------------------------------------------------------------------------

select is(pg_temp.listed(), 'hiçbiri', '[FR-071] Başta favori yoktur');

select pg_temp.favorite('elif', 'yeni');
select is(
  pg_temp.listed(), 'yeni', '[FR-071 AC1] Favoriye eklenen ilan listede görünür'
);

select pg_temp.favorite('elif', 'eski');
select is(
  pg_temp.listed(), 'yeni, eski',
  '[FR-071] Sıra ilanın yayın tarihine göredir, sonra eklenen eski ilan alttadır'
);

select throws_ok(
  $$select pg_temp.favorite('elif', 'yeni')$$, '23505', null,
  '[FR-071 AC2] Aynı ilan ikinci kez eklenemez'
);
select tests.logout();
select is(
  pg_temp.listed(), 'yeni, eski', '[FR-071 AC2] Aynı ilan listede bir kez görünür'
);

select tests.login(pg_temp.person('elif'));
delete from public.favorites
where user_id = pg_temp.person('elif') and listing_id = pg_temp.ref('yeni');
select tests.logout();
select is(
  pg_temp.listed(), 'eski', '[FR-071 AC1] Çıkarılan ilan listede görünmez'
);


-- ---------------------------------------------------------------------------
-- Listede görünmeyen favoriler
-- ---------------------------------------------------------------------------

select pg_temp.set_status('eski', 'paused');
select is(
  pg_temp.listed(), 'hiçbiri', '[FR-071 AC3] Duraklatılan ilan listeden düşer'
);
select is(
  pg_temp.stored(), 1::bigint, '[FR-071] İlan görünmese de favori kaydı durur'
);
select pg_temp.set_status('eski', 'active');
select is(
  pg_temp.listed(), 'eski', '[FR-071 AC3] Yeniden yayınlanan ilan geri gelir'
);

select pg_temp.set_status('eski', 'closed');
select is(pg_temp.listed(), 'hiçbiri', '[FR-071] Kapatılan ilan listeden düşer');
select pg_temp.set_status('eski', 'active');
select is(pg_temp.listed(), 'eski', '[FR-071] Yeniden açılan ilan geri gelir');

update public.profiles set status = 'suspended' where id = pg_temp.person('selin');
select is(
  pg_temp.listed(), 'hiçbiri', '[FR-071] Sahibi askıdaki ilan listeden düşer'
);
update public.profiles set status = 'active' where id = pg_temp.person('selin');
select is(
  pg_temp.listed(), 'eski', '[FR-071] Askı kalkınca ilan geri gelir'
);

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person('selin'), pg_temp.person('elif'));
select is(
  pg_temp.listed(), 'hiçbiri', '[FR-033] Arada engelleme olan kişinin ilanı görünmez'
);
delete from public.blocks where blocker_id = pg_temp.person('selin');
select is(pg_temp.listed(), 'eski', '[FR-033] Engel kalkınca ilan geri gelir');


-- ---------------------------------------------------------------------------
-- Yetki
-- ---------------------------------------------------------------------------

select pg_temp.favorite('selin', 'öteki');
select pg_temp.favorite('burak', 'öteki');
select is(
  pg_temp.stored(), 1::bigint,
  '[T26] [SEC-022] Öğrenci başkalarının favorilerini okuyamaz'
);
select is(
  pg_temp.listed(), 'eski', '[SEC-022] Başkasının favorisi listeye girmez'
);

select tests.login(pg_temp.person('burak'));
select is(
  (select count(*) from public.favorites), 1::bigint,
  '[SEC-022] Moderatör de yalnız kendi favorisini okur'
);
delete from public.favorites;
select tests.logout();
select is(
  (select count(*) from public.favorites), 2::bigint,
  '[SEC-022] Koşulsuz silme yalnız kendi favorisini çıkarır'
);

select * from finish();

rollback;
