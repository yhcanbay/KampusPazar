-- Queensguard'ın etkinleştirilmesi.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(6);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

-- Uygulanmış bir migration'ın komutları.
create function pg_temp.migration(p_version text)
returns text[]
language sql
stable
as $$
  select statements from supabase_migrations.schema_migrations
  where version = p_version;
$$;

create function pg_temp.active_games()
returns text
language sql
stable
as $$
  select coalesce(string_agg(code, ', ' order by code), 'hiçbiri')
  from public.games
  where is_active;
$$;

create function pg_temp.apply(p_version text)
returns void
language plpgsql
as $$
declare
  v_statement text;
begin
  foreach v_statement in array pg_temp.migration(p_version) loop
    execute v_statement;
  end loop;
end;
$$;


-- ---------------------------------------------------------------------------
-- Etkinlik
-- ---------------------------------------------------------------------------

select is(
  pg_temp.active_games(), 'queensguard, sudoku, sudoku_mini',
  '[FR-060] Bütün migration''lardan sonra üç oyun da etkindir'
);

select matches(
  array_to_string(pg_temp.migration('20261227000200'), ';'),
  '\(''queensguard'', ''Queensguard'', ''[^'']+'', false\)',
  '[DM-GAMES] İlk veri Queensguard''ı pasif ekler'
);

update public.games set is_active = false;
select pg_temp.apply('20261231000400');
select is(
  pg_temp.active_games(), 'queensguard',
  '[DM-GAMES] Migration yalnız Queensguard''ın etkinliğini değiştirir'
);

select results_eq($$
  select name, source_path from public.games where code = 'queensguard'
$$, $$
  values ('Queensguard', '/games/queensguard/dailies/{tarih}.json')
$$, '[DM-GAMES] Oyunun adı ve kaynağı değişmez');


-- ---------------------------------------------------------------------------
-- Oynanma
-- ---------------------------------------------------------------------------

update public.games set is_active = true;

create temporary table ids (name text primary key, id uuid not null);
grant select on ids to public;

insert into ids values ('elif', tests.create_user(
  'p19.elif@ogr.ornekuni.edu.tr', 'Elif Aydın'
));

-- Her satırı bir bölge olan 10 × 10 tahta.
with puzzle as (
  insert into public.daily_puzzles
    (game_id, puzzle_date, external_id, difficulty, puzzle_data)
  select
    games.id,
    (private.clock_now() at time zone 'Europe/Istanbul')::date,
    'p19-deneme',
    'expert',
    jsonb_build_object('size', 10, 'regions', (
      select jsonb_agg(cell / 10 order by cell) from generate_series(0, 99) as cell
    ))
  from public.games
  where games.code = 'queensguard'
  returning id
), solution as (
  insert into private.puzzle_solutions (puzzle_id, solution)
  select id, '[3,0,6,4,7,5,2,8,1,9]' from puzzle
)
insert into ids select 'bulmaca', id from puzzle;

select tests.login((select id from ids where name = 'elif'));

select results_eq($$
  select games.code, daily_puzzles.puzzle_data ->> 'size'
  from public.daily_puzzles
  join public.games on games.id = daily_puzzles.game_id
  where daily_puzzles.id = (select id from ids where name = 'bulmaca')
$$, $$
  values ('queensguard', '10')
$$, '[FR-062] Öğrenci günün Queensguard bulmacasını okur');

select is(
  public.submit_game(
    (select id from ids where name = 'bulmaca'), '[3,0,6,4,7,5,2,8,1,9]'
  ) -> 'correct',
  'true', '[FR-062] Ekranın gönderdiği çözüm kabul edilir'
);

select tests.logout();

select * from finish();

rollback;
