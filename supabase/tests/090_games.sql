-- Günlük oyunlar: bulmacaların istenmesi ve kaydedilmesi, çözümün doğrulanması,
-- günlük ödül ve seri.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(77);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

-- Queensguard, etkin olmayan oyunun örneğidir; gereken yerde açılır.
update public.games set is_active = false where code = 'queensguard';

insert into people values
  ('elif', tests.create_user('p12.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p12.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p12.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('deniz', tests.create_user('p12.deniz@ogr.ornekuni.edu.tr', 'Deniz Ak')),
  ('burak', tests.create_user(
    'p12.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('ayse', tests.create_user(
    'p12.ayse@ogr.ornekuni.edu.tr', 'Ayşe Er', '{student,admin}'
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

-- "530 / 600" yazımını [5,3,0,6,0,0] dizisine çevirir.
create function pg_temp.digits(p_text text)
returns jsonb
language sql
immutable
as $$
  select jsonb_agg(digit::integer order by position)
  from string_to_table(regexp_replace(p_text, '[^0-9]', '', 'g'), null)
    with ordinality as item (digit, position);
$$;

create temporary table boards (name text primary key, cells jsonb not null);

insert into boards values
  ('sudoku', pg_temp.digits(
    '530070000 / 600195000 / 098000060 / 800060003 / 400803001 / 700020006 / 060000280 / 000419005 / 000080079'
  )),
  ('sudoku_cozum', pg_temp.digits(
    '534678912 / 672195348 / 198342567 / 859761423 / 426853791 / 713924856 / 961537284 / 287419635 / 345286179'
  )),
  ('mini', pg_temp.digits('100406 / 050120 / 204060 / 060200 / 305010 / 012045')),
  ('mini_cozum', pg_temp.digits('123456 / 456123 / 234561 / 561234 / 345612 / 612345')),
  -- Her satır bir bölgedir.
  ('bolgeler', (
    select jsonb_agg(position / 10 order by position)
    from generate_series(0, 99) as position
  )),
  ('taclar', '[3,0,6,4,7,5,2,8,1,9]');

insert into boards
select 'sudoku_yanlis', jsonb_set(cells, '{80}', '1')
from boards where name = 'sudoku_cozum';

create function pg_temp.board(p_name text)
returns jsonb
language plpgsql
stable
as $$
declare
  v_cells jsonb;
begin
  select cells into strict v_cells from boards where name = p_name;
  return v_cells;
end;
$$;

-- Edge Function gibi `service_role` ile kaydeder.
create function pg_temp.store(p_code text, p_date date, p_difficulty text default 'easy')
returns void
language plpgsql
as $$
begin
  perform set_config('role', 'service_role', true);
  perform public.store_daily_puzzle(
    p_code, p_date, p_code || '-' || p_date, p_difficulty,
    case p_code
      when 'sudoku' then jsonb_build_object('givens', pg_temp.board('sudoku'))
      when 'sudoku_mini' then jsonb_build_object('givens', pg_temp.board('mini'))
      else jsonb_build_object('size', 10, 'regions', pg_temp.board('bolgeler'))
    end,
    case p_code
      when 'sudoku' then pg_temp.board('sudoku_cozum')
      when 'sudoku_mini' then pg_temp.board('mini_cozum')
      else pg_temp.board('taclar')
    end
  );
  perform tests.logout();
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

grant select on boards to public;

create function pg_temp.puzzle(p_code text, p_date date)
returns uuid
language plpgsql
stable
as $$
declare
  v_id uuid;
begin
  select puzzle.id into strict v_id
  from public.daily_puzzles as puzzle
  join public.games as game on game.id = puzzle.game_id
  where game.code = p_code and puzzle.puzzle_date = p_date;
  return v_id;
end;
$$;

create function pg_temp.submit(p_who text, p_code text, p_date date, p_board jsonb)
returns jsonb
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.submit_game(%L, %L)', pg_temp.puzzle(p_code, p_date), p_board
  ))::jsonb;
$$;

-- Oyunun doğru çözümünü gönderir.
create function pg_temp.win(p_who text, p_code text, p_date date)
returns jsonb
language sql
as $$
  select pg_temp.submit(p_who, p_code, p_date, pg_temp.board(case p_code
    when 'sudoku' then 'sudoku_cozum'
    when 'sudoku_mini' then 'mini_cozum'
    else 'taclar'
  end));
$$;

create function pg_temp.set_setting(p_key text, p_value integer)
returns void
language sql
as $$
  update public.economy_settings set value = p_value where key = p_key;
$$;

create function pg_temp.set_streak(p_who text, p_streak integer, p_last date)
returns void
language sql
as $$
  update public.profiles
  set current_streak = p_streak, last_play_date = p_last
  where id = pg_temp.person(p_who);
$$;

-- "7, 2026-12-20"
create function pg_temp.streak(p_who text)
returns text
language sql
stable
as $$
  select current_streak || ', ' || coalesce(last_play_date::text, '-')
  from public.profiles
  where id = pg_temp.person(p_who);
$$;

create function pg_temp.balance(p_who text)
returns integer
language sql
stable
as $$
  select balance from public.wallets where user_id = pg_temp.person(p_who);
$$;

-- Kişinin defter satırları: "game_reward 2, streak_bonus 50"
create function pg_temp.ledger(p_who text)
returns text
language sql
stable
as $$
  select coalesce(
    string_agg(type || ' ' || amount, ', ' order by created_at, type::text), '-'
  )
  from public.point_ledger
  where user_id = pg_temp.person(p_who);
$$;

create function pg_temp.play_count(p_who text)
returns integer
language sql
stable
as $$
  select count(*)::integer from public.game_plays where user_id = pg_temp.person(p_who);
$$;


-- ---------------------------------------------------------------------------
-- Bulmacaların kaydedilmesi
-- ---------------------------------------------------------------------------

select pg_temp.set_day('2026-12-20');

select pg_temp.store('sudoku', '2026-12-20', 'medium');
select pg_temp.store('sudoku_mini', '2026-12-20');

select results_eq($$
  select puzzle.external_id, puzzle.difficulty, puzzle.puzzle_data, solution.solution
  from public.daily_puzzles as puzzle
  join private.puzzle_solutions as solution on solution.puzzle_id = puzzle.id
  where puzzle.id = pg_temp.puzzle('sudoku', '2026-12-20')
$$, $$
  values (
    'sudoku-2026-12-20', 'medium',
    jsonb_build_object('givens', pg_temp.board('sudoku')),
    pg_temp.board('sudoku_cozum')
  )
$$, 'Bulmaca ve çözümü birlikte kaydedilir');

select pg_temp.store('sudoku', '2026-12-20', 'hard');

select results_eq($$
  select count(*)::integer, min(puzzle.difficulty), count(solution.id)::integer
  from public.daily_puzzles as puzzle
  join public.games as game on game.id = puzzle.game_id
  left join private.puzzle_solutions as solution on solution.puzzle_id = puzzle.id
  where game.code = 'sudoku' and puzzle.puzzle_date = '2026-12-20'
$$, $$
  values (1, 'medium', 1)
$$, '[FR-060 AC1] Aynı gün ikinci kayıt yeni bulmaca eklemez, var olanı değiştirmez');

select throws_ok($$
  select public.store_daily_puzzle('satranc', '2026-12-20', 'x', 'easy', '{}', '[]')
$$, 'P0001', 'invalid_input', 'Bilinmeyen oyunun bulmacası kaydedilmez');

select throws_ok($$
  select pg_temp.run('ayse', $q$
    select public.store_daily_puzzle('sudoku', '2026-12-22', 'x', 'easy', '{}', '[]')
  $q$)
$$, '42501', null, 'Admin bile istemciden bulmaca kaydedemez');

select throws_ok($$
  select pg_temp.run('ayse', 'select private.request_puzzles(''2026-12-22'')')
$$, '42501', null, 'İstemci bulmaca isteği gönderemez');


-- ---------------------------------------------------------------------------
-- Bulmacaların görünmesi
-- ---------------------------------------------------------------------------

select pg_temp.store('sudoku', '2026-12-21');

create function pg_temp.visible_days(p_who text)
returns text
language sql
as $$
  select pg_temp.run(p_who, $q$
    select string_agg(puzzle_date::text, ', ' order by puzzle_date)
    from public.daily_puzzles
    where game_id = (select id from public.games where code = 'sudoku')
      and puzzle_date between '2026-12-20' and '2026-12-21'
  $q$);
$$;

select pg_temp.set_clock('2026-12-20T20:30:00Z');

select is(
  pg_temp.visible_days('elif'), '2026-12-20',
  '[FR-060 AC3] 23.30''da ertesi günün bulmacası görünmez'
);

select pg_temp.set_clock('2026-12-20T20:59:59Z');

select is(
  pg_temp.visible_days('ayse'), '2026-12-20',
  '[FR-060 AC3] Admin de gece yarısından önce göremez'
);

select pg_temp.set_clock('2026-12-20T21:00:00Z');

select is(
  pg_temp.visible_days('elif'), '2026-12-20, 2026-12-21',
  '[FR-060 AC3] 00.00''da görünür'
);

select pg_temp.set_day('2026-12-20');

select is(
  pg_temp.run('elif', $$
    select string_agg(distinct key, ', ' order by key)
    from public.daily_puzzles,
      jsonb_object_keys(to_jsonb(daily_puzzles) || puzzle_data) as key
    where puzzle_date = '2026-12-20'
  $$),
  'created_at, difficulty, external_id, game_id, givens, id, puzzle_data, puzzle_date',
  '[FR-061 AC1] İstemcinin aldığı bulmacada çözüm yoktur'
);

select throws_ok(
  format('select pg_temp.run(%L, ''select count(*) from private.puzzle_solutions'')', who),
  '42501', null, '[FR-061 AC2, T11] Çözüm tablosu okunamaz: ' || who
)
from unnest('{elif,burak,ayse}'::text[]) as who;


-- ---------------------------------------------------------------------------
-- Bulmacaların istenmesi
-- ---------------------------------------------------------------------------

delete from vault.secrets where name in ('project_url', 'cron_secret');

create temporary table queue_start as
select coalesce(max(id), 0) as id from net.http_request_queue;

create function pg_temp.request_count()
returns integer
language sql
as $$
  select count(*)::integer from net.http_request_queue
  where id > (select id from queue_start);
$$;

select private.request_puzzles('2026-12-22');

select is(pg_temp.request_count(), 0, 'Bağlantı bilgisi girilmemişse istek gönderilmez');

select vault.create_secret('https://proje.test/', 'project_url');
select private.request_puzzles('2026-12-22');

select is(pg_temp.request_count(), 0, 'Gizli değer eksikse istek gönderilmez');

delete from vault.secrets where name = 'project_url';
select vault.create_secret('gizli-deneme', 'cron_secret');
select private.request_puzzles('2026-12-22');

select is(pg_temp.request_count(), 0, 'Proje adresi eksikse istek gönderilmez');

select vault.create_secret('https://proje.test/', 'project_url');
select private.request_puzzles('2026-12-22');

select results_eq($$
  select
    method::text, url, headers ->> 'x-cron-secret',
    convert_from(body, 'UTF8')::jsonb, timeout_milliseconds
  from net.http_request_queue
  where id > (select id from queue_start)
$$, $$
  values (
    'POST', 'https://proje.test/functions/v1/fetch-daily-puzzles', 'gizli-deneme',
    '{"date": "2026-12-22"}'::jsonb, 30000
  )
$$, 'Eksik günün isteği adres, tarih ve gizli değerle gönderilir');

select pg_temp.store('sudoku', '2026-12-22');
select private.request_puzzles('2026-12-22');

select is(pg_temp.request_count(), 2, '[FR-060 AC6] Bir bulmaca eksikken yeniden istenir');

select pg_temp.store('sudoku_mini', '2026-12-22');
select private.request_puzzles('2026-12-22');

select is(
  pg_temp.request_count(), 2,
  '[FR-060 AC5, AC6] Etkin oyunların hepsinin bulmacası varken istek gönderilmez; etkin olmayan oyun aranmaz'
);

update public.games set is_active = true where code = 'queensguard';
select private.request_puzzles('2026-12-22');

select is(pg_temp.request_count(), 3, 'Etkinleşen oyunun bulmacası istenir');

update public.games set is_active = false where code = 'queensguard';

select results_eq($$
  select jobname::text, schedule, command, active from cron.job
  where command like '%request_puzzles%'
  order by jobname::text
$$, $$
  values
    ('fetch-missing-puzzles', '5 * * * *',
      'select private.request_puzzles(private.turkey_today())', true),
    ('fetch-tomorrow-puzzles', '0 20 * * *',
      'select private.request_puzzles(private.turkey_today() + 1)', true)
$$, '[FR-060] Yarının bulmacaları 23.00''te, bugünün eksikleri her saat istenir');


-- ---------------------------------------------------------------------------
-- Çözümün denetlenmesi
-- ---------------------------------------------------------------------------

select is(
  private.is_sudoku_solved('[1,0]', '[2,3]', '[2,3]'), false,
  'Çözümle aynı olsa da verilen rakamı değiştiren tahta kabul edilmez'
);

select is(
  private.is_sudoku_solved('[1,0]', null, '[1,2]'), false,
  'Çözümü kayıtlı olmayan bulmaca kazanılamaz'
);

-- Bölgeler satırlardır; yalnız sütun ve komşuluk kuralı sınanır.
select is(
  private.is_queensguard_solved(10, pg_temp.board('bolgeler'), crowns::jsonb),
  expected, message
)
from (values
  ('[3,0,6,4,7,5,2,8,1,9]', true, 'Queensguard: kuralları sağlayan diziliş'),
  ('[0,2,4,6,8,1,3,5,7,9]', true, 'Queensguard: kaynaktaki çözümden farklı ama kurallı diziliş'),
  ('[3,0,6,5,7,4,2,8,1,9]', false, '[FR-062 AC2] Queensguard: çapraz komşu iki taç'),
  ('[3,0,6,4,7,5,2,8,1,3]', false, 'Queensguard: aynı sütunda iki taç'),
  ('[3,0,6,4,7,5,2,8,1,10]', false, 'Queensguard: tahtanın dışında taç'),
  ('[3,0,6,4,7,5,2,8,1,-1]', false, 'Queensguard: eksi sütun')
) as test (crowns, expected, message);

-- 5 × 5: ilk iki satır tek bölge, son satır ikiye bölünmüş.
select is(
  private.is_queensguard_solved(
    5, pg_temp.digits('00000 / 00000 / 11111 / 22222 / 33344'), '[0,2,4,1,3]'
  ),
  false, 'Queensguard: bir bölgede iki taç, bir bölgede hiç taç yok'
);

-- Tahtanın dışındaki sütun, komşu satırın hücresi gibi okunmamalıdır.
select is(
  private.is_queensguard_solved(5, pg_temp.digits(regions), crowns::jsonb),
  false, message
)
from (values
  ('00000 / 11112 / 22222 / 33333 / 44444', '[1,3,-1,2,4]',
    'Queensguard: eksi sütun üst satıra kaymaz'),
  ('00000 / 11111 / 22222 / 23333 / 44444', '[1,3,5,2,4]',
    'Queensguard: fazla sütun alt satıra kaymaz')
) as test (regions, crowns, message);


-- ---------------------------------------------------------------------------
-- Oynama
-- ---------------------------------------------------------------------------

select throws_ok(
  format('select public.submit_game(%L, ''[]'')', gen_random_uuid()),
  'P0001', 'forbidden', 'Olmayan bulmaca oynanamaz'
);

select tests.login_anon();
select throws_ok(
  $$select public.submit_game('00000000-0000-4000-8000-000000000000', '[]')$$,
  '42501', null, 'Oturumsuz oynanamaz'
);
select tests.logout();

select throws_ok(
  format(
    'select pg_temp.submit(''elif'', ''sudoku'', ''2026-12-20'', %L)', board
  ),
  'P0001', 'invalid_input', 'Geçersiz çözüm: ' || message
)
from (values
  (pg_temp.board('sudoku_cozum') - 80, 'eksik hücre'),
  (pg_temp.board('sudoku_cozum') || '1', 'fazla hücre'),
  (jsonb_set(pg_temp.board('sudoku_cozum'), '{80}', '"9"'), 'metin'),
  (jsonb_set(pg_temp.board('sudoku_cozum'), '{80}', '9.5'), 'kesirli sayı'),
  ('{"cells": []}', 'nesne'),
  ('null', 'boş değer')
) as test (board, message);

select is(
  pg_temp.submit('elif', 'sudoku', '2026-12-20', pg_temp.board('sudoku_yanlis')),
  '{"correct": false}', '[FR-062 AC1] Tek hücresi yanlış çözüm kabul edilmez'
);

select results_eq($$
  select pg_temp.play_count('elif'), pg_temp.ledger('elif'), pg_temp.streak('elif')
$$, $$
  values (0, '-', '0, -')
$$, '[FR-062 AC1] Yanlış çözüm kayıt, ödül ve seri oluşturmaz');

select is(
  pg_temp.win('elif', 'sudoku', '2026-12-20'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 1, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  '[FR-062 AC3] Yanlıştan sonra gönderilen doğru çözüm tam ödül alır'
);

select results_eq($$
  select
    play.rewarded, ledger.type::text, ledger.amount, ledger.ref_type,
    ledger.ref_id = play.id, play.result_snapshot ->> 'reward_amount',
    pg_temp.balance('elif'), pg_temp.streak('elif')
  from public.game_plays as play
  join public.point_ledger as ledger on ledger.id = play.ledger_id
  where play.user_id = pg_temp.person('elif')
$$, $$
  values (true, 'game_reward', 2, 'game_play', true, '2', 2, '1, 2026-12-20')
$$, 'Kazanma, ödülün defter satırı ve seri birlikte yazılır');

-- 40 dakika sonra
select pg_temp.set_clock('2026-12-20T12:10:00Z');

select is(
  pg_temp.win('kerem', 'sudoku', '2026-12-20') ->> 'reward_amount', '2',
  '[FR-063 AC1] Geç kazanılan bulmacanın ödülü aynıdır'
);

select is(
  pg_temp.win('elif', 'sudoku_mini', '2026-12-20'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 1, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  '[FR-064 AC2] Aynı günün ikinci bulmacası seriyi artırmaz'
);

-- Arada başka oyun kazanıldı; ayarlar da değişiyor.
select pg_temp.set_setting('game_reward', 5);
select pg_temp.set_setting('streak_days', 30);

select is(
  pg_temp.win('elif', 'sudoku', '2026-12-20'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 1, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  '[FR-062 AC6] Kazanılmış bulmacanın yeniden gönderimi ilk yanıtı döner'
);

select is(
  pg_temp.submit('elif', 'sudoku', '2026-12-20', pg_temp.board('sudoku_yanlis')) ->> 'correct',
  'true', 'Kazanılmış bulmacada gönderilen çözüme bakılmaz'
);

select results_eq($$
  select pg_temp.play_count('elif'), pg_temp.ledger('elif'), pg_temp.balance('elif'),
    pg_temp.streak('elif')
$$, $$
  values (2, 'game_reward 2, game_reward 2', 4, '1, 2026-12-20')
$$, '[FR-063 AC3] Yeniden gönderim ödül ve seri yazmaz');

select pg_temp.set_setting('game_reward', 2);
select pg_temp.set_setting('streak_days', 7);

-- Gece yarısı
select pg_temp.set_clock('2026-12-20T20:59:59Z');

select is(
  pg_temp.win('selin', 'sudoku', '2026-12-20') ->> 'correct', 'true',
  '23.59.59''da bugünün bulmacası kabul edilir'
);

select throws_ok(
  $$select pg_temp.win('selin', 'sudoku', '2026-12-21')$$,
  'P0001', 'puzzle_expired', 'Yarının bulmacası oynanamaz'
);

select pg_temp.set_clock('2026-12-20T21:01:00Z');

select throws_ok(
  $$select pg_temp.win('deniz', 'sudoku', '2026-12-20')$$,
  'P0001', 'puzzle_expired',
  '[FR-060 AC4] 00.01''de önceki günün doğru çözümü reddedilir'
);

select results_eq($$
  select pg_temp.play_count('deniz'), pg_temp.ledger('deniz'), pg_temp.streak('deniz')
$$, $$
  values (0, '-', '0, -')
$$, '[FR-060 AC4] Reddedilen çözüm ödül yazmaz ve seriyi ilerletmez');

select throws_ok(
  $$select pg_temp.win('elif', 'sudoku', '2026-12-20')$$,
  'P0001', 'puzzle_expired',
  '[FR-062] Önceki günün kazanılmış bulmacası da yeniden gönderilemez'
);


-- ---------------------------------------------------------------------------
-- Etkin olmayan oyun
-- ---------------------------------------------------------------------------

select pg_temp.set_day('2026-12-20');
select pg_temp.store('queensguard', '2026-12-20', 'expert');

select throws_ok(
  $$select pg_temp.win('elif', 'queensguard', '2026-12-20')$$,
  'P0001', 'forbidden', '[FR-060 AC5] Etkin olmayan oyun oynanamaz'
);

update public.games set is_active = true where code = 'queensguard';

select throws_ok(
  $$select pg_temp.submit('elif', 'queensguard', '2026-12-20', '[3,0,6]')$$,
  'P0001', 'invalid_input', 'Queensguard çözümü tahta boyu kadar olmalıdır'
);

select is(
  pg_temp.submit('elif', 'queensguard', '2026-12-20', '[3,0,6,5,7,4,2,8,1,9]'),
  '{"correct": false}', '[FR-062 AC2] Çapraz komşu taçlar kabul edilmez'
);

select is(
  pg_temp.submit('elif', 'queensguard', '2026-12-20', '[0,2,4,6,8,1,3,5,7,9]') ->> 'correct',
  'true', 'Queensguard kurallarla doğrulanır'
);

update public.games set is_active = false where code = 'queensguard';

select is(
  pg_temp.win('elif', 'queensguard', '2026-12-20') ->> 'correct', 'true',
  'Kazanıldıktan sonra kapatılan oyun ilk yanıtı döner'
);


-- ---------------------------------------------------------------------------
-- Günlük ödül sınırı ve ayarlar
-- ---------------------------------------------------------------------------

update public.games set is_active = true where code = 'queensguard';
select pg_temp.set_setting('daily_game_reward_limit', 2);

select pg_temp.win('deniz', 'sudoku', '2026-12-20');

-- [FR-023 AC1] İlk ödülden sonra admin ödülü değiştirir.
select pg_temp.run('ayse', 'select public.update_economy_setting(''game_reward'', 3)');

select is(
  pg_temp.win('deniz', 'sudoku_mini', '2026-12-20') ->> 'reward_amount', '3',
  '[FR-023 AC1] Yeni ödül sonraki bulmacada geçerlidir'
);

select is(
  pg_temp.ledger('deniz'), 'game_reward 2, game_reward 3',
  '[FR-023 AC1] Eski defter satırı değişmez'
);

select is(
  pg_temp.win('deniz', 'queensguard', '2026-12-20'),
  '{"correct": true, "rewarded": false, "reward_amount": 0, "limit_reached": true,
    "streak": 1, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  '[FR-063 AC2] Sınır dolunca kazanılan bulmaca ödül getirmez'
);

select results_eq($$
  select rewarded, ledger_id
  from public.game_plays
  where user_id = pg_temp.person('deniz')
    and puzzle_id = pg_temp.puzzle('queensguard', '2026-12-20')
$$, $$
  values (false, null::uuid)
$$, '[FR-063 AC2] Ödülsüz kazanma rewarded = false ile kaydedilir');

select pg_temp.set_day('2026-12-21');

select is(
  pg_temp.win('deniz', 'sudoku', '2026-12-21') ->> 'rewarded', 'true',
  'Ertesi gün sınır yeniden başlar'
);

select pg_temp.set_setting('daily_game_reward_limit', 3);
select pg_temp.set_setting('game_reward', 0);

select is(
  pg_temp.win('kerem', 'sudoku', '2026-12-21'),
  '{"correct": true, "rewarded": false, "reward_amount": 0, "limit_reached": false,
    "streak": 2, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  'Ödül 0 iken kazanma ödülsüzdür, seri yine ilerler'
);

select is(pg_temp.ledger('kerem'), 'game_reward 2', 'Ödül 0 iken defter satırı yazılmaz');

select pg_temp.set_setting('game_reward', 2);
select pg_temp.set_setting('daily_game_reward_limit', 1);
select pg_temp.store('sudoku_mini', '2026-12-21');

select is(
  pg_temp.win('kerem', 'sudoku_mini', '2026-12-21') ->> 'rewarded', 'true',
  'Ödülsüz kazanılan bulmaca günlük sınırdan düşmez'
);

select pg_temp.set_setting('daily_game_reward_limit', 3);


-- ---------------------------------------------------------------------------
-- Seri
-- ---------------------------------------------------------------------------

select pg_temp.set_day('2026-12-22');
select pg_temp.set_streak('burak', 6, '2026-12-21');

select is(
  pg_temp.win('burak', 'sudoku', '2026-12-22'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 0, "streak_completed": true, "streak_bonus": 50, "streak_days": 7}',
  '[FR-064 AC1] Yedinci günde seri tamamlanır'
);

select results_eq($$
  select pg_temp.ledger('burak'), pg_temp.balance('burak'), pg_temp.streak('burak')
$$, $$
  values ('game_reward 2, streak_bonus 50', 52, '0, 2026-12-22')
$$, '[FR-064 AC1] Ödül ve bonus ayrı satırlardır, sayaç sıfırlanır');

select results_eq($$
  select type::text, payload from public.notifications
  where user_id = pg_temp.person('burak')
$$, $$
  values ('streak_bonus', '{"days": 7, "amount": 50}'::jsonb)
$$, 'Seri bonusu bildirilir');

select is(
  pg_temp.win('burak', 'sudoku_mini', '2026-12-22'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 0, "streak_completed": false, "streak_bonus": 0, "streak_days": 7}',
  'Serinin tamamlandığı gün ikinci bulmaca yeni seri başlatmaz'
);

select is(pg_temp.streak('burak'), '0, 2026-12-22', 'Sayaç gün sonuna kadar 0 kalır');

select pg_temp.set_streak('burak', 0, '2026-12-21');
delete from public.game_plays where user_id = pg_temp.person('burak');

select is(
  pg_temp.win('burak', 'sudoku', '2026-12-22') ->> 'streak', '1',
  'Serinin tamamlandığı günün ertesinde yeni seri 1''den başlar'
);

select pg_temp.set_streak('selin', 4, '2026-12-20');

select is(
  pg_temp.win('selin', 'sudoku', '2026-12-22') ->> 'streak', '1',
  '[FR-064 AC3] Bir gün oynamayan kullanıcının serisi 1''den başlar'
);

-- Bonus 0 ve kısaltılmış seri
select pg_temp.set_setting('streak_bonus', 0);
select pg_temp.set_setting('streak_days', 3);
select pg_temp.set_streak('kerem', 5, '2026-12-21');

select is(
  pg_temp.win('kerem', 'sudoku', '2026-12-22'),
  '{"correct": true, "rewarded": true, "reward_amount": 2, "limit_reached": false,
    "streak": 0, "streak_completed": true, "streak_bonus": 0, "streak_days": 3}',
  'Kısaltılan seri, sonraki kazanmada tamamlanır'
);

select results_eq($$
  select pg_temp.ledger('kerem'),
    (select count(*)::integer from public.notifications
      where user_id = pg_temp.person('kerem'))
$$, $$
  values ('game_reward 2, game_reward 2, game_reward 2', 0)
$$, 'Bonus 0 iken defter satırı ve bildirim yazılmaz');

select pg_temp.set_setting('streak_bonus', 50);
select pg_temp.set_setting('streak_days', 7);


-- ---------------------------------------------------------------------------
-- Kredi sınırı
-- ---------------------------------------------------------------------------

-- Ödül sığar, bonus sığmaz.
select tests.set_balance(pg_temp.person('ayse'), 2147483600);
select pg_temp.set_streak('ayse', 6, '2026-12-21');

select throws_ok(
  $$select pg_temp.win('ayse', 'sudoku', '2026-12-22')$$,
  'P0001', 'credit_limit_exceeded', 'Bakiye sınırını aşan kazanma reddedilir'
);

select results_eq($$
  select pg_temp.balance('ayse'), pg_temp.play_count('ayse'), pg_temp.ledger('ayse'),
    pg_temp.streak('ayse')
$$, $$
  values (2147483600, 0, '-', '6, 2026-12-21')
$$, 'Reddedilen kazanmanın bütün yazdıkları geri alınır');

select * from finish();

rollback;
