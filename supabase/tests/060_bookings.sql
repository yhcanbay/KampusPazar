-- Rezervasyonlar: başvuru, kabul, ret, iptal, teslim, onay, otomatik tamamlama.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(171);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p08.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p08.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p08.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p08.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('can', tests.create_user(
    'p08.can@ogr.ornekuni.edu.tr', 'Can Demir', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p08.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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


-- ---------------------------------------------------------------------------
-- Teklif ilanına başvuru
-- ---------------------------------------------------------------------------

select pg_temp.fund('elif', 50);
select pg_temp.fund('kerem', 20);
select pg_temp.new_listing('teklif', 'selin', 'offer', 30, 2);

select bag_eq($$
  select pg_temp.effects(
    $sql$select pg_temp.apply('r1', 'elif', 'teklif', 30, '  Vize öncesi.  ')$sql$
  )
$$, array[
  'r1: Elif Aydın başvurdu.',
  'selin booking_requested {"booking_id": "r1"}'
], '[FR-051 AC1] Başvuru sohbete düşer ve ilan sahibine bildirilir');

select results_eq($$
  select applicant.name, buyer.name, seller.name, booking.price_snapshot,
    booking.fee_percent_snapshot, booking.status::text, booking.note
  from public.bookings as booking
  join people as applicant on applicant.id = booking.applicant_id
  join people as buyer on buyer.id = booking.buyer_id
  join people as seller on seller.id = booking.seller_id
  where booking.id = pg_temp.ref('r1')
$$, $$
  values ('elif', 'elif', 'selin', 30, 10, 'requested', 'Vize öncesi.')
$$, 'Teklifte başvuran öder; fiyat, kesinti oranı ve kırpılmış not saklanır');

select is(
  pg_temp.balance('elif'), 20,
  '[FR-040 AC1] 50 kredisi olan öğrenci 30 kredilik teklife başvurunca bakiyesi 20 olur'
);

select results_eq($$
  select amount, status::text, fee_amount
  from public.escrows where booking_id = pg_temp.ref('r1')
$$, $$
  values (30, 'held', null::integer)
$$, '[FR-040 AC1] 30 kredi emanete alınır');

select results_eq($$
  select people.name, entry.amount, entry.balance_after, entry.type::text,
    entry.ref_type, entry.note
  from public.point_ledger as entry
  join people on people.id = entry.user_id
  where entry.ref_id = pg_temp.ref('r1')
$$, $$
  values ('elif', -30, 20, 'escrow_hold', 'booking', null::text)
$$, '[FR-040 AC1] Defterde −30 tutarlı tek escrow_hold satırı oluşur');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('kerem', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
    'insufficient_balance',
    '[FR-040 AC2] 20 kredisi olan öğrenci 30 kredilik teklife başvuramaz'),
  ('selin', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
    'forbidden', '[FR-033 AC1] Kullanıcı kendi ilanına başvuramaz'),
  ('elif', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
    'state_changed', 'Açık rezervasyonu olan aynı ilana yeniden başvuramaz'),
  -- Kerem'in bakiyesi de yetmiyor; önce fiyat denetlenir.
  ('kerem', $$select public.apply_booking(pg_temp.ref('teklif'), 25, null)$$,
    'price_changed', '[FR-045] Görülen fiyat ilanınkinden farklıysa başvuru açılmaz'),
  ('kerem', $$select public.apply_booking(pg_temp.ref('teklif'), null, null)$$,
    'price_changed', '[FR-045] Fiyatsız başvuru açılmaz'),
  -- Not, fiyattan önce denetlenir.
  ('kerem', $$select public.apply_booking(pg_temp.ref('teklif'), 25, repeat('a', 501))$$,
    'invalid_input', 'Not 500 karakteri aşamaz'),
  ('kerem', $$select public.apply_booking(gen_random_uuid(), 30, null)$$,
    'state_changed', 'Olmayan ilana başvurulamaz'),
  ('kerem', $$select public.apply_booking(null, 30, null)$$,
    'state_changed', 'Kimliği boş ilana başvurulamaz')
) as call (who, sql, code, name);

update public.profiles set status = 'suspended' where id = pg_temp.person('selin');

select pg_temp.rejected(
  'burak', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
  'state_changed', 'Sahibi askıda olan ilana başvurulamaz'
);

update public.profiles set status = 'active' where id = pg_temp.person('selin');

select pg_temp.fund('burak', 100);

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person('selin'), pg_temp.person('burak'));

select pg_temp.rejected(
  'burak', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
  'state_changed', '[FR-033] İlan sahibinin engellediği kişi başvuramaz'
);

update public.blocks
set blocker_id = blocked_id, blocked_id = blocker_id;

select pg_temp.rejected(
  'burak', $$select public.apply_booking(pg_temp.ref('teklif'), 30, null)$$,
  'state_changed', '[FR-033] İlan sahibini engelleyen kişi başvuramaz'
);

update public.blocks
set blocker_id = pg_temp.person('elif'), blocked_id = pg_temp.person('selin');

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'accept_booking', 'r1')$sql$)
$$, array[
  'r1: Başvuru kabul edildi.',
  'elif booking_accepted {"booking_id": "r1"}'
], '[FR-070 AC1, FR-033] Kabul başvurana bildirilir; süren iş engellemeden etkilenmez');

delete from public.blocks;

select results_eq($$
  select status::text, accepted_at, status_changed_at, delivered_at, completed_at
  from public.bookings where id = pg_temp.ref('r1')
$$, $$
  values ('accepted', now(), now(), null::timestamptz, null::timestamptz)
$$, 'Kabulde kabul anı ve durum değişikliği anı yazılır');

select is(
  pg_temp.balance('elif'), 20, 'Teklifte kabul yeni bir kredi hareketi yapmaz'
);

-- Boş ve en uzun not.
select pg_temp.new_listing('notlar', 'selin', 'request', 1);
select pg_temp.apply('bos_not', 'elif', 'notlar', 1, '   ');
select pg_temp.apply('uzun_not', 'kerem', 'notlar', 1, '  ' || repeat('👍', 500) || ' ');

select results_eq($$
  select refs.name, char_length(booking.note)
  from public.bookings as booking
  join refs on refs.id = booking.id
  where booking.listing_id = pg_temp.ref('notlar')
  order by refs.name
$$, $$
  values ('bos_not', null::integer), ('uzun_not', 500)
$$, 'Boş not null yazılır; uzunluk kırpıldıktan sonra kod noktasıyla ölçülür');


-- ---------------------------------------------------------------------------
-- Kabul ve kapasite
-- ---------------------------------------------------------------------------

select pg_temp.apply('r2', 'burak', 'teklif');
select pg_temp.fund('kerem', 100);
select pg_temp.apply('r3', 'kerem', 'teklif');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('burak', $$select public.accept_booking(pg_temp.ref('r2'))$$, 'forbidden',
    '[SEC-003] Başvuran kendi başvurusunu kabul edemez'),
  ('ece', $$select public.accept_booking(pg_temp.ref('r2'))$$, 'forbidden',
    '[SEC-003] Admin taraf olmadığı başvuruyu kabul edemez'),
  ('selin', $$select public.accept_booking(gen_random_uuid())$$, 'forbidden',
    'Olmayan rezervasyon kabul edilemez'),
  ('selin', $$select public.accept_booking(pg_temp.ref('r1'))$$, 'state_changed',
    'Kabul edilmiş başvuru yeniden kabul edilemez')
) as call (who, sql, code, name);

select pg_temp.act('selin', 'accept_booking', 'r2');

select pg_temp.rejected(
  'selin', $$select public.accept_booking(pg_temp.ref('r3'))$$, 'capacity_full',
  '[FR-031 AC1] Kapasite 2 iken iki kabulden sonra üçüncü kabul edilemez'
);

select pg_temp.act('selin', 'mark_delivered', 'r1');

select pg_temp.rejected(
  'selin', $$select public.accept_booking(pg_temp.ref('r3'))$$, 'capacity_full',
  '[FR-031] Teslim edilmiş iş de yer tutar'
);

select pg_temp.act('elif', 'confirm_received', 'r1');
select pg_temp.act('selin', 'accept_booking', 'r3');

select is(
  pg_temp.status('r3'), 'accepted',
  '[FR-031 AC2] İşlerden biri tamamlanınca üçüncü başvuru kabul edilir'
);

select pg_temp.new_listing('tek_yer', 'selin', 'offer', 1, 1);
select pg_temp.apply('r4', 'elif', 'tek_yer');
select pg_temp.apply('r5', 'kerem', 'tek_yer');
select pg_temp.act('selin', 'accept_booking', 'r4');

create function pg_temp.reapply(p_status text)
returns setof text
language sql
as $$
  select pg_temp.rejected(
    'elif', $sql$select public.apply_booking(pg_temp.ref('tek_yer'), 1, null)$sql$,
    'state_changed', 'Aynı ilanda işi ' || p_status || ' olan yeniden başvuramaz'
  );
$$;

select pg_temp.reapply('accepted');
select pg_temp.act('selin', 'mark_delivered', 'r4');
select pg_temp.reapply('delivered');
select pg_temp.run('elif', $$select public.open_dispute(pg_temp.ref('r4'), 'Gelmedi')$$);
select pg_temp.reapply('disputed');
select pg_temp.act('selin', 'accept_booking', 'r5');

select is(
  pg_temp.status('r5'), 'accepted',
  '[FR-031 AC5] Tek yerli teklifte iş itirazlı olunca yeni başvuru kabul edilir'
);


-- ---------------------------------------------------------------------------
-- Talep ilanı
-- ---------------------------------------------------------------------------

select pg_temp.fund('kerem', 19);
select pg_temp.new_listing('talep', 'kerem', 'request', 20);

select pg_temp.apply('t1', 'elif', 'talep');
select pg_temp.apply('t2', 'selin', 'talep');
select pg_temp.apply('t3', 'burak', 'talep');
select pg_temp.apply('t4', 'can', 'talep');
select pg_temp.apply('t5', 'ece', 'talep');

select results_eq($$
  select buyer.name, seller.name, booking.applicant_id = booking.seller_id
  from public.bookings as booking
  join people as buyer on buyer.id = booking.buyer_id
  join people as seller on seller.id = booking.seller_id
  where booking.id = pg_temp.ref('t2')
$$, $$
  values ('kerem', 'selin', true)
$$, 'Talepte ilan sahibi öder, başvuran kazanır');

select results_eq($$
  select pg_temp.balance('kerem'), count(*)
  from public.escrows as escrow
  join public.bookings as booking on booking.id = escrow.booking_id
  where booking.listing_id = pg_temp.ref('talep')
$$, $$
  values (19, 0::bigint)
$$, '[FR-040 AC3] Talebe yapılan beş başvuru ilan sahibinin bakiyesini değiştirmez');

select pg_temp.rejected(
  'kerem', $$select public.accept_booking(pg_temp.ref('t2'))$$, 'insufficient_balance',
  'Talep sahibinin bakiyesi yetmiyorsa başvuruyu kabul edemez'
);

select pg_temp.fund('kerem', 50);

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('kerem', 'accept_booking', 't2')$sql$)
$$, array[
  't2: Başvuru kabul edildi.',
  't1: Başvuru reddedildi.',
  't3: Başvuru reddedildi.',
  't4: Başvuru reddedildi.',
  't5: Başvuru reddedildi.',
  'selin booking_accepted {"booking_id": "t2"}',
  'elif booking_rejected {"booking_id": "t1"}',
  'burak booking_rejected {"booking_id": "t3"}',
  'can booking_rejected {"booking_id": "t4"}',
  'ece booking_rejected {"booking_id": "t5"}'
], '[FR-031 AC3] Talepte biri kabul edilince ötekiler reddedilir ve hepsine bildirilir');

select results_eq($$
  select refs.name, booking.status::text
  from public.bookings as booking
  join refs on refs.id = booking.id
  where booking.listing_id = pg_temp.ref('talep')
  order by refs.name
$$, $$
  values ('t1', 'rejected'), ('t2', 'accepted'), ('t3', 'rejected'),
    ('t4', 'rejected'), ('t5', 'rejected')
$$, '[FR-031 AC3] Kabul edilen dışındaki dört başvuru rejected olur');

select is(
  (select status::text from public.listings where id = pg_temp.ref('talep')),
  'closed', '[FR-031 AC3] Kabulden sonra talep ilanı kapanır'
);

select results_eq($$
  select refs.name, escrow.amount, escrow.status::text, pg_temp.balance('kerem')
  from public.escrows as escrow
  join public.bookings as booking on booking.id = escrow.booking_id
  join refs on refs.id = booking.id
  where booking.listing_id = pg_temp.ref('talep')
$$, $$
  values ('t2', 20, 'held', 30)
$$, '[FR-040 AC3] Beş başvuruda tek emanet oluşur; bakiye yalnız bir kez düşer');

select results_eq($$
  select people.name, entry.amount, entry.type::text
  from public.point_ledger as entry
  join people on people.id = entry.user_id
  join public.bookings as booking on booking.id = entry.ref_id
  where booking.listing_id = pg_temp.ref('talep')
$$, $$
  values ('kerem', -20, 'escrow_hold')
$$, '[FR-041] Emaneti olmayan başvurunun reddi defterde iade satırı oluşturmaz');


-- ---------------------------------------------------------------------------
-- Ret ve iptal
-- ---------------------------------------------------------------------------

select pg_temp.fund('elif', 100);
select pg_temp.new_listing('iade', 'selin', 'offer', 30, 5);
select pg_temp.apply('i1', 'elif', 'iade');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('elif', $$select public.reject_booking(pg_temp.ref('i1'))$$, 'forbidden',
    '[SEC-003] Başvuran kendi başvurusunu reddedemez'),
  ('ece', $$select public.reject_booking(pg_temp.ref('i1'))$$, 'forbidden',
    '[SEC-003] Admin taraf olmadığı başvuruyu reddedemez'),
  ('selin', $$select public.reject_booking(gen_random_uuid())$$, 'forbidden',
    'Olmayan rezervasyon reddedilemez'),
  ('selin', $$select public.cancel_booking(pg_temp.ref('i1'))$$, 'state_changed',
    'Satıcı kabul etmediği başvuruyu iptal edemez'),
  ('kerem', $$select public.cancel_booking(pg_temp.ref('i1'))$$, 'forbidden',
    '[SEC-003] Taraf olmayan kişi iptal edemez'),
  ('elif', $$select public.cancel_booking(gen_random_uuid())$$, 'forbidden',
    'Olmayan rezervasyon iptal edilemez')
) as call (who, sql, code, name);

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'reject_booking', 'i1')$sql$)
$$, array[
  'i1: Başvuru reddedildi.',
  'elif booking_rejected {"booking_id": "i1"}'
], '[FR-051 AC1] Ret sohbete düşer ve başvurana bildirilir');

select results_eq($$
  select booking.status::text, booking.status_changed_at, escrow.status::text,
    escrow.fee_amount, pg_temp.balance('elif')
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('i1')
$$, $$
  values ('rejected', now(), 'refunded', null::integer, 100)
$$, '[FR-041 AC1] Ret edilince 30 kredinin tamamı alıcıya döner');

select bag_eq($$
  select entry.type::text || ' ' || entry.amount || ' ' || entry.balance_after
  from public.point_ledger as entry
  where entry.ref_type = 'booking' and entry.ref_id = pg_temp.ref('i1')
$$, array['escrow_hold -30 70', 'escrow_refund 30 100'],
  '[FR-041 AC1] Defterde escrow_refund satırı oluşur');

select pg_temp.rejected(
  'selin', $$select public.reject_booking(pg_temp.ref('i1'))$$, 'state_changed',
  'Reddedilmiş başvuru yeniden reddedilemez'
);

select is(
  private.refund_escrow(pg_temp.ref('i1')), false,
  'İade edilmiş emanet ikinci kez iade edilmez'
);

select is(pg_temp.balance('elif'), 100, 'İkinci iade denemesi bakiyeyi değiştirmez');

select throws_ok(
  $$select private.release_escrow(pg_temp.ref('i1'))$$, 'P0001', 'state_changed',
  'İade edilmiş emanet satıcıya aktarılamaz'
);

select pg_temp.apply('i2', 'elif', 'iade');

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('elif', 'cancel_booking', 'i2')$sql$)
$$, array[
  'i2: Başvuru geri çekildi.',
  'selin booking_withdrawn {"booking_id": "i2"}'
], '[FR-051 AC1] Başvuran vazgeçince ilan sahibine bildirilir');

select results_eq($$
  select booking.status::text, booking.cancelled_at, people.name, pg_temp.balance('elif')
  from public.bookings as booking
  join people on people.id = booking.cancelled_by
  where booking.id = pg_temp.ref('i2')
$$, $$
  values ('cancelled', now(), 'elif', 100)
$$, '[FR-041] Vazgeçen başvuranın kredisi döner; iptal eden ve anı yazılır');

select pg_temp.apply('i3', 'elif', 'iade');
select pg_temp.act('selin', 'accept_booking', 'i3');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('elif', $$select public.cancel_booking(pg_temp.ref('i3'))$$, 'state_changed',
    '[FR-041 AC2, T16] Alıcı kabul edilmiş işi iptal edemez'),
  ('kerem', $$select public.cancel_booking(pg_temp.ref('t2'))$$, 'forbidden',
    '[FR-041 AC2] Talep sahibi kabul ettiği işi iptal edemez'),
  ('selin', $$select public.reject_booking(pg_temp.ref('i3'))$$, 'state_changed',
    'Kabul edilmiş başvuru reddedilemez')
) as call (who, sql, code, name);

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'cancel_booking', 'i3')$sql$)
$$, array[
  'i3: İş iptal edildi. Kredi geri döndü.',
  'elif booking_cancelled {"booking_id": "i3"}'
], '[FR-051 AC1] Satıcı iptal edince alıcıya bildirilir');

select results_eq($$
  select booking.status::text, booking.cancelled_at, people.name,
    escrow.status::text, pg_temp.balance('elif')
  from public.bookings as booking
  join people on people.id = booking.cancelled_by
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('i3')
$$, $$
  values ('cancelled', now(), 'selin', 'refunded', 100)
$$, '[FR-041 AC3] Satıcı iptal edince emanetin tamamı alıcıya döner');

-- Talep ilanında başvuran aynı zamanda satıcıdır.
select pg_temp.new_listing('talep2', 'kerem', 'request', 10);
select pg_temp.apply('t6', 'selin', 'talep2');

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'cancel_booking', 't6')$sql$)
$$, array[
  't6: Başvuru geri çekildi.',
  'kerem booking_withdrawn {"booking_id": "t6"}'
], 'Talebe başvuran vazgeçince talep sahibine bildirilir');

select is_empty($$
  select entry.id from public.point_ledger as entry where entry.ref_id = pg_temp.ref('t6')
$$, '[FR-041] Kabul edilmemiş talep başvurusundan vazgeçmek kredi hareketi yapmaz');

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'cancel_booking', 't2')$sql$)
$$, array[
  't2: İş iptal edildi. Kredi geri döndü.',
  'kerem booking_cancelled {"booking_id": "t2"}'
], 'Talebin kabul edilen satıcısı işi iptal eder');

select is(
  pg_temp.balance('kerem'), 50,
  '[FR-041 AC3] Talepte satıcı iptal edince kredi talep sahibine döner'
);


-- ---------------------------------------------------------------------------
-- Teslim ve onay
-- ---------------------------------------------------------------------------

select pg_temp.fund('selin', 100);
select pg_temp.new_listing('is', 'selin', 'offer', 30, 9);
select pg_temp.apply('k1', 'elif', 'is');

select pg_temp.rejected(
  'selin', $$select public.mark_delivered(pg_temp.ref('k1'))$$, 'state_changed',
  'Kabul edilmemiş iş teslim edilemez'
);

select pg_temp.act('selin', 'accept_booking', 'k1');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('elif', $$select public.mark_delivered(pg_temp.ref('k1'))$$, 'forbidden',
    '[SEC-003] Alıcı işi teslim edemez'),
  ('ece', $$select public.mark_delivered(pg_temp.ref('k1'))$$, 'forbidden',
    '[SEC-003] Admin taraf olmadığı işi teslim edemez'),
  ('selin', $$select public.mark_delivered(gen_random_uuid())$$, 'forbidden',
    'Olmayan rezervasyon teslim edilemez'),
  ('elif', $$select public.confirm_received(pg_temp.ref('k1'))$$, 'state_changed',
    'Teslim edilmemiş iş onaylanamaz')
) as call (who, sql, code, name);

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('selin', 'mark_delivered', 'k1')$sql$)
$$, array[
  'k1: Selin Koç işi tamamladığını bildirdi.',
  'elif booking_delivered {"booking_id": "k1"}'
], '[FR-051 AC1] Teslim sohbete düşer ve alıcıya bildirilir');

select results_eq($$
  select status::text, delivered_at, status_changed_at
  from public.bookings where id = pg_temp.ref('k1')
$$, $$
  values ('delivered', now(), now())
$$, 'Teslim anı yazılır');

select pg_temp.rejected(who, sql, code, name)
from (values
  ('selin', $$select public.confirm_received(pg_temp.ref('k1'))$$, 'forbidden',
    '[FR-042 AC2] Satıcı kendi adına onay veremez'),
  ('ece', $$select public.confirm_received(pg_temp.ref('k1'))$$, 'forbidden',
    '[SEC-003] Admin taraf olmadığı işi onaylayamaz'),
  ('elif', $$select public.confirm_received(gen_random_uuid())$$, 'forbidden',
    'Olmayan rezervasyon onaylanamaz'),
  ('selin', $$select public.mark_delivered(pg_temp.ref('k1'))$$, 'state_changed',
    'Teslim edilmiş iş yeniden teslim edilemez'),
  ('selin', $$select public.cancel_booking(pg_temp.ref('k1'))$$, 'state_changed',
    'Satıcı teslim ettiği işi iptal edemez')
) as call (who, sql, code, name);

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('elif', 'confirm_received', 'k1')$sql$)
$$, array[
  'k1: Yardım onaylandı. Kredi aktarıldı.',
  'selin booking_completed {"amount": 27, "booking_id": "k1"}'
], '[FR-051 AC1] Onay satıcıya, geçen tutarla bildirilir');

select results_eq($$
  select booking.status::text, booking.completed_at, escrow.status::text,
    escrow.fee_amount, pg_temp.balance('selin')
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('k1')
$$, $$
  values ('completed', now(), 'released', 3, 127)
$$, '[FR-042 AC1] Satıcının bakiyesi 27 artar, 3 kredi yakılır');

select results_eq($$
  select people.name, entry.amount, entry.balance_after, entry.note
  from public.point_ledger as entry
  join people on people.id = entry.user_id
  where entry.type = 'escrow_release' and entry.ref_id = pg_temp.ref('k1')
$$, $$
  values ('selin', 27, 127, null::text)
$$, '[FR-042 AC1] Defterde +27 tutarlı tek escrow_release satırı oluşur');

select pg_temp.rejected(
  'elif', $$select public.confirm_received(pg_temp.ref('k1'))$$, 'state_changed',
  'Tamamlanmış iş yeniden onaylanamaz'
);

-- Kabulden teslime, oradan onaya kadar götürür.
create function pg_temp.deliver(p_booking text)
returns void
language sql
as $$
  select pg_temp.act('selin', 'accept_booking', p_booking);
  select pg_temp.act('selin', 'mark_delivered', p_booking);
$$;

select pg_temp.new_listing('kucuk', 'selin', 'offer', 5, 9);
select pg_temp.apply('k2', 'elif', 'kucuk');
select pg_temp.deliver('k2');

select bag_eq($$
  select pg_temp.effects($sql$select pg_temp.act('elif', 'confirm_received', 'k2')$sql$)
$$, array[
  'k2: Yardım onaylandı. Kredi aktarıldı.',
  'selin booking_completed {"amount": 5, "booking_id": "k2"}'
], '[FR-042] 5 kredide kesinti 0 olur ve satıcıya 5 kredi geçer');

select is(
  (select fee_amount from public.escrows where booking_id = pg_temp.ref('k2')), 0,
  '[FR-042] Kesinti 0 olarak yazılır'
);


-- ---------------------------------------------------------------------------
-- Dondurulan fiyat ve kesinti oranı
-- ---------------------------------------------------------------------------

select pg_temp.fund('elif', 100);
select pg_temp.fund('kerem', 100);
select pg_temp.fund('selin', 0);
select pg_temp.new_listing('donuk', 'selin', 'offer', 30, 9);
select pg_temp.apply('d1', 'elif', 'donuk');
select pg_temp.apply('d2', 'kerem', 'donuk');

update public.listings set price = 50 where id = pg_temp.ref('donuk');
update public.economy_settings set value = 20 where key = 'platform_fee_percent';

select pg_temp.rejected(
  'burak', $$select public.apply_booking(pg_temp.ref('donuk'), 30, null)$$,
  'price_changed',
  '[FR-045 AC3] İlanın fiyatı bu arada 50 olduysa 30 kredilik başvuru açılmaz'
);

select pg_temp.deliver('d1');
select pg_temp.act('elif', 'confirm_received', 'd1');
select pg_temp.act('selin', 'reject_booking', 'd2');

select results_eq($$
  select refs.name, escrow.amount, escrow.status::text, escrow.fee_amount
  from public.escrows as escrow
  join refs on refs.id = escrow.booking_id
  where refs.name in ('d1', 'd2')
  order by refs.name
$$, $$
  values ('d1', 30, 'released', 3), ('d2', 30, 'refunded', null)
$$, '[FR-045 AC1, AC2] Emanet 30, kesinti başvuru anındaki %10 ile 3 kredidir');

select results_eq($$
  select pg_temp.balance('selin'), pg_temp.balance('elif'), pg_temp.balance('kerem')
$$, $$
  values (27, 70, 100)
$$, '[FR-045 AC1] Aktarım ve iade de 30 kredi üzerinden yapılır');

update public.economy_settings set value = 10 where key = 'platform_fee_percent';


-- ---------------------------------------------------------------------------
-- Kredi sınırları
-- ---------------------------------------------------------------------------

select pg_temp.fund('elif', 2147483647);
select pg_temp.fund('selin', 0);
select pg_temp.new_listing('en_buyuk', 'selin', 'offer', 2147483647, 1);
select pg_temp.apply('b1', 'elif', 'en_buyuk');
select pg_temp.deliver('b1');
select pg_temp.act('elif', 'confirm_received', 'b1');

select results_eq($$
  select fee_amount, pg_temp.balance('selin'), pg_temp.balance('elif')
  from public.escrows where booking_id = pg_temp.ref('b1')
$$, $$
  values (214748364, 1932735283, 0)
$$, 'En büyük fiyatta kesinti ve net tutar taşmadan hesaplanır');

select pg_temp.fund('elif', 10);
select pg_temp.new_listing('bir', 'selin', 'offer', 1, 9);
select pg_temp.apply('b2', 'elif', 'bir');
select pg_temp.deliver('b2');
select pg_temp.fund('selin', 2147483647);

select pg_temp.rejected(
  'elif', $$select public.confirm_received(pg_temp.ref('b2'))$$,
  'credit_limit_exceeded', 'Satıcının bakiyesi üst sınırdaysa aktarım reddedilir'
);

select results_eq($$
  select booking.status::text, escrow.status::text
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('b2')
$$, $$
  values ('delivered', 'held')
$$, 'Sınır aşılınca rezervasyon delivered, emanet held kalır');

select pg_temp.fund('selin', 0);
select pg_temp.act('elif', 'confirm_received', 'b2');


-- ---------------------------------------------------------------------------
-- Otomatik tamamlama
-- ---------------------------------------------------------------------------

select pg_temp.fund('elif', 100);
select pg_temp.fund('selin', 0);
select pg_temp.set_clock('2026-12-20T11:30:00Z');

select pg_temp.new_listing('oto', 'selin', 'offer', 30, 9);
select pg_temp.apply('o1', 'elif', 'oto');
select pg_temp.deliver('o1');

select pg_temp.new_listing('oto_itiraz', 'selin', 'offer', 10, 9);
select pg_temp.apply('o2', 'elif', 'oto_itiraz');
select pg_temp.deliver('o2');
select pg_temp.run('elif', $$select public.open_dispute(pg_temp.ref('o2'), 'Eksik')$$);

select results_eq($$
  select delivered_at, status_changed_at, accepted_at
  from public.bookings where id = pg_temp.ref('o1')
$$, $$
  select '2026-12-20T11:30:00Z'::timestamptz, '2026-12-20T11:30:00Z'::timestamptz,
    '2026-12-20T11:30:00Z'::timestamptz
$$, 'Geçişlerin saati ortak saatten gelir');

select pg_temp.set_clock('2026-12-22T10:30:00Z');

select is_empty($$
  select pg_temp.effects('select private.auto_complete_bookings()')
$$, '[FR-043 AC2] Teslimden 47 saat sonra çalışan görev mesaj ve bildirim yazmaz');

select is(
  pg_temp.status('o1'), 'delivered',
  '[FR-043 AC2] Teslimden 47 saat sonra çalışan görev rezervasyonu değiştirmez'
);

select pg_temp.set_clock('2026-12-22T12:30:00Z');

select bag_eq($$
  select pg_temp.effects('select private.auto_complete_bookings()')
$$, array[
  'o1: 48 saat yanıt gelmedi, iş kendiliğinden tamamlandı. Kredi aktarıldı.',
  'elif booking_auto_completed {"booking_id": "o1"}',
  'selin booking_completed {"amount": 27, "booking_id": "o1"}'
], '[FR-043 AC1] 49 saat sonra iş tamamlanır; iki tarafa da bildirilir');

select results_eq($$
  select booking.status::text, booking.completed_at, escrow.status::text,
    escrow.fee_amount, pg_temp.balance('selin')
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('o1')
$$, $$
  select 'completed', '2026-12-22T12:30:00Z'::timestamptz, 'released', 3, 27
$$, '[FR-043 AC1] Otomatik tamamlama krediyi aynı kesintiyle aktarır');

select is(
  pg_temp.status('o2'), 'disputed',
  '[FR-043 AC3] İtirazlı iş otomatik tamamlanmaz'
);

select is_empty($$
  select pg_temp.effects('select private.auto_complete_bookings()')
$$, 'Görev yeniden çalışınca aynı iş ikinci kez tamamlanmaz');

-- Süre tam dolduğunda da tamamlanır; metindeki sayı o anki ayardır.
update public.economy_settings set value = 24 where key = 'auto_complete_hours';

select pg_temp.set_clock('2026-12-20T11:30:00Z');
select pg_temp.apply('o3', 'elif', 'oto');
select pg_temp.deliver('o3');
select pg_temp.set_clock('2026-12-21T11:29:59Z');
select private.auto_complete_bookings();

select is(
  pg_temp.status('o3'), 'delivered', 'Süre dolmadan bir saniye önce iş tamamlanmaz'
);

select pg_temp.set_clock('2026-12-21T11:30:00Z');

select bag_eq($$
  select pg_temp.effects('select private.auto_complete_bookings()')
$$, array[
  'o3: 24 saat yanıt gelmedi, iş kendiliğinden tamamlandı. Kredi aktarıldı.',
  'elif booking_auto_completed {"booking_id": "o3"}',
  'selin booking_completed {"amount": 27, "booking_id": "o3"}'
], 'Süre tam dolunca iş tamamlanır; süre ayardan okunur');

-- Aktarımı hata alan iş ötekini durdurmaz. İki satıcıdan hangisi önce gelirse
-- gelsin sonuç aynı olsun diye hata iki tarafta da ayrı ayrı denenir.
select pg_temp.fund('elif', 1000);
select pg_temp.fund('kerem', 0);
select pg_temp.new_listing('oto_kerem', 'kerem', 'offer', 30, 9);

create function pg_temp.due_pair(p_selin text, p_kerem text)
returns void
language plpgsql
as $$
begin
  perform pg_temp.set_clock('2026-12-20T11:30:00Z');
  perform pg_temp.apply(p_selin, 'elif', 'oto');
  perform pg_temp.deliver(p_selin);
  perform pg_temp.apply(p_kerem, 'elif', 'oto_kerem');
  perform pg_temp.act('kerem', 'accept_booking', p_kerem);
  perform pg_temp.act('kerem', 'mark_delivered', p_kerem);
  perform pg_temp.set_clock('2026-12-22T12:30:00Z');
end;
$$;

-- Görevin beklenen uyarısı test çıktısına karışmasın.
set local client_min_messages = error;

select pg_temp.due_pair('h1', 'h2');
select pg_temp.fund('selin', 2147483647);

select bag_eq($$
  select pg_temp.effects('select private.auto_complete_bookings()')
$$, array[
  'h2: 24 saat yanıt gelmedi, iş kendiliğinden tamamlandı. Kredi aktarıldı.',
  'elif booking_auto_completed {"booking_id": "h2"}',
  'kerem booking_completed {"amount": 27, "booking_id": "h2"}'
], '[FR-043 AC4] Aktarımı hata alan işin yanındaki iş tamamlanır');

select results_eq($$
  select booking.status::text, booking.completed_at, escrow.status::text,
    escrow.fee_amount, pg_temp.balance('selin')
  from public.bookings as booking
  join public.escrows as escrow on escrow.booking_id = booking.id
  where booking.id = pg_temp.ref('h1')
$$, $$
  values ('delivered', null::timestamptz, 'held', null::integer, 2147483647)
$$, '[FR-043 AC4] Hata alan iş delivered, emaneti held kalır');

select pg_temp.fund('selin', 0);
select private.auto_complete_bookings();

select results_eq($$
  select pg_temp.status('h1'), pg_temp.balance('selin')
$$, $$
  values ('completed', 27)
$$, '[FR-043 AC4] Hatanın nedeni kalkınca iş sonraki çalışmada tamamlanır');

select pg_temp.due_pair('h3', 'h4');
select pg_temp.fund('kerem', 2147483647);
select private.auto_complete_bookings();

select results_eq($$
  select pg_temp.status('h3'), pg_temp.status('h4')
$$, $$
  values ('completed', 'delivered')
$$, '[FR-043 AC4] Hata öteki satıcıdayken de yalnız onun işi bekler');

select pg_temp.fund('kerem', 0);
select private.auto_complete_bookings();
set local client_min_messages = notice;

select results_eq($$
  select schedule, command, active from cron.job where jobname = 'auto-complete-bookings'
$$, $$
  values ('0 * * * *', 'select private.auto_complete_bookings()', true)
$$, '[FR-043] Görev saat başı çalışır');


-- ---------------------------------------------------------------------------
-- Durum değişikliğinin anı
-- ---------------------------------------------------------------------------

-- Çağrıyı verilen anda yapar; rezervasyona o anın yazılıp yazılmadığını döner.
create function pg_temp.stamped(
  p_at timestamptz,
  p_who text,
  p_sql text,
  p_booking text
)
returns text
language plpgsql
as $$
begin
  perform pg_temp.set_clock(p_at);
  perform pg_temp.run(p_who, p_sql);

  return (
    select booking.status::text || ' ' || (booking.status_changed_at = p_at)
    from public.bookings as booking
    join refs on refs.id = booking.id
    where refs.name = p_booking
  );
end;
$$;

select is(
  pg_temp.stamped(
    '2026-12-23T08:00:00Z', null,
    format('select pg_temp.apply(%L, %L, %L)', booking, 'elif', 'anlar_' || booking),
    booking
  ),
  'requested true', 'Başvuru anı ortak saatten yazılır: ' || booking
)
from (values ('a1'), ('a2'), ('a3'), ('a4'), ('a5'), ('a6')) as list (booking),
  lateral pg_temp.new_listing('anlar_' || booking, 'selin', 'offer', 1, 9);

select is(
  pg_temp.stamped(at::timestamptz, who, sql, booking), expected || ' true',
  'Geçişin anı status_changed_at alanına yazılır: ' || name
)
from (values
  (1, '2026-12-23T09:00:00Z', 'selin', 'a1', 'accepted', 'kabul',
    $$select public.accept_booking(pg_temp.ref('a1'))$$),
  (2, '2026-12-23T10:00:00Z', 'selin', 'a1', 'delivered', 'teslim',
    $$select public.mark_delivered(pg_temp.ref('a1'))$$),
  (3, '2026-12-23T11:00:00Z', 'elif', 'a1', 'completed', 'onay',
    $$select public.confirm_received(pg_temp.ref('a1'))$$),
  (4, '2026-12-23T12:00:00Z', 'selin', 'a2', 'rejected', 'ret',
    $$select public.reject_booking(pg_temp.ref('a2'))$$),
  (5, '2026-12-23T13:00:00Z', 'elif', 'a3', 'cancelled', 'vazgeçme',
    $$select public.cancel_booking(pg_temp.ref('a3'))$$),
  (6, '2026-12-23T14:00:00Z', 'selin', 'a4', 'rejected', 'ilanın kapanması',
    $$select public.set_listing_status(pg_temp.ref('anlar_a4'), 'closed')$$),
  (7, '2026-12-23T15:00:00Z', 'selin', 'a5', 'accepted', 'ikinci kabul',
    $$select public.accept_booking(pg_temp.ref('a5'))$$),
  (8, '2026-12-23T16:00:00Z', 'selin', 'a5', 'cancelled', 'satıcının iptali',
    $$select public.cancel_booking(pg_temp.ref('a5'))$$),
  (9, '2026-12-23T17:00:00Z', 'selin', 'a6', 'accepted', 'üçüncü kabul',
    $$select public.accept_booking(pg_temp.ref('a6'))$$),
  (10, '2026-12-23T18:00:00Z', 'elif', 'a6', 'disputed', 'itiraz',
    $$select public.open_dispute(pg_temp.ref('a6'), 'Eksik')$$),
  (11, '2026-12-23T19:00:00Z', 'burak', 'a6', 'refunded', 'moderatör kararı',
    $$select public.resolve_dispute(pg_temp.ref('a6'), 'refunded', 'Test')$$)
) as step (step, at, who, booking, expected, name, sql);


-- ---------------------------------------------------------------------------
-- Sohbet
-- ---------------------------------------------------------------------------

select pg_temp.fund('selin', 100);
select pg_temp.new_listing('elifin', 'elif', 'offer', 1, 9);
select pg_temp.apply('s1', 'selin', 'elifin');

select results_eq($$
  select count(*), bool_and(user_a_id < user_b_id)
  from public.conversations
  where pg_temp.person('elif') in (user_a_id, user_b_id)
    and pg_temp.person('selin') in (user_a_id, user_b_id)
$$, $$
  values (1::bigint, true)
$$, '[FR-050 AC1] İlan sahipliği yer değiştirse de aynı iki kişinin tek sohbeti vardır');

select is_empty($$
  select message.id
  from public.messages as message
  join public.conversations as conversation
    on conversation.id = message.conversation_id
  join public.bookings as booking on booking.id = message.booking_id
  where least(booking.buyer_id, booking.seller_id) <> conversation.user_a_id
    or greatest(booking.buyer_id, booking.seller_id) <> conversation.user_b_id
$$, '[FR-051] Her sistem mesajı rezervasyonun iki tarafının sohbetindedir');


-- ---------------------------------------------------------------------------
-- Denetim eşitliği ve yetkiler
-- ---------------------------------------------------------------------------

select results_eq($$
  select circulating + held from private.credit_totals()
$$, $$
  select minted - burned from private.credit_totals()
$$, 'Kabul, ret, iptal, tamamlama ve itirazdan sonra denetim eşitliği sağlanır');

select results_eq($$
  select sum(entry.amount)::bigint from public.point_ledger as entry
$$, $$
  select sum(balance)::bigint from public.wallets
$$, 'Defter satırlarının toplamı bakiyelerin toplamıdır');

select tests.login(pg_temp.person('elif'));

select throws_ok(sql, '42501', null, name)
from (values
  ($$update public.bookings set status = 'completed'$$,
    '[SEC-003] Rezervasyon istemciden güncellenemez'),
  ($$insert into public.escrows (booking_id, amount) values (pg_temp.ref('s1'), 1)$$,
    '[FR-022] Emanet istemciden eklenemez'),
  ($$insert into public.notifications (user_id, type, payload)
    values (auth.uid(), 'booking_accepted', '{}')$$,
    'Bildirim istemciden eklenemez')
) as call (sql, name);

select tests.logout();

create temporary table functions (signature text, client boolean, volatility "char");

insert into functions values
  ('private.hold_escrow(uuid)', false, 'v'),
  ('private.refund_escrow(uuid)', false, 'v'),
  ('private.release_escrow(uuid)', false, 'v'),
  ('private.post_booking_message(uuid, text)', false, 'v'),
  ('private.notify(uuid, text, jsonb)', false, 'v'),
  ('private.active_booking_count(uuid)', false, 's'),
  ('private.reject_pending(uuid, uuid)', false, 'v'),
  ('private.complete_booking(uuid, text)', false, 'v'),
  ('private.check_listing_capacity()', false, 'v'),
  ('private.auto_complete_bookings()', false, 'v'),
  ('private.handle_review()', false, 'v'),
  ('public.apply_booking(uuid, integer, text)', true, 'v'),
  ('public.accept_booking(uuid)', true, 'v'),
  ('public.reject_booking(uuid)', true, 'v'),
  ('public.cancel_booking(uuid)', true, 'v'),
  ('public.mark_delivered(uuid)', true, 'v'),
  ('public.confirm_received(uuid)', true, 'v'),
  ('public.open_dispute(uuid, text)', true, 'v'),
  ('public.resolve_dispute(uuid, text, text)', true, 'v'),
  ('public.set_listing_status(uuid, text)', true, 'v'),
  ('public.get_listing_active_count(uuid)', true, 's');

select is_empty($$
  select signature
  from functions
  join pg_proc on pg_proc.oid = functions.signature::regprocedure
  where not pg_proc.prosecdef
    or pg_proc.provolatile <> functions.volatility
    or pg_proc.proconfig is distinct from array['search_path=""']
$$, 'Fonksiyonlar sahibinin yetkisiyle ve boş search_path ile çalışır');

select is_empty($$
  select signature, role_name
  from functions
  cross join unnest(array['public', 'anon', 'authenticated', 'service_role']) as role_name
  where has_function_privilege(role_name, signature, 'execute')
    <> (client and role_name = 'authenticated')
$$, 'İstemci fonksiyonları yalnız oturumlu istemciye açıktır, iç fonksiyonlar hiç kimseye');

select * from finish();

rollback;
