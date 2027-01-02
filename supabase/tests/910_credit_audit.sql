-- Karma kredi senaryosu: dokuz adım sırayla çalışır, her adımdan sonra
-- Σ bakiye + Σ emanet = Σ üretilen − Σ yakılan eşitliği denetlenir.
-- Adımların kendi sonuçları da (bakiyeler, kesintiler, durumlar) doğrulanır.
-- Yardımcılar 000_setup.sql dosyasındadır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(41);


-- ---------------------------------------------------------------------------
-- Kurulum
-- ---------------------------------------------------------------------------

create function pg_temp.set_clock(p_at timestamptz)
returns void
language plpgsql
as $$
begin
  execute format(
    'create or replace function private.clock_now() returns timestamptz '
      'language sql stable set search_path = '''' as %L',
    format('select %L::timestamptz', p_at)
  );
end;
$$;

-- Türkiye'de verilen günün 14.30'u.
create function pg_temp.set_day(p_date date)
returns void
language sql
as $$
  select pg_temp.set_clock((p_date + time '14:30') at time zone 'Europe/Istanbul');
$$;

select pg_temp.set_clock('2026-12-20T11:30:00Z');

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

insert into people values
  ('elif', tests.create_user('elif.aydin@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('selin.koc@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('kerem.tunc@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('zeynep', tests.create_user('zeynep.kaya@ogr.ornekuni.edu.tr', 'Zeynep Kaya')),
  ('burak', tests.create_user(
    'burak.sen@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'ece.yildiz@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
  ));

create temporary table refs (name text primary key, id uuid not null);

grant select on refs to public;

create function pg_temp.id(p_name text)
returns uuid
language plpgsql
volatile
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
volatile
as $$
declare
  v_id uuid;
begin
  select refs.id into strict v_id from refs where refs.name = p_name;
  return v_id;
end;
$$;

-- Sorguyu bu kişinin oturumuyla çalıştırır, ilk değerini döner; p_ref
-- verilirse değeri o adla saklar.
create function pg_temp.run(p_who text, p_sql text, p_ref text default null)
returns text
language plpgsql
volatile
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.id(p_who));
  execute p_sql into v_result;
  perform tests.logout();

  if p_ref is not null then
    insert into refs values (p_ref, v_result::uuid);
  end if;

  return v_result;
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

create function pg_temp.listing(
  p_name text,
  p_owner text,
  p_type public.listing_type,
  p_price integer,
  p_capacity integer
)
returns void
language sql
as $$
  insert into refs values (
    p_name, tests.create_listing(pg_temp.id(p_owner), p_type, p_price, p_capacity)
  );
$$;

create function pg_temp.apply(p_ref text, p_who text, p_listing text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.apply_booking(%L, (select price from public.listings where id = %L), null)',
    pg_temp.ref(p_listing), pg_temp.ref(p_listing)
  ), p_ref);
$$;

-- Rezervasyon üzerinde çağrı: "accept_booking", "mark_delivered" gibi.
create function pg_temp.act(p_who text, p_function text, p_booking text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.%I(%L)::text', p_function, pg_temp.ref(p_booking)
  ));
$$;

-- "elif 38, selin 77" biçiminde bakiyeler.
create function pg_temp.balances(variadic p_names text[])
returns text
language sql
volatile
as $$
  select string_agg(people.name || ' ' || wallet.balance, ', ' order by item.position)
  from unnest(p_names) with ordinality as item (name, position)
  join people on people.name = item.name
  join public.wallets as wallet on wallet.user_id = people.id;
$$;

create function pg_temp.statuses(variadic p_refs text[])
returns text
language sql
volatile
as $$
  select string_agg(booking.status::text, ', ' order by item.position)
  from unnest(p_refs) with ordinality as item (name, position)
  join refs on refs.name = item.name
  join public.bookings as booking on booking.id = refs.id;
$$;

-- "dolaşımda, emanette, üretilen, yakılan" ve eşitliğin sonucu.
create function pg_temp.totals()
returns text
language sql
volatile
as $$
  select format(
    '%s, %s, %s, %s', circulating, held, minted, burned
  )
  from private.credit_totals();
$$;

create function pg_temp.balanced()
returns boolean
language sql
volatile
as $$
  select circulating + held = minted - burned from private.credit_totals();
$$;

-- Bulmacalar: Mini Sudoku tahtası ve çözümü.
create function pg_temp.digits(p_text text)
returns jsonb
language sql
immutable
as $$
  select jsonb_agg(digit::integer order by position)
  from string_to_table(regexp_replace(p_text, '[^0-9]', '', 'g'), null)
    with ordinality as item (digit, position);
$$;

-- Edge Function gibi `service_role` ile kaydeder.
create function pg_temp.store_mini(p_date date)
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'service_role', true);
  perform public.store_daily_puzzle(
    'sudoku_mini', p_date, 'sudoku_mini-' || p_date, 'easy',
    jsonb_build_object(
      'givens', pg_temp.digits('100406 / 050120 / 204060 / 060200 / 305010 / 012045')
    ),
    pg_temp.digits('123456 / 456123 / 234561 / 561234 / 345612 / 612345')
  );
  perform tests.logout();
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

-- Günü kurar, bulmacayı kaydeder ve kişi doğru çözümü gönderir.
create function pg_temp.win_mini(p_who text, p_date date)
returns jsonb
language plpgsql
as $$
declare
  v_puzzle uuid;
begin
  perform pg_temp.set_day(p_date);
  perform pg_temp.store_mini(p_date);

  select puzzle.id into strict v_puzzle
  from public.daily_puzzles as puzzle
  join public.games as game on game.id = puzzle.game_id
  where game.code = 'sudoku_mini' and puzzle.puzzle_date = p_date;

  return pg_temp.run(p_who, format(
    'select public.submit_game(%L, %L)::text', v_puzzle,
    pg_temp.digits('123456 / 456123 / 234561 / 561234 / 345612 / 612345')
  ))::jsonb;
end;
$$;

select ok(pg_temp.balanced(), 'Başlangıçta eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 1. Dört kullanıcı başlangıç bonusunu alır
-- ---------------------------------------------------------------------------

select pg_temp.run(name, 'select public.claim_signup_bonus()::text')
from (values ('elif'), ('selin'), ('kerem'), ('zeynep')) as item (name);

select is(
  pg_temp.balances('elif', 'selin', 'kerem', 'zeynep'),
  'elif 50, selin 50, kerem 50, zeynep 50',
  '1: dört kullanıcı 50 kredi alır'
);
select is(pg_temp.totals(), '200, 0, 200, 0', '1: toplamlar');
select ok(pg_temp.balanced(), '1: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 2. 30 kredilik teklife başvuru, kabul, teslim, onay
-- ---------------------------------------------------------------------------

select pg_temp.listing('teklif', 'selin', 'offer', 30, 3);
select pg_temp.apply('ilk', 'elif', 'teklif');

select ok(pg_temp.balanced(), '2: başvurudan sonra eşitlik sağlanır');

select pg_temp.act('selin', 'accept_booking', 'ilk');
select pg_temp.act('selin', 'mark_delivered', 'ilk');
select pg_temp.act('elif', 'confirm_received', 'ilk');

select is(
  pg_temp.balances('elif', 'selin'), 'elif 20, selin 77',
  '2: satıcıya 27 kredi geçer'
);
select is(pg_temp.totals(), '197, 0, 200, 3', '2: 3 kredi yakılır');
select ok(pg_temp.balanced(), '2: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 3. Aynı ilana ikinci başvuru reddedilir, üçüncüden vazgeçilir
-- ---------------------------------------------------------------------------

select pg_temp.apply('ikinci', 'kerem', 'teklif');
select pg_temp.apply('ucuncu', 'zeynep', 'teklif');

select is(pg_temp.totals(), '137, 60, 200, 3', '3: iki başvuru emanette');
select ok(pg_temp.balanced(), '3: başvurulardan sonra eşitlik sağlanır');

select pg_temp.act('selin', 'reject_booking', 'ikinci');
select pg_temp.act('zeynep', 'cancel_booking', 'ucuncu');

select is(
  pg_temp.statuses('ikinci', 'ucuncu') || ' / '
    || pg_temp.balances('kerem', 'zeynep'),
  'rejected, cancelled / kerem 50, zeynep 50',
  '3: iki başvuru da iade edilir'
);
select is(pg_temp.totals(), '197, 0, 200, 3', '3: toplamlar');
select ok(pg_temp.balanced(), '3: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 4. 20 kredilik talebe üç başvuru; biri kabul, ikisi kendiliğinden ret;
--    teslimden 49 saat sonra otomatik tamamlanma
-- ---------------------------------------------------------------------------

select pg_temp.listing('talep', 'kerem', 'request', 20, 1);
select pg_temp.apply('talep_elif', 'elif', 'talep');
select pg_temp.apply('talep_selin', 'selin', 'talep');
select pg_temp.apply('talep_zeynep', 'zeynep', 'talep');

select pg_temp.act('kerem', 'accept_booking', 'talep_elif');

select is(
  pg_temp.statuses('talep_elif', 'talep_selin', 'talep_zeynep'),
  'accepted, rejected, rejected',
  '4: biri kabul edilir, ikisi kendiliğinden reddedilir'
);
select is(pg_temp.totals(), '177, 20, 200, 3', '4: ilan sahibinin 20 kredisi emanette');
select ok(pg_temp.balanced(), '4: kabulden sonra eşitlik sağlanır');

select pg_temp.act('elif', 'mark_delivered', 'talep_elif');
select pg_temp.set_clock('2026-12-22T12:30:00Z');
select private.auto_complete_bookings();

select is(
  pg_temp.statuses('talep_elif') || ' / ' || pg_temp.balances('elif', 'kerem'),
  'completed / elif 38, kerem 30',
  '4: 49 saat sonra iş kendiliğinden tamamlanır, yardım edene 18 geçer'
);
select is(pg_temp.totals(), '195, 0, 200, 5', '4: 2 kredi yakılır');
select ok(pg_temp.balanced(), '4: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 5. İki itiraz: biri refunded, biri completed
-- ---------------------------------------------------------------------------

select pg_temp.listing('zeynep_teklif', 'zeynep', 'offer', 30, 3);
select pg_temp.apply('itiraz_elif', 'elif', 'zeynep_teklif');
select pg_temp.apply('itiraz_selin', 'selin', 'zeynep_teklif');

select pg_temp.act('zeynep', 'accept_booking', name)
from (values ('itiraz_elif'), ('itiraz_selin')) as item (name);
select pg_temp.act('zeynep', 'mark_delivered', name)
from (values ('itiraz_elif'), ('itiraz_selin')) as item (name);

select pg_temp.run(who, format(
  'select public.open_dispute(%L, %L)::text', pg_temp.ref(name), 'Eksik teslim'
))
from (values ('elif', 'itiraz_elif'), ('selin', 'itiraz_selin')) as item (who, name);

select ok(pg_temp.balanced(), '5: itirazlar açıkken eşitlik sağlanır');

select pg_temp.run('burak', format(
  'select public.resolve_dispute(%L, %L, %L)::text',
  pg_temp.ref('itiraz_elif'), 'refunded', 'Teslim eksik'
));
select pg_temp.run('burak', format(
  'select public.resolve_dispute(%L, %L, %L)::text',
  pg_temp.ref('itiraz_selin'), 'completed', 'Teslim yeterli'
));

select is(
  pg_temp.statuses('itiraz_elif', 'itiraz_selin') || ' / '
    || pg_temp.balances('elif', 'selin', 'zeynep'),
  'refunded, completed / elif 38, selin 47, zeynep 77',
  '5: iade edilen alıcıya döner, tamamlanan satıcıya geçer'
);
select is(pg_temp.totals(), '192, 0, 200, 8', '5: 3 kredi yakılır');
select ok(pg_temp.balanced(), '5: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 6. accepted işi olan kullanıcı askıya alınır; kredi iade edilir
-- ---------------------------------------------------------------------------

select pg_temp.apply('askida', 'kerem', 'teklif');
select pg_temp.act('selin', 'accept_booking', 'askida');

select is(pg_temp.totals(), '162, 30, 200, 8', '6: kabul edilen iş emanette');

select pg_temp.run('burak', format(
  'select public.set_user_suspension(%L, true)::text', pg_temp.id('kerem')
));

select is(
  pg_temp.statuses('askida') || ' / '
    || (select status::text from public.escrows where booking_id = pg_temp.ref('askida'))
    || ' / ' || pg_temp.balances('kerem', 'selin'),
  'cancelled / refunded / kerem 30, selin 47',
  '6: askı kabul edilmiş işi iptal eder, emanet iade edilir'
);
select is(pg_temp.totals(), '192, 0, 200, 8', '6: toplamlar');
select ok(pg_temp.balanced(), '6: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 7. Bulmaca kazanılır; yedinci ardışık günde seri bonusu
-- ---------------------------------------------------------------------------

select pg_temp.win_mini('elif', day::date)
from generate_series(date '2026-12-23', date '2026-12-28', interval '1 day') as day;

select is(pg_temp.balances('elif'), 'elif 50', '7: altı günde 12 kredi ödül');
select ok(pg_temp.balanced(), '7: altıncı günden sonra eşitlik sağlanır');

select is(
  pg_temp.win_mini('elif', '2026-12-29') ->> 'streak_bonus', '50',
  '7: yedinci ardışık gün seri bonusunu yazar'
);
select is(pg_temp.balances('elif'), 'elif 102', '7: ödül ve bonus bakiyeye eklenir');
select is(pg_temp.totals(), '256, 0, 264, 8', '7: 64 kredi üretilir');
select ok(pg_temp.balanced(), '7: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 8. Kesinti %10'dan %20'ye çıkar; önce açılan iş %10, sonra açılan %20
-- ---------------------------------------------------------------------------

select pg_temp.apply('eski_oran', 'elif', 'zeynep_teklif');

select pg_temp.run('ece', 'select public.update_economy_setting(''platform_fee_percent'', 20)::text');

select pg_temp.apply('yeni_oran', 'selin', 'zeynep_teklif');

select pg_temp.act('zeynep', 'accept_booking', name)
from (values ('eski_oran'), ('yeni_oran')) as item (name);
select pg_temp.act('zeynep', 'mark_delivered', name)
from (values ('eski_oran'), ('yeni_oran')) as item (name);
select pg_temp.act(who, 'confirm_received', name)
from (values ('elif', 'eski_oran'), ('selin', 'yeni_oran')) as item (who, name);

select is(
  (
    select string_agg(escrow.fee_amount::text, ', ' order by item.position)
    from unnest(array['eski_oran', 'yeni_oran']) with ordinality as item (name, position)
    join refs on refs.name = item.name
    join public.escrows as escrow on escrow.booking_id = refs.id
  ),
  '3, 6',
  '8: önce açılan iş %10, sonra açılan iş %20 kesintiyle biter'
);
select is(pg_temp.balances('zeynep'), 'zeynep 128', '8: satıcıya 27 ve 24 kredi geçer');
select is(pg_temp.totals(), '247, 0, 264, 17', '8: 9 kredi yakılır');
select ok(pg_temp.balanced(), '8: eşitlik sağlanır');


-- ---------------------------------------------------------------------------
-- 9. Admin bir kullanıcıya 25 ekler, birinden 5 çıkarır
-- ---------------------------------------------------------------------------

select pg_temp.run('ece', format(
  'select public.admin_adjust_balance(%L, 25, %L, %L)::text',
  pg_temp.id('kerem'), 'Destek düzeltmesi', gen_random_uuid()
));
select pg_temp.run('ece', format(
  'select public.admin_adjust_balance(%L, -5, %L, %L)::text',
  pg_temp.id('elif'), 'Hatalı ödül', gen_random_uuid()
));

select is(
  pg_temp.balances('elif', 'selin', 'kerem', 'zeynep'),
  'elif 67, selin 17, kerem 55, zeynep 128',
  '9: son bakiyeler'
);
select is(pg_temp.totals(), '267, 0, 289, 22', '9: 25 üretilir, 5 yakılır');
select ok(pg_temp.balanced(), '9: eşitlik sağlanır');

-- FR-024 AC1: bonus, oyun, tamamlanan, iade edilen ve itirazlı işlerden
-- oluşan senaryonun sonunda eşitlik.
select ok(
  pg_temp.balanced()
    and (select count(*) from public.escrows where status = 'held') = 0
    and (
      select sum(balance) from public.wallets
    ) = (select circulating from private.credit_totals()),
  'Senaryonun sonunda eşitlik sağlanır ve emanette kredi kalmaz'
);

select * from finish();

rollback;
