-- İlan durumu: geçişler, bekleyen başvurular, yeniden açma, kapasite düzenleme.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(58);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p08l.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p08l.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p08l.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p08l.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('can', tests.create_user(
    'p08l.can@ogr.ornekuni.edu.tr', 'Can Demir', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p08l.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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

create function pg_temp.listing_status(p_listing text)
returns text
language sql
stable
security definer
as $$
  select status::text from public.listings where id = pg_temp.ref(p_listing);
$$;

create function pg_temp.set_status(p_who text, p_listing text, p_status text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.set_listing_status(%L, %L)', pg_temp.ref(p_listing), p_status
  ));
$$;

select pg_temp.fund(name, 300) from people;


-- ---------------------------------------------------------------------------
-- Geçişler
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('gecis', 'selin', 'offer', 30, 3);

select pg_temp.rejected(who, sql, code, name)
from (values
  ('elif', $$select public.set_listing_status(pg_temp.ref('gecis'), 'paused')$$,
    'forbidden', '[FR-034] Başkasının ilanının durumu değiştirilemez'),
  ('ece', $$select public.set_listing_status(pg_temp.ref('gecis'), 'closed')$$,
    'forbidden', '[FR-034] Admin başkasının ilanını bu fonksiyonla kapatamaz'),
  ('selin', $$select public.set_listing_status(gen_random_uuid(), 'paused')$$,
    'forbidden', 'Olmayan ilanın durumu değiştirilemez'),
  ('selin', $$select public.set_listing_status(pg_temp.ref('gecis'), 'removed')$$,
    'invalid_input', '[FR-034] İlan sahibi ilanını removed yapamaz'),
  ('selin', $$select public.set_listing_status(pg_temp.ref('gecis'), 'archived')$$,
    'invalid_input', 'Tanımsız durum reddedilir'),
  ('selin', $$select public.set_listing_status(pg_temp.ref('gecis'), null)$$,
    'invalid_input', 'Boş durum reddedilir'),
  ('selin', $$select public.set_listing_status(pg_temp.ref('gecis'), 'active')$$,
    'state_changed', '[FR-034] Aynı duruma geçilemez (active)')
) as call (who, sql, code, name);

select pg_temp.set_status('selin', 'gecis', 'paused');
select is(pg_temp.listing_status('gecis'), 'paused', '[FR-034] active → paused');

select pg_temp.rejected(
  'selin', $$select public.set_listing_status(pg_temp.ref('gecis'), 'paused')$$,
  'state_changed', '[FR-034] Aynı duruma geçilemez (paused)'
);

select pg_temp.set_status('selin', 'gecis', 'active');
select is(pg_temp.listing_status('gecis'), 'active', '[FR-034] paused → active');

select pg_temp.set_status('selin', 'gecis', 'closed');
select is(pg_temp.listing_status('gecis'), 'closed', '[FR-034] active → closed');

select pg_temp.rejected('selin', sql, 'state_changed', name)
from (values
  ($$select public.set_listing_status(pg_temp.ref('gecis'), 'closed')$$,
    '[FR-034] Aynı duruma geçilemez (closed)'),
  ($$select public.set_listing_status(pg_temp.ref('gecis'), 'paused')$$,
    '[FR-034] Kapalı ilan duraklatılamaz')
) as call (sql, name);

select pg_temp.set_status('selin', 'gecis', 'active');
select is(pg_temp.listing_status('gecis'), 'active', '[FR-034] closed → active');

select pg_temp.set_status('selin', 'gecis', 'paused');
select pg_temp.set_status('selin', 'gecis', 'closed');
select is(pg_temp.listing_status('gecis'), 'closed', '[FR-034] paused → closed');

update public.listings set status = 'removed' where id = pg_temp.ref('gecis');

select pg_temp.rejected(
  'selin',
  format('select public.set_listing_status(%L, %L)', pg_temp.ref('gecis'), status),
  'state_changed', '[FR-034 AC3] Kaldırılan ilan geri alınamaz: ' || status
)
from unnest(array['active', 'paused', 'closed']) as status;

select tests.login(pg_temp.person('selin'));

select throws_ok(
  $$update public.listings set status = 'active' where owner_id = auth.uid()$$,
  '42501', null, '[FR-034] İlanın durumu fonksiyon dışında değiştirilemez'
);

select tests.logout();


-- ---------------------------------------------------------------------------
-- Duraklatma
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('durak', 'selin', 'offer', 30, 3);
select pg_temp.apply('d1', 'elif', 'durak');
select pg_temp.set_status('selin', 'durak', 'paused');

select is(
  pg_temp.status('d1'), 'requested',
  '[FR-034 AC1] Duraklatılan ilanın bekleyen başvurusu olduğu gibi kalır'
);

select pg_temp.rejected(
  'kerem', $$select public.apply_booking(pg_temp.ref('durak'), 30, null)$$,
  'state_changed', '[FR-034 AC1] Duraklatılan ilan başvuru almaz'
);

select tests.login(pg_temp.person('kerem'));

select is_empty(
  $$select id from public.listings where id = pg_temp.ref('durak')$$,
  '[FR-034 AC1] Duraklatılan ilan başkasına görünmez'
);

select tests.logout();
select pg_temp.act('selin', 'accept_booking', 'd1');

select results_eq($$
  select pg_temp.status('d1'), pg_temp.listing_status('durak')
$$, $$
  values ('accepted', 'paused')
$$, '[FR-034] Duraklatılmış teklifin başvurusu kabul edilebilir; ilan paused kalır');

select pg_temp.new_listing('durak_talep', 'selin', 'request', 10);
select pg_temp.apply('d2', 'elif', 'durak_talep');
select pg_temp.set_status('selin', 'durak_talep', 'paused');
select pg_temp.act('selin', 'accept_booking', 'd2');

select is(
  pg_temp.listing_status('durak_talep'), 'closed',
  '[FR-034 AC4] Duraklatılmış talepte başvuru kabul edilince ilan kapanır'
);


-- ---------------------------------------------------------------------------
-- Kapatma
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('kapanan', 'selin', 'offer', 30, 9);
select pg_temp.apply('k1', 'elif', 'kapanan');
select pg_temp.apply('k2', 'kerem', 'kapanan');
select pg_temp.apply('k3', 'burak', 'kapanan');
select pg_temp.apply('k4', 'can', 'kapanan');
select pg_temp.apply('k5', 'ece', 'kapanan');
select pg_temp.act('selin', 'accept_booking', 'k3');
select pg_temp.act('selin', 'accept_booking', 'k4');
select pg_temp.act('selin', 'mark_delivered', 'k4');
select pg_temp.act('selin', 'accept_booking', 'k5');
select pg_temp.run('ece', $$select public.open_dispute(pg_temp.ref('k5'), 'Eksik')$$);

create temporary table balances as
select people.name, pg_temp.balance(people.name) as amount from people;

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.set_status('selin', 'kapanan', 'closed')$sql$)
$$, array[
  'k1: Başvuru reddedildi.',
  'k2: Başvuru reddedildi.',
  'elif booking_rejected {"booking_id": "k1"}',
  'kerem booking_rejected {"booking_id": "k2"}'
], '[FR-034 AC2] İlan kapanınca yalnız bekleyen başvurular reddedilir ve bildirilir');

select results_eq($$
  select refs.name, booking.status::text, escrow.status::text
  from public.bookings as booking
  join refs on refs.id = booking.id
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.listing_id = pg_temp.ref('kapanan')
  order by refs.name
$$, $$
  values ('k1', 'rejected', 'refunded'), ('k2', 'rejected', 'refunded'),
    ('k3', 'accepted', 'held'), ('k4', 'delivered', 'held'), ('k5', 'disputed', 'held')
$$, '[FR-034 AC2] Kabul edilmiş, teslim edilmiş ve itirazlı işler sürer');

select results_eq($$
  select name, pg_temp.balance(name) - amount from balances order by name
$$, $$
  values ('burak', 0), ('can', 0), ('ece', 0), ('elif', 30), ('kerem', 30), ('selin', 0)
$$, '[FR-034 AC2] Yalnız reddedilen iki başvurunun kredisi döner');


-- ---------------------------------------------------------------------------
-- Talep ilanını yeniden açma
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('talep', 'selin', 'request', 10);
select pg_temp.apply('t1', 'elif', 'talep');
select pg_temp.act('selin', 'accept_booking', 't1');

select pg_temp.rejected(
  'selin', $$select public.set_listing_status(pg_temp.ref('talep'), 'active')$$,
  'state_changed', '[FR-031 AC6] Kabul edilmiş işi olan talep yeniden açılamaz'
);

select pg_temp.act('elif', 'mark_delivered', 't1');

select pg_temp.rejected(
  'selin', $$select public.set_listing_status(pg_temp.ref('talep'), 'active')$$,
  'state_changed', '[FR-031 AC6] Teslim edilmiş işi olan talep yeniden açılamaz'
);

select pg_temp.run('selin', $$select public.open_dispute(pg_temp.ref('t1'), 'Eksik')$$);
select pg_temp.set_status('selin', 'talep', 'active');

select is(
  pg_temp.listing_status('talep'), 'active',
  '[FR-031] İtirazlı iş yer tutmaz; talep yeniden açılır'
);

select pg_temp.new_listing('talep2', 'selin', 'request', 10);
select pg_temp.apply('t2', 'elif', 'talep2');
select pg_temp.act('selin', 'accept_booking', 't2');
select pg_temp.act('elif', 'cancel_booking', 't2');

select is(
  pg_temp.listing_status('talep2'), 'closed',
  '[FR-031 AC4] Kabul edilmiş iş iptal edilince talep kapalı kalır'
);

select pg_temp.set_status('selin', 'talep2', 'active');
select pg_temp.apply('t3', 'kerem', 'talep2');

select results_eq($$
  select pg_temp.listing_status('talep2'), pg_temp.status('t3')
$$, $$
  values ('active', 'requested')
$$, '[FR-031 AC4] Sahibi yeniden açınca talep yeni başvuru alır');

-- Teklifte süren iş yeniden açmayı engellemez.
select pg_temp.set_status('selin', 'kapanan', 'active');

select is(
  pg_temp.listing_status('kapanan'), 'active',
  '[FR-034] Süren işi olan teklif yeniden açılabilir'
);


-- ---------------------------------------------------------------------------
-- Dolu yer sayısı ve kapasite düzenleme
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('elif'));

select is(
  public.get_listing_active_count(pg_temp.ref('kapanan')), 2,
  'Dolu yer sayısı kabul ve teslim edilmiş işlerdir; itirazlı ve biten iş sayılmaz'
);

select tests.logout();

-- d1'in ilanı duraklatılmıştır: tarafı ve sahibi görür, başkası görmez.
select pg_temp.rejected(
  'kerem', $$select public.get_listing_active_count(pg_temp.ref('durak'))$$,
  'forbidden', 'Göremediği ilanın dolu yer sayısını okuyamaz'
);

select tests.login(pg_temp.person('elif'));

select is(
  public.get_listing_active_count(pg_temp.ref('durak')), 1,
  'Rezervasyonun tarafı duraklatılmış ilanın dolu yer sayısını okur'
);

select tests.login(pg_temp.person('selin'));

select throws_ok($$
  update public.listings
  set capacity = 1, title = 'Yeni başlık'
  where id = pg_temp.ref('kapanan')
$$, 'P0001', 'capacity_full', '[FR-031 AC7] Kapasite süren iki işin altına inemez');

select results_eq($$
  select title, capacity from public.listings where id = pg_temp.ref('kapanan')
$$, $$
  values ('Integral alıştırması', 9)
$$, '[FR-031 AC7] Reddedilen düzenlemenin öteki alanları da kaydedilmez');

select lives_ok($$
  update public.listings
  set capacity = 2, title = 'Yeni başlık'
  where id = pg_temp.ref('kapanan')
$$, '[FR-031 AC7] Kapasite süren iş sayısına eşitlenebilir');

select results_eq($$
  select title, capacity from public.listings where id = pg_temp.ref('kapanan')
$$, $$
  values ('Yeni başlık', 2)
$$, '[FR-031 AC7] Kapasite 2 olarak kaydedilir');

select throws_ok($$
  update public.listings set capacity = 2 where id = pg_temp.ref('talep2')
$$, '23514', null, '[FR-031] Talebin kapasitesi 1''dir');

select tests.logout();

select * from finish();

rollback;
