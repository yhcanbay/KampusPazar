-- Yetki matrisi: T1–T39 senaryoları ve uygulama tablolarının varlığı.
--
-- Her senaryo kendi kurulumunu bir PL/pgSQL istisna bloğunda yapar, eylemi
-- satırda yazan rol ve kimlikle çalıştırır, sonucu ve korunacak verinin önceki
-- ve sonraki hâlini değişkenlerde tutar, sonra bloğu geri alır. Doğrulamalar
-- geri almadan sonra yapılır; böylece bir senaryo ötekinin verisini görmez ve
-- pgTAP'ın sayacı bozulmaz. Yardımcılar 000_setup.sql dosyasındadır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(92);


-- ---------------------------------------------------------------------------
-- Ortak kurulum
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

select pg_temp.set_clock('2026-12-20T11:30:00Z');

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

-- E, S, U, M, N, A, B. Her senaryonun bloğunda yeniden oluşturulur.
create function pg_temp.setup()
returns void
language sql
as $$
  insert into people values
    ('E', tests.create_user('elif.aydin@ogr.ornekuni.edu.tr', 'Elif Aydın')),
    ('S', tests.create_user('selin.koc@ogr.ornekuni.edu.tr', 'Selin Koç')),
    ('U', tests.create_user('kerem.tunc@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
    ('M', tests.create_user(
      'burak.sen@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
    )),
    ('N', tests.create_user(
      'can.demir@ogr.ornekuni.edu.tr', 'Can Demir', '{student,moderator}'
    )),
    ('A', tests.create_user(
      'ece.yildiz@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
    )),
    ('B', tests.create_user(
      'derya.ucar@ogr.ornekuni.edu.tr', 'Derya Uçar', '{student,admin}'
    ));
$$;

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

-- Sorguyu bu kişinin oturumuyla çalıştırır. 'anon' oturumsuzdur.
-- Sonuç: state (SQLSTATE), msg, rows (okunan ya da değişen satır), data.
create function pg_temp.try(p_who text, p_sql text)
returns jsonb
language plpgsql
as $$
declare
  v_kind text := lower(split_part(btrim(p_sql), ' ', 1));
  v_data jsonb;
  v_rows bigint;
begin
  if p_who = 'anon' then
    perform tests.login_anon();
  else
    perform tests.login(pg_temp.id(p_who));
  end if;

  begin
    if v_kind in ('update', 'delete', 'insert') then
      execute p_sql;
      get diagnostics v_rows = row_count;
    else
      execute format(
        'select coalesce(jsonb_agg(to_jsonb(q)), ''[]''::jsonb) from (%s) as q',
        p_sql
      ) into v_data;
      v_rows := jsonb_array_length(v_data);
    end if;
  exception
    when others then
      perform tests.logout();
      return jsonb_build_object('state', sqlstate, 'msg', sqlerrm);
  end;

  perform tests.logout();
  return jsonb_build_object('state', '00000', 'rows', v_rows, 'data', v_data);
end;
$$;

-- Hata sonucu: "P0001/forbidden" gibi; başarıda "00000".
create function pg_temp.outcome(p_result jsonb)
returns text
language sql
immutable
as $$
  select case
    when p_result ->> 'state' = '00000' then '00000'
    when p_result ->> 'state' = 'P0001' then 'P0001/' || (p_result ->> 'msg')
    else p_result ->> 'state'
  end;
$$;

-- Korunacak verinin o anki hâli; veritabanı sahibiyle okunur.
create function pg_temp.snap(p_sql text)
returns jsonb
language plpgsql
as $$
declare
  v_data jsonb;
begin
  execute format(
    'select coalesce(jsonb_agg(to_jsonb(q)), ''[]''::jsonb) from (%s) as q', p_sql
  ) into v_data;
  return v_data;
end;
$$;

create function pg_temp.as_user(p_name text, p_sql text)
returns text
language plpgsql
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.id(p_name));
  execute p_sql into v_result;
  perform tests.logout();
  return v_result;
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

create function pg_temp.bonus(p_name text)
returns void
language sql
as $$
  select pg_temp.as_user(p_name, 'select public.claim_signup_bonus()::text');
$$;

-- Örnek ilan: "Integral alıştırması", uzaktan teklif, fiyat 30, kapasite 3.
create function pg_temp.listing(p_owner text)
returns uuid
language sql
as $$
  select tests.create_listing(pg_temp.id(p_owner), 'offer', 30, 3);
$$;

-- K(X,Y,durum): X alıcı, Y satıcı; Y'nin teklif ilanına X'in başvurusu.
create function pg_temp.k(p_buyer text, p_seller text, p_status text)
returns uuid
language plpgsql
as $$
declare
  v_listing uuid := pg_temp.listing(p_seller);
  v_booking uuid;
begin
  perform pg_temp.bonus(p_buyer);
  v_booking := pg_temp.as_user(
    p_buyer, format('select public.apply_booking(%L, 30, null)::text', v_listing)
  )::uuid;

  if p_status in ('accepted', 'disputed') then
    perform pg_temp.as_user(
      p_seller, format('select public.accept_booking(%L)::text', v_booking)
    );
  end if;

  if p_status = 'disputed' then
    perform pg_temp.as_user(
      p_seller, format('select public.mark_delivered(%L)::text', v_booking)
    );
    perform pg_temp.as_user(
      p_buyer,
      format('select public.open_dispute(%L, %L)::text', v_booking, 'Eksik teslim')
    );
  end if;

  return v_booking;
end;
$$;

-- C(X,Y): iki kişi arasındaki sohbet.
create function pg_temp.c(p_x text, p_y text)
returns uuid
language sql
volatile
as $$
  select id from public.conversations
  where (user_a_id, user_b_id) in (
    (pg_temp.id(p_x), pg_temp.id(p_y)), (pg_temp.id(p_y), pg_temp.id(p_x))
  );
$$;

-- Normal text mesajı yazar; kimliği döner.
create function pg_temp.send(p_sender text, p_conversation uuid, p_body text)
returns uuid
language plpgsql
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  perform pg_temp.as_user(p_sender, format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body) '
      'values (%L, %L, %L, ''text'', %L) returning id::text',
    v_id, p_conversation, pg_temp.id(p_sender), p_body
  ));
  return v_id;
end;
$$;

-- Açık şikâyeti şikâyet edenin oturumuyla yazar; kimliği sahibiyle okunur,
-- çünkü şikâyet eden kendi kaydını okuyamaz.
create function pg_temp.report(
  p_reporter text,
  p_target_type public.report_target,
  p_target uuid
)
returns uuid
language plpgsql
as $$
declare
  v_id uuid;
begin
  perform tests.login(pg_temp.id(p_reporter));
  insert into public.reports (reporter_id, target_type, target_id, reason)
  values (pg_temp.id(p_reporter), p_target_type, p_target, 'spam');
  perform tests.logout();

  select id into strict v_id from public.reports
  where reporter_id = pg_temp.id(p_reporter)
    and target_type = p_target_type and target_id = p_target;
  return v_id;
exception
  when others then
    perform tests.logout();
    raise;
end;
$$;

-- Rezervasyon, emanet ve defterinin hâli.
create function pg_temp.booking_state(p_booking uuid)
returns jsonb
language sql
as $$
  select pg_temp.snap(format($q$
    select
      (select to_jsonb(b) from public.bookings as b where b.id = %1$L) as booking,
      (select to_jsonb(e) from public.escrows as e where e.booking_id = %1$L) as escrow,
      (select count(*) from public.point_ledger) as ledger_rows,
      (select jsonb_agg(w order by w.user_id) from public.wallets as w) as wallets
  $q$, p_booking));
$$;

create function pg_temp.roles_of(p_name text)
returns text
language sql
volatile
as $$
  select string_agg(role.code, ', ' order by role.code)
  from public.user_roles as user_role
  join public.roles as role on role.id = user_role.role_id
  where user_role.user_id = pg_temp.id(p_name);
$$;

-- Bloğun sonunda çalışır; kurulumu ve eylemi geri alır.
create function pg_temp.undo()
returns void
language plpgsql
as $$
begin
  raise exception using errcode = 'P0999', message = 'senaryo geri alınır';
end;
$$;


-- ---------------------------------------------------------------------------
-- T1–T10
-- ---------------------------------------------------------------------------

create function pg_temp.t1()
returns setof text
language plpgsql
as $$
declare
  v_listing uuid;
  v_other uuid;
  r jsonb;
  v_title text;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_listing := pg_temp.listing('S');
    v_other := pg_temp.listing('S');
    v_before := pg_temp.snap(format(
      'select id, title, price, owner_id from public.listings '
        'where id = %L or (id <> %L) order by id', v_other, v_listing
    )) || pg_temp.snap(format(
      'select price, owner_id from public.listings where id = %L', v_listing
    ));
    r := pg_temp.try('S', format(
      'update public.listings set title = %L where id = %L', 'Yeni çalışma', v_listing
    ));
    v_title := (select title from public.listings where id = v_listing);
    v_after := pg_temp.snap(format(
      'select id, title, price, owner_id from public.listings '
        'where id = %L or (id <> %L) order by id', v_other, v_listing
    )) || pg_temp.snap(format(
      'select price, owner_id from public.listings where id = %L', v_listing
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 1',
    'T1: öğrenci kendi ilanını düzenler, bir satır değişir'
  );
  return next is(v_title, 'Yeni çalışma', 'T1: ilanın başlığı Yeni çalışma olur');
  return next is(v_after, v_before, 'T1: fiyat, sahip ve öteki ilanlar değişmez');
end;
$$;

create function pg_temp.t2()
returns setof text
language plpgsql
as $$
declare
  v_listing uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_listing := pg_temp.listing('S');
    v_before := pg_temp.snap(format('select * from public.listings where id = %L', v_listing));
    r := pg_temp.try('E', format(
      'update public.listings set title = %L where id = %L', 'Yetkisiz', v_listing
    ));
    v_after := pg_temp.snap(format('select * from public.listings where id = %L', v_listing));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T2: öğrenci başkasının ilanını düzenleyemez, satır değişmez'
  );
  return next is(v_after, v_before, 'T2: ilanın tamamı korunur');
end;
$$;

create function pg_temp.t3()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('E');
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.point_ledger where user_id = %1$L) as ledger',
      pg_temp.id('E')
    ));
    r := pg_temp.try('E', format(
      'update public.wallets set balance = 51 where user_id = %L', pg_temp.id('E')
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.point_ledger where user_id = %1$L) as ledger',
      pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '42501', 'T3: öğrenci kendi bakiyesini güncelleyemez');
  return next is(v_after, v_before, 'T3: cüzdan ve defter korunur');
end;
$$;

create function pg_temp.t4()
returns setof text
language plpgsql
as $$
declare
  v_conversation uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.k('E', 'S', 'requested');
    v_conversation := pg_temp.c('E', 'S');
    perform pg_temp.send('S', v_conversation, 'Örnek mesaj');
    v_before := pg_temp.snap(format(
      'select * from public.messages where conversation_id = %L order by id', v_conversation
    ));
    r := pg_temp.try('U', format(
      'select * from public.messages where conversation_id = %L', v_conversation
    ));
    v_after := pg_temp.snap(format(
      'select * from public.messages where conversation_id = %L order by id', v_conversation
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T4: öğrenci katılımcısı olmadığı sohbeti okuyamaz'
  );
  return next is(v_after, v_before, 'T4: sohbet ve mesaj korunur');
end;
$$;

create function pg_temp.t5()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'disputed');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('U', format(
      'select public.resolve_dispute(%L, %L, %L)::text', v_booking, 'refunded', 'Test'
    ));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), 'P0001/forbidden', 'T5: öğrenci itiraz çözemez');
  return next is(v_after, v_before, 'T5: rezervasyon, emanet ve defter korunur');
end;
$$;

create function pg_temp.t6()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  v_message uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'disputed');
    v_message := pg_temp.send('S', pg_temp.c('E', 'S'), 'Örnek mesaj');
    v_before := pg_temp.booking_state(v_booking)
      || pg_temp.snap(format('select * from public.messages where id = %L', v_message));
    r := pg_temp.try('M', format(
      'select id, body from public.get_dispute_messages(%L, null, null)', v_booking
    ));
    v_after := pg_temp.booking_state(v_booking)
      || pg_temp.snap(format('select * from public.messages where id = %L', v_message));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next ok(
    pg_temp.outcome(r) = '00000'
      and (r -> 'data') @> jsonb_build_array(
        jsonb_build_object('id', v_message, 'body', 'Örnek mesaj')
      ),
    'T6: moderatör itirazlı rezervasyonun sohbetini tam gövdeyle okur'
  );
  return next is(v_after, v_before, 'T6: rezervasyon ve mesaj korunur');
end;
$$;

create function pg_temp.t7()
returns setof text
language plpgsql
as $$
declare
  v_conversation uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.k('E', 'S', 'accepted');
    v_conversation := pg_temp.c('E', 'S');
    perform pg_temp.send('S', v_conversation, 'Örnek mesaj');
    v_before := pg_temp.snap(format(
      'select * from public.messages where conversation_id = %L order by id', v_conversation
    ));
    r := pg_temp.try('M', format(
      'select * from public.messages where conversation_id = %L', v_conversation
    ));
    v_after := pg_temp.snap(format(
      'select * from public.messages where conversation_id = %L order by id', v_conversation
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T7: moderatör itirazsız, katılımcısı olmadığı sohbeti okuyamaz'
  );
  return next is(v_after, v_before, 'T7: sohbet ve mesaj korunur');
end;
$$;

create function pg_temp.t8()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_value integer;
begin
  begin
    perform pg_temp.setup();
    r := pg_temp.try('M', 'select public.update_economy_setting(''game_reward'', 3)::text');
    v_value := (select value from public.economy_settings where key = 'game_reward');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), 'P0001/forbidden', 'T8: moderatör ekonomi ayarını değiştiremez');
  return next is(v_value, 2, 'T8: ayar 2 kalır');
end;
$$;

create function pg_temp.t9()
returns setof text
language plpgsql
as $$
declare
  v_key uuid := '00000000-0000-4000-8000-000000000009';
  r jsonb;
  v_balance integer;
  v_moves bigint;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('E');
    v_before := pg_temp.snap(format(
      'select user_id, balance from public.wallets where user_id <> %L order by user_id',
      pg_temp.id('E')
    ));
    r := pg_temp.try('A', format(
      'select public.admin_adjust_balance(%L, 5, %L, %L)::text',
      pg_temp.id('E'), 'Test düzeltmesi', v_key
    ));
    v_balance := (select balance from public.wallets where user_id = pg_temp.id('E'));
    v_moves := (
      select count(*) from public.point_ledger
      where user_id = pg_temp.id('E') and type = 'admin_adjust'
        and amount = 5 and ref_id = v_key
    );
    v_moves := v_moves * 10 + (
      select count(*) from public.point_ledger
      where user_id = pg_temp.id('E') and type = 'admin_adjust'
    );
    v_after := pg_temp.snap(format(
      'select user_id, balance from public.wallets where user_id <> %L order by user_id',
      pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '00000', 'T9: admin gerekçeyle kredi düzeltir');
  return next is(v_balance, 55, 'T9: bakiye 55 olur');
  return next is(v_moves, 11::bigint, 'T9: aynı anahtarlı tek +5 hareketi yazılır');
  return next is(v_after, v_before, 'T9: admin ve öteki cüzdanlar değişmez');
end;
$$;

create function pg_temp.t10()
returns setof text
language plpgsql
as $$
declare
  v_row uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('E');
    v_row := (
      select id from public.point_ledger
      where user_id = pg_temp.id('E') and type = 'signup_bonus'
    );
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(l) from public.point_ledger as l where id = %L) as row, '
        '(select balance from public.wallets where user_id = %L) as balance',
      v_row, pg_temp.id('E')
    ));
    r := pg_temp.try('A', format('delete from public.point_ledger where id = %L', v_row));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(l) from public.point_ledger as l where id = %L) as row, '
        '(select balance from public.wallets where user_id = %L) as balance',
      v_row, pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '42501', 'T10: admin defter satırını silemez');
  return next is(v_after, v_before, 'T10: bonus satırı ve 50 bakiye korunur');
end;
$$;


-- ---------------------------------------------------------------------------
-- T11–T20
-- ---------------------------------------------------------------------------

create function pg_temp.t11()
returns setof text
language plpgsql
as $$
declare
  v_today date;
  v_puzzle uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_today := private.turkey_today();
    perform set_config('role', 'service_role', true);
    perform public.store_daily_puzzle(
      'sudoku_mini', v_today, 'test-mini', 'easy',
      jsonb_build_object('givens', '[1,0,0,4,0,6,0,5,0,1,2,0,2,0,4,0,6,0,0,6,0,2,0,0,3,0,5,0,1,0,0,1,2,0,4,5]'::jsonb),
      '[1,2,3,4,5,6,4,5,6,1,2,3,2,3,4,5,6,1,5,6,1,2,3,4,3,4,5,6,1,2,6,1,2,3,4,5]'::jsonb
    );
    perform tests.logout();
    v_puzzle := (
      select puzzle.id from public.daily_puzzles as puzzle
      join public.games as game on game.id = puzzle.game_id
      where game.code = 'sudoku_mini' and puzzle.puzzle_date = v_today
    );
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(p) from public.daily_puzzles as p where id = %1$L) as puzzle, '
        '(select solution from private.puzzle_solutions where puzzle_id = %1$L) as solution',
      v_puzzle
    ));
    r := pg_temp.try('A', format(
      'select * from private.puzzle_solutions where puzzle_id = %L', v_puzzle
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(p) from public.daily_puzzles as p where id = %1$L) as puzzle, '
        '(select solution from private.puzzle_solutions where puzzle_id = %1$L) as solution',
      v_puzzle
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '42501', 'T11: admin bulmaca çözümünü istemciden okuyamaz');
  return next is(v_after, v_before, 'T11: bulmaca ve çözüm korunur');
end;
$$;

create function pg_temp.t12()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('S');
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.point_ledger where user_id = %1$L) as ledger',
      pg_temp.id('S')
    ));
    r := pg_temp.try('E', format(
      'select * from public.wallets where user_id = %L', pg_temp.id('S')
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.point_ledger where user_id = %1$L) as ledger',
      pg_temp.id('S')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T12: öğrenci başka öğrencinin bakiyesini okuyamaz'
  );
  return next is(v_after, v_before, 'T12: cüzdan ve defter korunur');
end;
$$;

create function pg_temp.t13()
returns setof text
language plpgsql
as $$
declare
  v_message uuid;
  v_report uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.k('E', 'S', 'requested');
    v_message := pg_temp.send('S', pg_temp.c('E', 'S'), 'A');
    v_report := pg_temp.report('E', 'message', v_message);
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(x) from public.reports as x where id = %L) as report, '
        '(select to_jsonb(m) from public.messages as m where id = %L) as message',
      v_report, v_message
    ));
    r := pg_temp.try('M', format(
      'select body, sender_name from public.get_reported_message(%L)', v_report
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(x) from public.reports as x where id = %L) as report, '
        '(select to_jsonb(m) from public.messages as m where id = %L) as message',
      v_report, v_message
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    r -> 'data', '[{"body": "A", "sender_name": "Selin Koç"}]'::jsonb,
    'T13: moderatör şikâyet edilen mesajı okur; gövde A, yazar Selin Koç'
  );
  return next is(v_after, v_before, 'T13: şikâyet ve mesaj korunur');
end;
$$;

create function pg_temp.t14()
returns setof text
language plpgsql
as $$
declare
  v_reported uuid;
  v_message uuid;
  v_report uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.k('E', 'S', 'requested');
    v_reported := pg_temp.send('S', pg_temp.c('E', 'S'), 'A');
    v_message := pg_temp.send('S', pg_temp.c('E', 'S'), 'B');
    v_report := pg_temp.report('E', 'message', v_reported);
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(x) from public.reports as x where id = %L) as report, '
        '(select to_jsonb(m) from public.messages as m where id = %L) as message',
      v_report, v_message
    ));
    r := pg_temp.try('M', format('select * from public.messages where id = %L', v_message));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(x) from public.reports as x where id = %L) as report, '
        '(select to_jsonb(m) from public.messages as m where id = %L) as message',
      v_report, v_message
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T14: moderatör aynı sohbetin şikâyetsiz mesajını okuyamaz'
  );
  return next is(v_after, v_before, 'T14: mesaj ve şikâyet korunur');
end;
$$;

create function pg_temp.t15()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('M', 'S', 'disputed');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('M', format(
      'select public.resolve_dispute(%L, %L, %L)::text', v_booking, 'refunded', 'Test'
    ));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/forbidden',
    'T15: moderatör tarafı olduğu itirazı çözemez'
  );
  return next is(v_after, v_before, 'T15: rezervasyon, emanet ve defter korunur');
end;
$$;

create function pg_temp.t16()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'accepted');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('E', format('select public.cancel_booking(%L)::text', v_booking));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/state_changed',
    'T16: alıcı accepted işi iptal edemez'
  );
  return next is(v_after, v_before, 'T16: rezervasyon, emanet ve defter korunur');
end;
$$;

create function pg_temp.t17()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_status text;
begin
  begin
    perform pg_temp.setup();
    -- E'nin oturumu askıdan önce açıktır.
    perform tests.login(pg_temp.id('E'));
    perform public.check_request();
    perform tests.logout();
    perform pg_temp.as_user('M', format(
      'select public.set_user_suspension(%L, true)::text', pg_temp.id('E')
    ));
    r := pg_temp.try('E', 'select public.check_request()::text');
    v_status := (select status::text from public.profiles where id = pg_temp.id('E'));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/account_suspended',
    'T17: askıya alınan öğrencinin açık oturumla isteği reddedilir'
  );
  return next is(v_status, 'suspended', 'T17: askı ve profil korunur');
end;
$$;

create function pg_temp.t18()
returns setof text
language plpgsql
as $$
declare
  v_listing uuid;
  v_report uuid;
  r jsonb;
  v_status text;
begin
  begin
    perform pg_temp.setup();
    v_listing := pg_temp.listing('S');
    v_report := pg_temp.report('E', 'listing', v_listing);
    perform pg_temp.as_user('M', format(
      'select public.resolve_report(%L, %L)::text', v_report, 'remove_content'
    ));
    r := pg_temp.try('S', format(
      'select public.set_listing_status(%L, %L)::text', v_listing, 'active'
    ));
    v_status := (select status::text from public.listings where id = v_listing);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/state_changed',
    'T18: öğrenci moderatörün kaldırdığı ilanını yeniden açamaz'
  );
  return next is(v_status, 'removed', 'T18: ilan removed kalır');
end;
$$;

create function pg_temp.t19()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'A', 'disputed');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('A', format(
      'select public.resolve_dispute(%L, %L, %L)::text', v_booking, 'completed', 'Test'
    ));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/forbidden',
    'T19: admin satıcısı olduğu itirazı çözemez'
  );
  return next is(v_after, v_before, 'T19: rezervasyon, emanet ve defter korunur');
end;
$$;

create function pg_temp.t20()
returns setof text
language plpgsql
as $$
declare
  v_report uuid;
  r jsonb;
  v_status text;
begin
  begin
    perform pg_temp.setup();
    v_report := pg_temp.report('E', 'user', pg_temp.id('M'));
    r := pg_temp.try('M', format(
      'select public.resolve_report(%L, %L)::text', v_report, 'dismiss'
    ));
    v_status := (select status::text from public.reports where id = v_report);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/forbidden',
    'T20: moderatör kendisi hakkındaki şikâyeti çözemez'
  );
  return next is(v_status, 'open', 'T20: şikâyet open kalır');
end;
$$;


-- ---------------------------------------------------------------------------
-- T21–T30
-- ---------------------------------------------------------------------------

create function pg_temp.t21()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_state text;
begin
  begin
    perform pg_temp.setup();
    r := pg_temp.try('M', format(
      'select public.set_user_suspension(%L, true)::text', pg_temp.id('N')
    ));
    v_state := (select status::text from public.profiles where id = pg_temp.id('N'))
      || ' ' || pg_temp.roles_of('N');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r), 'P0001/forbidden',
    'T21: moderatör başka bir moderatörü askıya alamaz'
  );
  return next is(v_state, 'active moderator, student', 'T21: moderatör ve rolleri korunur');
end;
$$;

create function pg_temp.t22()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_status text;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('E');
    perform pg_temp.as_user('M', format(
      'select public.set_user_suspension(%L, true)::text', pg_temp.id('E')
    ));
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.user_roles where user_id = %1$L) as roles, '
        '(select count(*) from public.bookings where buyer_id = %1$L or seller_id = %1$L) as bookings',
      pg_temp.id('E')
    ));
    r := pg_temp.try('M', format(
      'select public.set_user_suspension(%L, false)::text', pg_temp.id('E')
    ));
    v_status := (select status::text from public.profiles where id = pg_temp.id('E'));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(w) from public.wallets as w where user_id = %1$L) as wallet, '
        '(select count(*) from public.user_roles where user_id = %1$L) as roles, '
        '(select count(*) from public.bookings where buyer_id = %1$L or seller_id = %1$L) as bookings',
      pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '00000', 'T22: moderatör öğrenciyi askıdan çıkarır');
  return next is(v_status, 'active', 'T22: öğrenci etkin olur');
  return next is(v_after, v_before, 'T22: cüzdan, roller ve rezervasyonlar korunur');
end;
$$;

create function pg_temp.t23()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap(format(
      'select rating_avg, rating_count, '
        '(select count(*) from public.reviews where reviewee_id = %1$L) as reviews '
        'from public.profiles where id = %1$L',
      pg_temp.id('E')
    ));
    r := pg_temp.try('E', format(
      'update public.profiles set rating_avg = 5 where id = %L', pg_temp.id('E')
    ));
    v_after := pg_temp.snap(format(
      'select rating_avg, rating_count, '
        '(select count(*) from public.reviews where reviewee_id = %1$L) as reviews '
        'from public.profiles where id = %1$L',
      pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), '42501', 'T23: öğrenci kendi puan ortalamasını güncelleyemez');
  return next is(v_after, v_before, 'T23: puan ve değerlendirmeler korunur');
end;
$$;

create function pg_temp.t24()
returns setof text
language plpgsql
as $$
declare
  r_university jsonb;
  r_department jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap(
      'select (select count(*) from public.universities) as universities, '
        '(select count(*) from public.departments) as departments'
    );
    r_university := pg_temp.try('anon',
      'select name from public.universities where name = ''Örnek Üniversitesi'''
    );
    r_department := pg_temp.try('anon',
      'select department.name, university.name as university '
        'from public.departments as department '
        'join public.universities as university on university.id = department.university_id '
        'where department.name = ''Bilgisayar Mühendisliği'' '
        'and university.name = ''Örnek Üniversitesi'''
    );
    v_after := pg_temp.snap(
      'select (select count(*) from public.universities) as universities, '
        '(select count(*) from public.departments) as departments'
    );
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    r_university -> 'data', '[{"name": "Örnek Üniversitesi"}]'::jsonb,
    'T24: oturumsuz istek üniversite listesini okur'
  );
  return next is(
    r_department -> 'data',
    '[{"name": "Bilgisayar Mühendisliği", "university": "Örnek Üniversitesi"}]'::jsonb,
    'T24: oturumsuz istek bölümü üniversitesiyle okur'
  );
  return next is(v_after, v_before, 'T24: üniversite ve bölümler korunur');
end;
$$;

create function pg_temp.t25()
returns setof text
language plpgsql
as $$
declare
  v_listing uuid;
  r_profile jsonb;
  r_listing jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_listing := pg_temp.listing('S');
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(p) from public.profiles as p where id = %L) as profile, '
        '(select to_jsonb(l) from public.listings as l where id = %L) as listing',
      pg_temp.id('S'), v_listing
    ));
    r_profile := pg_temp.try('anon', format(
      'select * from public.profiles where id = %L', pg_temp.id('S')
    ));
    r_listing := pg_temp.try('anon', format(
      'select * from public.listings where id = %L', v_listing
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(p) from public.profiles as p where id = %L) as profile, '
        '(select to_jsonb(l) from public.listings as l where id = %L) as listing',
      pg_temp.id('S'), v_listing
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r_profile) || ' ' || coalesce(r_profile ->> 'rows', ''), '00000 0',
    'T25: oturumsuz istek profil okuyamaz'
  );
  return next is(
    pg_temp.outcome(r_listing) || ' ' || coalesce(r_listing ->> 'rows', ''), '00000 0',
    'T25: oturumsuz istek ilan okuyamaz'
  );
  return next is(v_after, v_before, 'T25: profil ve ilan korunur');
end;
$$;

create function pg_temp.t26()
returns setof text
language plpgsql
as $$
declare
  v_notification uuid;
  v_favorite uuid;
  r_notification jsonb;
  r_favorite jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    -- E'nin başvurusu S'ye bildirim yazar; S, U'nun ilanını favoriye ekler.
    perform pg_temp.k('E', 'S', 'requested');
    v_notification := (
      select id from public.notifications where user_id = pg_temp.id('S') limit 1
    );
    v_favorite := pg_temp.listing('U');
    perform pg_temp.as_user('S', format(
      'insert into public.favorites (user_id, listing_id) values (%L, %L) '
        'returning listing_id::text',
      pg_temp.id('S'), v_favorite
    ));
    v_before := pg_temp.snap(format(
      'select (select to_jsonb(n) from public.notifications as n where id = %L) as notification, '
        '(select to_jsonb(f) from public.favorites as f where user_id = %L and listing_id = %L) as favorite',
      v_notification, pg_temp.id('S'), v_favorite
    ));
    r_notification := pg_temp.try('E', format(
      'select * from public.notifications where id = %L', v_notification
    ));
    r_favorite := pg_temp.try('E', format(
      'select * from public.favorites where user_id = %L and listing_id = %L',
      pg_temp.id('S'), v_favorite
    ));
    v_after := pg_temp.snap(format(
      'select (select to_jsonb(n) from public.notifications as n where id = %L) as notification, '
        '(select to_jsonb(f) from public.favorites as f where user_id = %L and listing_id = %L) as favorite',
      v_notification, pg_temp.id('S'), v_favorite
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r_notification) || ' ' || (r_notification ->> 'rows'), '00000 0',
    'T26: öğrenci başkasının bildirimini okuyamaz'
  );
  return next is(
    pg_temp.outcome(r_favorite) || ' ' || (r_favorite ->> 'rows'), '00000 0',
    'T26: öğrenci başkasının favorisini okuyamaz'
  );
  return next ok(
    v_after = v_before and v_before -> 0 ->> 'notification' is not null
      and v_before -> 0 ->> 'favorite' is not null,
    'T26: bildirim ve favori korunur'
  );
end;
$$;

create function pg_temp.t27()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    perform pg_temp.bonus('E');
    v_before := pg_temp.snap('select * from private.credit_totals()');
    r := pg_temp.try('M', 'select * from public.get_admin_stats()');
    v_after := pg_temp.snap('select * from private.credit_totals()');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), 'P0001/forbidden', 'T27: moderatör istatistikleri okuyamaz');
  return next is(v_after, v_before, 'T27: istatistik girdileri korunur');
end;
$$;

create function pg_temp.t28()
returns setof text
language plpgsql
as $$
declare
  r_insert jsonb;
  r_rpc jsonb;
  v_roles text;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap(format(
      'select user_id, role_id from public.user_roles where user_id <> %L '
        'order by user_id, role_id',
      pg_temp.id('E')
    ));
    r_insert := pg_temp.try('A', format(
      'insert into public.user_roles (user_id, role_id) values (%L, %L)',
      pg_temp.id('E'), (select id from public.roles where code = 'admin')
    ));
    r_rpc := pg_temp.try('A', format(
      'select public.set_moderator_role(%L, true)::text', pg_temp.id('E')
    ));
    v_roles := pg_temp.roles_of('E');
    v_after := pg_temp.snap(format(
      'select user_id, role_id from public.user_roles where user_id <> %L '
        'order by user_id, role_id',
      pg_temp.id('E')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r_insert), '42501', 'T28: admin doğrudan admin rolü ekleyemez');
  return next is(pg_temp.outcome(r_rpc), '00000', 'T28: rol fonksiyonu çalışır');
  return next is(v_roles, 'moderator, student', 'T28: rol fonksiyonu yalnız moderatör ekler');
  return next is(v_after, v_before, 'T28: öteki kullanıcıların rolleri değişmez');
end;
$$;

create function pg_temp.t29()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap(
      'select id, full_name, status from public.profiles order by id'
    ) || pg_temp.snap('select user_id, role_id from public.user_roles order by user_id, role_id');
    r := pg_temp.try('M', 'select full_name, email, balance from public.search_users('''', ''all'', 0)');
    v_after := pg_temp.snap(
      'select id, full_name, status from public.profiles order by id'
    ) || pg_temp.snap('select user_id, role_id from public.user_roles order by user_id, role_id');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    (select jsonb_agg(item ->> 'full_name') from jsonb_array_elements(r -> 'data') as item),
    '["Elif Aydın", "Kerem Tunç", "Selin Koç"]'::jsonb,
    'T29: moderatörün aramasında yalnız öğrenciler bu sırayla döner'
  );
  return next ok(
    not exists (
      select 1 from jsonb_array_elements(r -> 'data') as item
      where item ->> 'email' is not null or item ->> 'balance' is not null
    ),
    'T29: moderatöre e-posta ve bakiye dönmez'
  );
  return next is(v_after, v_before, 'T29: profil ve roller korunur');
end;
$$;

create function pg_temp.t30()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap('select id, full_name from public.profiles order by id');
    r := pg_temp.try('E', 'select * from public.search_users('''', ''all'', 0)');
    v_after := pg_temp.snap('select id, full_name from public.profiles order by id');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r), 'P0001/forbidden', 'T30: öğrenci kullanıcı arayamaz');
  return next is(v_after, v_before, 'T30: profil ve roller korunur');
end;
$$;


-- ---------------------------------------------------------------------------
-- T31–T39
-- ---------------------------------------------------------------------------

create function pg_temp.t31()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap('select id, full_name from public.profiles order by id');
    r := pg_temp.try('M',
      'select * from public.search_users(''elif.aydin@ogr.ornekuni.edu.tr'', ''all'', 0)'
    );
    v_after := pg_temp.snap('select id, full_name from public.profiles order by id');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T31: moderatör e-posta adresiyle kullanıcı bulamaz'
  );
  return next is(v_after, v_before, 'T31: profil ve roller korunur');
end;
$$;

create function pg_temp.t32()
returns setof text
language plpgsql
as $$
declare
  v_report uuid;
  r jsonb;
  v_status text;
begin
  begin
    perform pg_temp.setup();
    v_report := pg_temp.report('E', 'user', pg_temp.id('M'));
    r := pg_temp.try('M', format('select * from public.reports where id = %L', v_report));
    v_status := (select status::text from public.reports where id = v_report);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T32: moderatör kendisi hakkındaki şikâyeti okuyamaz'
  );
  return next is(v_status, 'open', 'T32: şikâyet open kalır');
end;
$$;

create function pg_temp.t33()
returns setof text
language plpgsql
as $$
declare
  v_report uuid;
  r jsonb;
  v_status text;
begin
  begin
    perform pg_temp.setup();
    v_report := pg_temp.report('E', 'user', pg_temp.id('S'));
    r := pg_temp.try('E', format('select * from public.reports where id = %L', v_report));
    v_status := (select status::text from public.reports where id = v_report);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T33: öğrenci kendi yazdığı şikâyeti okuyamaz'
  );
  return next is(v_status, 'open', 'T33: şikâyet open kalır');
end;
$$;

create function pg_temp.t34()
returns setof text
language plpgsql
as $$
declare
  r_self jsonb;
  r_other jsonb;
  v_state text;
begin
  begin
    perform pg_temp.setup();
    r_self := pg_temp.try('A', format(
      'select public.set_user_suspension(%L, true)::text', pg_temp.id('A')
    ));
    r_other := pg_temp.try('A', format(
      'select public.set_user_suspension(%L, true)::text', pg_temp.id('B')
    ));
    v_state := (select status::text from public.profiles where id = pg_temp.id('A'))
      || ' ' || pg_temp.roles_of('A') || ' / '
      || (select status::text from public.profiles where id = pg_temp.id('B'))
      || ' ' || pg_temp.roles_of('B');
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(pg_temp.outcome(r_self), 'P0001/forbidden', 'T34: admin kendisini askıya alamaz');
  return next is(pg_temp.outcome(r_other), 'P0001/forbidden', 'T34: admin başka bir admini askıya alamaz');
  return next is(
    v_state, 'active admin, student / active admin, student',
    'T34: iki admin etkin kalır, rolleri korunur'
  );
end;
$$;

create function pg_temp.t35()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r_booking jsonb;
  r_escrow jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'accepted');
    v_before := pg_temp.booking_state(v_booking);
    r_booking := pg_temp.try('U', format('select * from public.bookings where id = %L', v_booking));
    r_escrow := pg_temp.try('U', format(
      'select * from public.escrows where booking_id = %L', v_booking
    ));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r_booking) || ' ' || (r_booking ->> 'rows'), '00000 0',
    'T35: öğrenci taraf olmadığı rezervasyonu okuyamaz'
  );
  return next is(
    pg_temp.outcome(r_escrow) || ' ' || (r_escrow ->> 'rows'), '00000 0',
    'T35: öğrenci taraf olmadığı rezervasyonun emanetini okuyamaz'
  );
  return next is(v_after, v_before, 'T35: rezervasyon ve emanet korunur');
end;
$$;

create function pg_temp.t36()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'disputed');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('M', format(
      'select status from public.bookings where id = %L', v_booking
    ));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    r -> 'data', '[{"status": "disputed"}]'::jsonb,
    'T36: moderatör taraf olmadığı itirazlı rezervasyonu okur'
  );
  return next is(v_after, v_before, 'T36: rezervasyon ve emanet korunur');
end;
$$;

create function pg_temp.t37()
returns setof text
language plpgsql
as $$
declare
  v_booking uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_booking := pg_temp.k('E', 'S', 'accepted');
    v_before := pg_temp.booking_state(v_booking);
    r := pg_temp.try('M', format('select * from public.bookings where id = %L', v_booking));
    v_after := pg_temp.booking_state(v_booking);
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T37: moderatör taraf olmadığı itirazsız rezervasyonu okuyamaz'
  );
  return next is(v_after, v_before, 'T37: rezervasyon ve emanet korunur');
end;
$$;

create function pg_temp.t38()
returns setof text
language plpgsql
as $$
declare
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_before := pg_temp.snap(format(
      'select * from public.user_roles where user_id = %L order by role_id', pg_temp.id('S')
    ));
    r := pg_temp.try('E', format(
      'select * from public.user_roles where user_id = %L', pg_temp.id('S')
    ));
    v_after := pg_temp.snap(format(
      'select * from public.user_roles where user_id = %L order by role_id', pg_temp.id('S')
    ));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T38: öğrenci başkasının rolünü okuyamaz'
  );
  return next is(v_after, v_before, 'T38: rol satırı korunur');
end;
$$;

create function pg_temp.t39()
returns setof text
language plpgsql
as $$
declare
  v_listing uuid;
  r jsonb;
  v_before jsonb;
  v_after jsonb;
begin
  begin
    perform pg_temp.setup();
    v_listing := pg_temp.listing('S');
    v_before := pg_temp.snap(format('select * from public.listings where id = %L', v_listing));
    r := pg_temp.try('A', format(
      'update public.listings set title = %L where id = %L', 'Yetkisiz', v_listing
    ));
    v_after := pg_temp.snap(format('select * from public.listings where id = %L', v_listing));
    perform pg_temp.undo();
  exception
    when sqlstate 'P0999' then null;
  end;

  return next is(
    pg_temp.outcome(r) || ' ' || (r ->> 'rows'), '00000 0',
    'T39: admin başkasının ilanını düzenleyemez'
  );
  return next is(v_after, v_before, 'T39: ilanın tamamı korunur');
end;
$$;


-- ---------------------------------------------------------------------------
-- Senaryolar, sırayla
-- ---------------------------------------------------------------------------

select * from pg_temp.t1();
select * from pg_temp.t2();
select * from pg_temp.t3();
select * from pg_temp.t4();
select * from pg_temp.t5();
select * from pg_temp.t6();
select * from pg_temp.t7();
select * from pg_temp.t8();
select * from pg_temp.t9();
select * from pg_temp.t10();
select * from pg_temp.t11();
select * from pg_temp.t12();
select * from pg_temp.t13();
select * from pg_temp.t14();
select * from pg_temp.t15();
select * from pg_temp.t16();
select * from pg_temp.t17();
select * from pg_temp.t18();
select * from pg_temp.t19();
select * from pg_temp.t20();
select * from pg_temp.t21();
select * from pg_temp.t22();
select * from pg_temp.t23();
select * from pg_temp.t24();
select * from pg_temp.t25();
select * from pg_temp.t26();
select * from pg_temp.t27();
select * from pg_temp.t28();
select * from pg_temp.t29();
select * from pg_temp.t30();
select * from pg_temp.t31();
select * from pg_temp.t32();
select * from pg_temp.t33();
select * from pg_temp.t34();
select * from pg_temp.t35();
select * from pg_temp.t36();
select * from pg_temp.t37();
select * from pg_temp.t38();
select * from pg_temp.t39();


-- ---------------------------------------------------------------------------
-- Uygulama tabloları (Supabase'in hazır tabloları sayılmaz)
-- ---------------------------------------------------------------------------

select bag_eq($$
  select table_schema || '.' || table_name
  from information_schema.tables
  where table_type = 'BASE TABLE'
    and table_schema in ('public', 'private')
$$, $$
  values
    ('public.universities'), ('public.departments'), ('public.profiles'),
    ('public.roles'), ('public.user_roles'), ('public.wallets'),
    ('public.point_ledger'), ('public.economy_settings'), ('public.categories'),
    ('public.listings'), ('public.bookings'), ('public.escrows'),
    ('public.reviews'), ('public.conversations'), ('public.messages'),
    ('public.games'), ('public.daily_puzzles'), ('public.game_plays'),
    ('public.notifications'), ('public.blocks'), ('public.reports'),
    ('public.favorites'), ('private.puzzle_solutions'),
    ('private.removed_message_texts')
$$, 'Uygulamanın 24 tablosu public ve private şemalarında vardır');

select cmp_ok(
  (
    select count(*)::integer from information_schema.tables
    where table_type = 'BASE TABLE' and table_schema in ('public', 'private')
  ),
  '>=', 15, 'En az 15 uygulama tablosu vardır'
);

select * from finish();

rollback;
