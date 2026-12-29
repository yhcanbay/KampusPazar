-- İtirazlar: açma, okuma yetkisi, moderatör ya da admin kararı.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(77);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p08d.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p08d.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p08d.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p08d.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('can', tests.create_user(
    'p08d.can@ogr.ornekuni.edu.tr', 'Can Demir', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p08d.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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

create function pg_temp.balance(p_name text)
returns integer
language sql
stable
security definer
as $$
  select balance from public.wallets where user_id = pg_temp.person(p_name);
$$;

-- Bakiyeyi defterle birlikte değiştirir; denetim eşitliği bozulmaz.
create function pg_temp.fund(p_name text, p_balance integer)
returns void
language plpgsql
as $$
begin
  perform private.wallet_move(
    pg_temp.person(p_name), p_balance - pg_temp.balance(p_name),
    'admin_adjust', 'admin_adjust', gen_random_uuid(), 'Test'
  );
end;
$$;

create function pg_temp.new_listing(
  p_ref text,
  p_owner text,
  p_type public.listing_type,
  p_price integer,
  p_capacity integer default 1
)
returns void
language sql
as $$
  insert into refs values (
    p_ref, tests.create_listing(pg_temp.person(p_owner), p_type, p_price, p_capacity)
  );
$$;

-- Sorguyu bu kişinin oturumuyla çalıştırır; kişi boşsa veritabanı sahibiyle.
-- p_ref verilirse dönen kimlik bu adla saklanır.
create function pg_temp.run(p_who text, p_sql text, p_ref text default null)
returns void
language plpgsql
as $$
declare
  v_result text;
begin
  if p_who is not null then
    perform tests.login(pg_temp.person(p_who));
  end if;

  execute p_sql into v_result;
  perform tests.logout();

  if p_ref is not null then
    insert into refs values (p_ref, v_result::uuid);
  end if;
end;
$$;

-- Fiyat verilmezse ilanın o anki fiyatıyla başvurur.
create function pg_temp.apply(
  p_ref text,
  p_who text,
  p_listing text,
  p_price integer default null,
  p_note text default null
)
returns void
language sql
as $$
  select pg_temp.run(
    p_who,
    format(
      'select public.apply_booking(%L, %s, %L)', pg_temp.ref(p_listing),
      coalesce(
        p_price,
        (select price from public.listings where id = pg_temp.ref(p_listing))
      ),
      p_note
    ),
    p_ref
  );
$$;

-- Rezervasyonu tek parametreyle çağrılan fonksiyonlar, ör. accept_booking.
create function pg_temp.act(p_who text, p_function text, p_booking text)
returns void
language sql
as $$
  select pg_temp.run(
    p_who, format('select public.%I(%L)', p_function, pg_temp.ref(p_booking))
  );
$$;

create function pg_temp.status(p_booking text)
returns text
language sql
stable
security definer
as $$
  select status::text from public.bookings where id = pg_temp.ref(p_booking);
$$;

-- Çağrının oluşturduğu sistem mesajları ("r1: metin") ve bildirimler
-- ("elif booking_accepted {içerik}"); kimliklerin yerinde kısa adlar durur.
create function pg_temp.effects(p_sql text)
returns setof text
language plpgsql
as $$
declare
  v_before uuid[] := array(
    select id from public.messages union all select id from public.notifications
  );
begin
  execute p_sql;

  return query
    select refs.name || ': ' || message.body
    from public.messages as message
    join refs on refs.id = message.booking_id
    where message.id <> all (v_before) and message.kind = 'system'
    union all
    select people.name || ' ' || notification.type || ' '
      || replace(notification.payload::text, refs.id::text, refs.name)
    from public.notifications as notification
    join people on people.id = notification.user_id
    join refs on refs.id = (notification.payload ->> 'booking_id')::uuid
    where notification.id <> all (v_before);
end;
$$;

-- Bir çağrının değiştirebileceği bütün tablolar.
create function pg_temp.state()
returns jsonb
language sql
stable
security definer
as $$
  select jsonb_build_object(
    'listings', (select jsonb_agg(to_jsonb(t) order by t.id) from public.listings as t),
    'bookings', (select jsonb_agg(to_jsonb(t) order by t.id) from public.bookings as t),
    'escrows', (select jsonb_agg(to_jsonb(t) order by t.id) from public.escrows as t),
    'wallets', (select jsonb_agg(to_jsonb(t) order by t.user_id) from public.wallets as t),
    'ledger', (select jsonb_agg(to_jsonb(t) order by t.id) from public.point_ledger as t),
    'conversations', (
      select jsonb_agg(to_jsonb(t) order by t.id) from public.conversations as t
    ),
    'messages', (select jsonb_agg(to_jsonb(t) order by t.id) from public.messages as t),
    'notifications', (
      select jsonb_agg(to_jsonb(t) order by t.id) from public.notifications as t
    )
  );
$$;

-- Kişinin çağrısının verilen kodla reddedildiğini ve hiçbir satırı
-- değiştirmediğini denetler.
create function pg_temp.rejected(
  p_who text,
  p_sql text,
  p_code text,
  p_name text
)
returns setof text
language plpgsql
as $$
declare
  v_before jsonb := pg_temp.state();
begin
  perform tests.login(pg_temp.person(p_who));
  return next throws_ok(p_sql, 'P0001', p_code, p_name);
  perform tests.logout();
  return next is(pg_temp.state(), v_before, p_name || ' (hiçbir satır değişmez)');
end;
$$;

-- 30 kredilik teklifte işi istenen duruma kadar normal çağrılarla götürür.
-- Alıcı ve satıcı farklı iki kişidir; ilan her iş için ayrı açılır.
create function pg_temp.open_booking(
  p_ref text,
  p_buyer text,
  p_seller text,
  p_status text
)
returns void
language plpgsql
as $$
begin
  perform pg_temp.new_listing('ilan_' || p_ref, p_seller, 'offer', 30);
  perform pg_temp.apply(p_ref, p_buyer, 'ilan_' || p_ref);

  if p_status <> 'requested' then
    perform pg_temp.act(p_seller, 'accept_booking', p_ref);
  end if;

  if p_status in ('delivered', 'completed') then
    perform pg_temp.act(p_seller, 'mark_delivered', p_ref);
  end if;

  if p_status = 'completed' then
    perform pg_temp.act(p_buyer, 'confirm_received', p_ref);
  elsif p_status = 'disputed' then
    perform pg_temp.run(p_buyer, format(
      'select public.open_dispute(%L, %L)', pg_temp.ref(p_ref), 'Eksik teslim'
    ));
  end if;
end;
$$;

select pg_temp.fund(name, 300) from people;


-- ---------------------------------------------------------------------------
-- İtiraz açma
-- ---------------------------------------------------------------------------

select pg_temp.open_booking('bekleyen', 'elif', 'selin', 'requested');
select pg_temp.open_booking('suren', 'elif', 'selin', 'accepted');
select pg_temp.open_booking('teslim', 'elif', 'selin', 'delivered');
select pg_temp.open_booking('biten', 'elif', 'selin', 'completed');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('selin', $$select public.open_dispute(pg_temp.ref('suren'), 'Neden')$$,
    'forbidden', '[FR-044 AC3] Satıcı itiraz açamaz'),
  ('kerem', $$select public.open_dispute(pg_temp.ref('suren'), 'Neden')$$,
    'forbidden', '[SEC-003] Taraf olmayan kişi itiraz açamaz'),
  ('burak', $$select public.open_dispute(pg_temp.ref('suren'), 'Neden')$$,
    'forbidden', '[SEC-003] Moderatör taraf olmadığı işe itiraz açamaz'),
  ('elif', $$select public.open_dispute(gen_random_uuid(), 'Neden')$$,
    'forbidden', 'Olmayan rezervasyona itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('suren'), '')$$,
    'invalid_input', '[FR-044 AC5] Nedeni boş itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('suren'), '   ')$$,
    'invalid_input', '[FR-044 AC5] Nedeni yalnız boşluk olan itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('suren'), null)$$,
    'invalid_input', '[FR-044 AC5] Nedensiz itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('suren'), repeat('ç', 501))$$,
    'invalid_input', '[FR-044 AC5] Nedeni 501 karakter olan itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('bekleyen'), 'Neden')$$,
    'state_changed', 'Kabul edilmemiş başvuruya itiraz açılamaz'),
  ('elif', $$select public.open_dispute(pg_temp.ref('biten'), 'Neden')$$,
    'state_changed', 'Tamamlanmış işe itiraz açılamaz')
) as call (who, sql, code, name);

create temporary table buyer_balance as select pg_temp.balance('elif') as amount;

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.run('elif', $call$
      select public.open_dispute(pg_temp.ref('suren'), '  ' || repeat('ç', 500) || ' ')
    $call$)
  $sql$)
$$, array[
  'suren: İtiraz açıldı. Moderatör bu sohbeti okuyabilir.',
  'selin dispute_opened {"booking_id": "suren"}'
], '[FR-044, FR-051] İtiraz sohbete düşer ve satıcıya bildirilir');

select results_eq($$
  select booking.status::text, booking.status_changed_at,
    booking.dispute_reason = repeat('ç', 500), escrow.status::text,
    pg_temp.balance('elif') = (select amount from buyer_balance)
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('suren')
$$, $$
  values ('disputed', now(), true, 'held', true)
$$, '[FR-044] 500 karakterlik neden kırpılıp saklanır; kredi emanette kalır');

select pg_temp.run(
  'elif', $$select public.open_dispute(pg_temp.ref('teslim'), 'Eksik teslim')$$
);

select is(
  pg_temp.status('teslim'), 'disputed', '[FR-044] Teslim edilmiş işe de itiraz açılır'
);

select pg_temp.rejected(who, sql, 'state_changed', name)
from (values
  ('elif', $$select public.open_dispute(pg_temp.ref('suren'), 'Neden')$$,
    'İtirazlı işe yeniden itiraz açılamaz'),
  ('elif', $$select public.confirm_received(pg_temp.ref('teslim'))$$,
    'İtirazlı iş onaylanamaz'),
  ('selin', $$select public.mark_delivered(pg_temp.ref('suren'))$$,
    'İtirazlı iş teslim edilemez'),
  ('selin', $$select public.cancel_booking(pg_temp.ref('suren'))$$,
    'İtirazlı iş iptal edilemez')
) as call (who, sql, name);


-- ---------------------------------------------------------------------------
-- Okuma yetkisi
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('kerem'));

select is_empty(
  $$select id from public.bookings where id = pg_temp.ref('suren')$$,
  '[T35] Öğrenci taraf olmadığı rezervasyonu okuyamaz'
);

select is_empty(
  $$select id from public.escrows where booking_id = pg_temp.ref('suren')$$,
  '[T35] Öğrenci taraf olmadığı emaneti okuyamaz'
);

select tests.login(pg_temp.person('burak'));

select results_eq($$
  select booking.status::text, escrow.amount
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('suren')
$$, $$
  values ('disputed', 30)
$$, '[T36] Moderatör itirazlı rezervasyonu ve emanetini okur');

select is_empty(
  $$select id from public.bookings where id = pg_temp.ref('biten')$$,
  '[T37] Moderatör itirazsız rezervasyonu okuyamaz'
);

select tests.logout();


-- ---------------------------------------------------------------------------
-- Karar yetkisi ve gerekçe
-- ---------------------------------------------------------------------------

select pg_temp.open_booking('mod_alici', 'burak', 'selin', 'disputed');
select pg_temp.open_booking('mod_satici', 'elif', 'burak', 'disputed');
select pg_temp.open_booking('admin_alici', 'ece', 'selin', 'disputed');
select pg_temp.open_booking('admin_satici', 'elif', 'ece', 'disputed');

select pg_temp.rejected(
  who,
  format(
    'select public.resolve_dispute(%L, %L, %L)', pg_temp.ref(booking), outcome, 'Test'
  ),
  'forbidden', name
)
from (values
  ('kerem', 'suren', 'refunded', '[FR-044 AC2, T5] Öğrenci itirazı çözemez'),
  ('elif', 'suren', 'refunded', '[FR-044 AC2] Alıcı kendi itirazını çözemez'),
  ('selin', 'suren', 'completed', '[FR-044 AC2] Satıcı itirazı çözemez'),
  ('burak', 'mod_alici', 'refunded',
    '[FR-044 AC4, T15] Moderatör alıcısı olduğu işin itirazını çözemez'),
  ('burak', 'mod_satici', 'completed',
    '[FR-044 AC4, T15] Moderatör satıcısı olduğu işin itirazını çözemez'),
  ('ece', 'admin_alici', 'refunded',
    '[FR-044 AC4] Admin alıcısı olduğu işin itirazını çözemez'),
  ('ece', 'admin_satici', 'completed',
    '[FR-044 AC4, T19] Admin satıcısı olduğu işin itirazını çözemez')
) as call (who, booking, outcome, name);

select pg_temp.rejected('burak', sql, code, name)
from (values
  ($$select public.resolve_dispute(gen_random_uuid(), 'refunded', 'Test')$$,
    'forbidden', 'Olmayan rezervasyonun itirazı çözülemez'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), 'refunded', '')$$,
    'invalid_input', '[FR-044 AC1] Gerekçesi boş karar kaydedilemez'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), 'refunded', '   ')$$,
    'invalid_input', '[FR-044 AC1] Gerekçesi yalnız boşluk olan karar kaydedilemez'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), 'completed', null)$$,
    'invalid_input', '[FR-044 AC1] Gerekçesiz karar kaydedilemez'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), 'refunded', repeat('ç', 501))$$,
    'invalid_input', '[FR-044] Gerekçe 500 karakteri aşamaz'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), 'cancelled', 'Test')$$,
    'invalid_input', '[FR-044] Karar yalnız completed ya da refunded olur'),
  ($$select public.resolve_dispute(pg_temp.ref('suren'), null, 'Test')$$,
    'invalid_input', '[FR-044] Karar boş olamaz'),
  ($$select public.resolve_dispute(pg_temp.ref('biten'), 'refunded', 'Test')$$,
    'state_changed', 'İtirazı olmayan iş hakkında karar verilemez')
) as call (sql, code, name);


-- ---------------------------------------------------------------------------
-- İade ve aktarım kararı
-- ---------------------------------------------------------------------------

update buyer_balance set amount = pg_temp.balance('elif');

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.run('burak', $call$
      select public.resolve_dispute(
        pg_temp.ref('suren'), 'refunded', '  ' || repeat('ç', 500) || ' '
      )
    $call$)
  $sql$)
$$, array[
  'suren: Moderatör karar verdi: kredi iade edildi.',
  'elif dispute_resolved {"booking_id": "suren"}',
  'selin dispute_resolved {"booking_id": "suren"}'
], '[FR-044, FR-051] İade kararı iki tarafa da yalnız dispute_resolved ile bildirilir');

select results_eq($$
  select booking.status::text, booking.status_changed_at, booking.completed_at,
    escrow.status::text, escrow.fee_amount, people.name,
    escrow.resolution_note = repeat('ç', 500), escrow.resolved_at
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  join people on people.id = escrow.resolved_by
  where booking.id = pg_temp.ref('suren')
$$, $$
  values ('refunded', now(), null::timestamptz, 'refunded', null::integer, 'burak',
    true, now())
$$, '[FR-044] Karar, veren moderatör, kırpılmış gerekçe ve an saklanır');

select is(
  pg_temp.balance('elif') - (select amount from buyer_balance), 30,
  '[FR-044 AC6] Yapılmayan işte refunded kararıyla kredinin tamamı alıcıya döner'
);

create temporary table seller_balance as select pg_temp.balance('selin') as amount;

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.run('ece', $call$
      select public.resolve_dispute(pg_temp.ref('teslim'), 'completed', 'İş yapılmış.')
    $call$)
  $sql$)
$$, array[
  'teslim: Moderatör karar verdi: kredi aktarıldı.',
  'elif dispute_resolved {"booking_id": "teslim"}',
  'selin dispute_resolved {"booking_id": "teslim"}'
], '[FR-044, FR-051] Admin de taraf olmadığı itirazı aktarımla çözer');

select results_eq($$
  select booking.status::text, booking.completed_at, escrow.status::text,
    escrow.fee_amount, people.name, escrow.resolution_note,
    pg_temp.balance('selin') - (select amount from seller_balance)
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  join people on people.id = escrow.resolved_by
  where booking.id = pg_temp.ref('teslim')
$$, $$
  values ('completed', now(), 'released', 3, 'ece', 'İş yapılmış.', 27)
$$, '[FR-044] completed kararında kredi aynı kesintiyle satıcıya geçer');

select pg_temp.rejected(
  'burak', $$select public.resolve_dispute(pg_temp.ref('suren'), 'completed', 'Test')$$,
  'state_changed', 'Çözülmüş itiraz hakkında yeniden karar verilemez'
);

-- Kişinin gördüğü, nedeni ve gerekçesi dolu itiraz sayısı.
create function pg_temp.seen_by(p_who text)
returns integer
language plpgsql
as $$
declare
  v_count integer;
begin
  perform tests.login(pg_temp.person(p_who));

  select count(*) into v_count
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('suren')
    and booking.dispute_reason is not null
    and escrow.resolution_note is not null;

  perform tests.logout();
  return v_count;
end;
$$;

-- Kararın ardından gerekçeyi iki taraf okur; moderatörün okuma hakkı biter.
select is(pg_temp.seen_by(who), expected, name)
from (values
  ('elif', 1, '[FR-044] Alıcı itiraz nedenini ve gerekçeyi okur'),
  ('selin', 1, '[FR-044] Satıcı itiraz nedenini ve gerekçeyi okur'),
  ('burak', 0, '[SEC-030] Karardan sonra moderatör rezervasyonu okuyamaz')
) as reader (who, expected, name);

-- Başka bir moderatör, taraf olan moderatörün itirazını çözer.
select pg_temp.run(
  'can', $$select public.resolve_dispute(pg_temp.ref('mod_satici'), 'refunded', 'Test')$$
);

select is(
  pg_temp.status('mod_satici'), 'refunded',
  '[FR-044 AC4] Tarafı olmayan başka bir moderatör aynı itirazı çözer'
);

select results_eq($$
  select circulating + held from private.credit_totals()
$$, $$
  select minted - burned from private.credit_totals()
$$, 'İtiraz kararlarından sonra denetim eşitliği sağlanır');

select * from finish();

rollback;
