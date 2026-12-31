-- KampüsMentör: günlük oyunlar.
--
-- Bulmacaların çekilmesi, kaydedilmesi, çözümün doğrulanması, günlük ödül ve
-- seri.

-- Zamanlanmış görev Edge Function'ı bununla çağırır; fonksiyonları `net`
-- şemasındadır.
create extension if not exists pg_net with schema extensions;


-- ---------------------------------------------------------------------------
-- Bulmacaların çekilmesi
-- ---------------------------------------------------------------------------

create function private.request_puzzles(p_date date)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_project_url text;
  v_cron_secret text;
begin
  -- Eksik bulmaca yoksa dışarıya istek gitmez.
  if not exists (
    select 1
    from public.games as game
    where game.is_active
      and not exists (
        select 1
        from public.daily_puzzles as puzzle
        where puzzle.game_id = game.id and puzzle.puzzle_date = p_date
      )
  ) then
    return;
  end if;

  select decrypted_secret into v_project_url
  from vault.decrypted_secrets
  where name = 'project_url';

  select decrypted_secret into v_cron_secret
  from vault.decrypted_secrets
  where name = 'cron_secret';

  if coalesce(v_project_url, '') = '' or coalesce(v_cron_secret, '') = '' then
    return;
  end if;

  -- Süre, Edge Function'ın kaynağı bekleyebileceği süreden uzundur.
  perform net.http_post(
    url := rtrim(v_project_url, '/') || '/functions/v1/fetch-daily-puzzles',
    body := jsonb_build_object('date', p_date),
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', v_cron_secret
    ),
    timeout_milliseconds := 30000
  );
end;
$$;

comment on function private.request_puzzles(date) is
  'Verilen günün eksik bulmacalarını Edge Function''dan ister; eksik ya da bağlantı bilgisi yoksa hiçbir şey yapmaz.';

-- pg_cron saatleri UTC'dir: 20.00 UTC, Türkiye'de 23.00'tür.
select cron.schedule(
  'fetch-tomorrow-puzzles',
  '0 20 * * *',
  'select private.request_puzzles(private.turkey_today() + 1)'
);

select cron.schedule(
  'fetch-missing-puzzles',
  '5 * * * *',
  'select private.request_puzzles(private.turkey_today())'
);

create function public.store_daily_puzzle(
  p_code text,
  p_date date,
  p_external_id text,
  p_difficulty text,
  p_puzzle_data jsonb,
  p_solution jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_game_id uuid;
  v_puzzle_id uuid;
begin
  select id into v_game_id from public.games where code = p_code;

  if not found then
    raise exception 'invalid_input';
  end if;

  insert into public.daily_puzzles (
    game_id, puzzle_date, external_id, difficulty, puzzle_data
  )
  values (v_game_id, p_date, p_external_id, p_difficulty, p_puzzle_data)
  on conflict (game_id, puzzle_date) do nothing
  returning id into v_puzzle_id;

  if v_puzzle_id is null then
    return;
  end if;

  insert into private.puzzle_solutions (puzzle_id, solution)
  values (v_puzzle_id, p_solution);
end;
$$;

comment on function public.store_daily_puzzle(text, date, text, text, jsonb, jsonb) is
  'Günün bulmacasını ve çözümünü birlikte kaydeder; kayıt varsa değiştirmez. Yalnız Edge Function çağırır.';


-- ---------------------------------------------------------------------------
-- Çözümün denetlenmesi
-- ---------------------------------------------------------------------------

-- Beklenen uzunlukta bir tam sayı dizisi mi?
create function private.is_solution_shape(p_solution jsonb, p_length integer)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
begin
  if p_solution is null
    or jsonb_typeof(p_solution) <> 'array'
    or jsonb_array_length(p_solution) <> p_length
  then
    return false;
  end if;

  if exists (
    select 1
    from jsonb_array_elements(p_solution) as element
    where jsonb_typeof(element) <> 'number'
  ) then
    return false;
  end if;

  return not exists (
    select 1
    from jsonb_array_elements_text(p_solution) as element
    where element::numeric % 1 <> 0
  );
end;
$$;

comment on function private.is_solution_shape(jsonb, integer) is
  'Gönderilen çözüm, istenen uzunlukta bir tam sayı dizisi mi?';

-- Verilen rakamlar korunmuş ve tahta çözümle aynı.
create function private.is_sudoku_solved(
  p_givens jsonb,
  p_solution jsonb,
  p_board jsonb
)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(p_board = p_solution, false)
    and not exists (
      select 1
      from jsonb_array_elements(p_givens) with ordinality as given (digit, position)
      where given.digit <> '0'
        and given.digit is distinct from p_board -> (given.position - 1)::integer
    );
$$;

comment on function private.is_sudoku_solved(jsonb, jsonb, jsonb) is
  'Tahta çözümle aynı ve verilen rakamları koruyor mu?';

-- Çözüm dizisiyle karşılaştırılmaz: kuralları sağlayan her diziliş doğrudur.
create function private.is_queensguard_solved(
  p_size integer,
  p_regions jsonb,
  p_crowns jsonb
)
returns boolean
language sql
immutable
set search_path = ''
as $$
  with crown as (
    select
      crown.position as row_number,
      crown.value::numeric as column_index
    from jsonb_array_elements_text(p_crowns) with ordinality as crown (value, position)
  ),
  placed as (
    select
      crown.row_number,
      crown.column_index,
      p_regions -> (
        (crown.row_number - 1) * p_size + crown.column_index
      )::integer as region
    from crown
    where crown.column_index between 0 and p_size - 1
  )
  select
    -- Satır başına bir taç vardır; tahtanın dışındaki taç sayılmaz.
    (select count(*) from placed) = p_size
    and (select count(distinct column_index) from placed) = p_size
    and (select count(distinct region) from placed) = p_size
    and (
      select count(distinct region)
      from jsonb_array_elements(p_regions) as region
    ) = p_size
    -- Sütunlar farklı olduğu için yalnız ardışık satırlardaki taçlar değebilir.
    and not exists (
      select 1
      from placed as upper_crown
      join placed as lower_crown
        on lower_crown.row_number = upper_crown.row_number + 1
      where abs(lower_crown.column_index - upper_crown.column_index) <= 1
    );
$$;

comment on function private.is_queensguard_solved(integer, jsonb, jsonb) is
  'Her satır, sütun ve bölgede tam bir taç var ve hiçbir iki taç komşu değil mi?';


-- ---------------------------------------------------------------------------
-- Oynama
-- ---------------------------------------------------------------------------

create function public.submit_game(p_puzzle_id uuid, p_solution jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_today date := private.turkey_today();
  v_puzzle public.daily_puzzles;
  v_game public.games;
  v_profile public.profiles;
  v_result jsonb;
  v_size integer;
  v_correct boolean;
  v_play_id uuid := gen_random_uuid();
  v_ledger_id uuid;
  v_rewarded_count integer;
  v_limit_reached boolean;
  v_reward integer := 0;
  v_streak integer;
  v_streak_days integer := private.setting('streak_days');
  v_streak_completed boolean := false;
  v_streak_bonus integer := 0;
begin
  select * into v_puzzle from public.daily_puzzles where id = p_puzzle_id;

  if not found then
    raise exception 'forbidden';
  end if;

  if v_puzzle.puzzle_date <> v_today then
    raise exception 'puzzle_expired';
  end if;

  -- Aynı kullanıcının gönderimleri sıraya girer; ödül, sınır ve seri aynı
  -- hâle göre iki kez hesaplanmaz.
  select * into v_profile
  from public.profiles
  where id = v_user
  for update;

  if not found then
    raise exception 'forbidden';
  end if;

  select result_snapshot into v_result
  from public.game_plays
  where user_id = v_user and puzzle_id = p_puzzle_id;

  if found then
    return v_result;
  end if;

  select * into strict v_game from public.games where id = v_puzzle.game_id;

  if not v_game.is_active then
    raise exception 'forbidden';
  end if;

  v_size := case
    when v_game.code = 'queensguard' then (v_puzzle.puzzle_data ->> 'size')::integer
    else jsonb_array_length(v_puzzle.puzzle_data -> 'givens')
  end;

  if not private.is_solution_shape(p_solution, v_size) then
    raise exception 'invalid_input';
  end if;

  if v_game.code = 'queensguard' then
    v_correct := private.is_queensguard_solved(
      v_size, v_puzzle.puzzle_data -> 'regions', p_solution
    );
  else
    v_correct := private.is_sudoku_solved(
      v_puzzle.puzzle_data -> 'givens',
      (
        select solution
        from private.puzzle_solutions
        where puzzle_id = p_puzzle_id
      ),
      p_solution
    );
  end if;

  if not v_correct then
    return jsonb_build_object('correct', false);
  end if;

  -- Günlük ödül
  select count(*)::integer into v_rewarded_count
  from public.game_plays as play
  join public.daily_puzzles as puzzle on puzzle.id = play.puzzle_id
  where play.user_id = v_user
    and play.rewarded
    and puzzle.puzzle_date = v_today;

  v_limit_reached :=
    v_rewarded_count >= private.setting('daily_game_reward_limit');

  if not v_limit_reached then
    v_reward := private.setting('game_reward');
    v_ledger_id := private.wallet_move(
      v_user, v_reward, 'game_reward', 'game_play', v_play_id, null
    );
  end if;

  -- Seri: yalnız günün ilk kazanılan bulmacası ilerletir.
  v_streak := v_profile.current_streak;

  if v_profile.last_play_date is distinct from v_today then
    v_streak := case
      when v_profile.last_play_date = v_today - 1 then v_streak + 1
      else 1
    end;

    if v_streak >= v_streak_days then
      v_streak := 0;
      v_streak_completed := true;
      v_streak_bonus := private.setting('streak_bonus');

      if v_streak_bonus > 0 then
        perform private.wallet_move(
          v_user, v_streak_bonus, 'streak_bonus', 'game_play', v_play_id, null
        );
        perform private.notify(
          v_user,
          'streak_bonus',
          jsonb_build_object('days', v_streak_days, 'amount', v_streak_bonus)
        );
      end if;
    end if;

    update public.profiles
    set current_streak = v_streak, last_play_date = v_today
    where id = v_user;
  end if;

  v_result := jsonb_build_object(
    'correct', true,
    'rewarded', v_ledger_id is not null,
    'reward_amount', v_reward,
    'limit_reached', v_limit_reached,
    'streak', v_streak,
    'streak_completed', v_streak_completed,
    'streak_bonus', v_streak_bonus,
    'streak_days', v_streak_days
  );

  insert into public.game_plays (
    id, user_id, puzzle_id, rewarded, ledger_id, result_snapshot
  )
  values (
    v_play_id, v_user, p_puzzle_id, v_ledger_id is not null, v_ledger_id,
    v_result
  );

  return v_result;
end;
$$;

comment on function public.submit_game(uuid, jsonb) is
  'Bugünün bulmacasının çözümünü denetler; doğruysa kazanmayı, ödülü ve seriyi yazar. Kazanılmış bulmacada ilk sonucu döner.';


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  private.request_puzzles(date),
  private.is_solution_shape(jsonb, integer),
  private.is_sudoku_solved(jsonb, jsonb, jsonb),
  private.is_queensguard_solved(integer, jsonb, jsonb),
  public.store_daily_puzzle(text, date, text, text, jsonb, jsonb),
  public.submit_game(uuid, jsonb)
from public, anon, authenticated, service_role;

grant execute on function
  public.store_daily_puzzle(text, date, text, text, jsonb, jsonb)
to service_role;

grant execute on function public.submit_game(uuid, jsonb) to authenticated;
