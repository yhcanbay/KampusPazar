-- Askıya alma: yetki, işlere etkisi, askıyı kaldırma ve içerikle birlikte karar.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(63);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan, rezervasyon, mesaj ve şikâyetlerin testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p14a.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p14a.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p14a.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('can', tests.create_user('p14a.can@ogr.ornekuni.edu.tr', 'Can Demir')),
  ('burak', tests.create_user(
    'p14a.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('mert', tests.create_user(
    'p14a.mert@ogr.ornekuni.edu.tr', 'Mert Aksoy', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p14a.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
  )),
  ('nil', tests.create_user(
    'p14a.nil@ogr.ornekuni.edu.tr', 'Nil Er', '{student,admin}'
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

-- Sorguyu bu kişinin oturumuyla çalıştırır, ilk değerini döner. p_ref verilirse
-- dönen kimlik bu adla saklanır.
create function pg_temp.run(p_who text, p_sql text, p_ref text default null)
returns text
language plpgsql
as $$
declare
  v_result text;
begin
  perform tests.login(pg_temp.person(p_who));
  execute p_sql into v_result;
  perform tests.logout();

  if p_ref is not null then
    insert into refs values (p_ref, v_result::uuid);
  end if;

  return v_result;
end;
$$;

create function pg_temp.new_listing(
  p_ref text,
  p_owner text,
  p_type public.listing_type default 'offer',
  p_capacity integer default 1
)
returns void
language plpgsql
as $$
declare
  v_id uuid := tests.create_listing(
    pg_temp.person(p_owner), p_type, 30, p_capacity
  );
begin
  update public.listings set title = 'İlan ' || p_ref where id = v_id;
  insert into refs values (p_ref, v_id);
end;
$$;

-- 30 kredilik ilana başvurur ve işi istenen duruma kadar götürür.
create function pg_temp.book(
  p_ref text,
  p_who text,
  p_listing text,
  p_status text default 'requested'
)
returns void
language plpgsql
as $$
declare
  v_owner text := (
    select people.name
    from public.listings
    join people on people.id = listings.owner_id
    where listings.id = pg_temp.ref(p_listing)
  );
  v_id uuid;
  v_seller text;
  v_buyer text;
begin
  v_id := pg_temp.run(
    p_who,
    format('select public.apply_booking(%L, 30, null)', pg_temp.ref(p_listing)),
    p_ref
  );

  select buyer.name, seller.name into v_buyer, v_seller
  from public.bookings as booking
  join people as buyer on buyer.id = booking.buyer_id
  join people as seller on seller.id = booking.seller_id
  where booking.id = v_id;

  if p_status <> 'requested' then
    perform pg_temp.run(
      v_owner, format('select public.accept_booking(%L)', v_id)
    );
  end if;

  if p_status in ('delivered', 'completed') then
    perform pg_temp.run(
      v_seller, format('select public.mark_delivered(%L)', v_id)
    );
  end if;

  if p_status = 'completed' then
    perform pg_temp.run(
      v_buyer, format('select public.confirm_received(%L)', v_id)
    );
  elsif p_status = 'disputed' then
    perform pg_temp.run(
      v_buyer,
      format('select public.open_dispute(%L, %L)', v_id, 'Eksik teslim')
    );
  end if;
end;
$$;

create function pg_temp.status(p_booking text)
returns text
language sql
stable
security definer
as $$
  select status::text from public.bookings where id = pg_temp.ref(p_booking);
$$;

-- Şikâyeti istemcinin yazdığı sütunlarla yazar. Kişi yazdığını geri okuyamadığı
-- için kimliği sonradan alınır.
create function pg_temp.report(
  p_ref text,
  p_who text,
  p_type text,
  p_target uuid,
  p_reason text default 'spam',
  p_details text default null
)
returns void
language plpgsql
as $$
declare
  v_id uuid;
begin
  perform tests.login(pg_temp.person(p_who));
  insert into public.reports (reporter_id, target_type, target_id, reason, details)
  values (
    pg_temp.person(p_who), p_type::public.report_target, p_target,
    p_reason::public.report_reason, p_details
  );
  perform tests.logout();

  select id into strict v_id
  from public.reports
  where reporter_id = pg_temp.person(p_who)
    and target_type::text = p_type
    and target_id = p_target
    and status = 'open';

  insert into refs values (p_ref, v_id);

  -- Bütün satırlar aynı işlemde yazılır; sıra saniyelerle ayrılır.
  update public.reports
  set created_at = now() + make_interval(secs => (select count(*) from refs))
  where id = v_id;
end;
$$;

create function pg_temp.resolve(p_who text, p_report text, p_decision text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.resolve_report(%L, %L)', pg_temp.ref(p_report), p_decision
  ));
$$;

-- Şikâyetlerin durumu ve kararı verenler, ör. "s1 resolved burak".
create function pg_temp.verdicts(variadic p_reports text[])
returns text
language sql
stable
security definer
as $$
  select string_agg(
    refs.name || ' ' || report.status || coalesce(' ' || people.name, ''),
    ', ' order by refs.name
  )
  from public.reports as report
  join refs on refs.id = report.id
  left join people on people.id = report.handled_by
  where refs.name = any (p_reports)
    and (report.status = 'open') = (report.handled_at is null);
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
      || coalesce(replace(notification.payload::text, refs.id::text, refs.name), '?')
    from public.notifications as notification
    join people on people.id = notification.user_id
    left join refs on refs.id = (notification.payload ->> 'booking_id')::uuid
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
    'profiles', (select jsonb_agg(to_jsonb(t) order by t.id) from public.profiles as t),
    'listings', (select jsonb_agg(to_jsonb(t) order by t.id) from public.listings as t),
    'bookings', (select jsonb_agg(to_jsonb(t) order by t.id) from public.bookings as t),
    'escrows', (select jsonb_agg(to_jsonb(t) order by t.id) from public.escrows as t),
    'wallets', (select jsonb_agg(to_jsonb(t) order by t.user_id) from public.wallets as t),
    'ledger', (select jsonb_agg(to_jsonb(t) order by t.id) from public.point_ledger as t),
    'messages', (select jsonb_agg(to_jsonb(t) order by t.id) from public.messages as t),
    'removed_texts', (
      select jsonb_agg(to_jsonb(t) order by t.id) from private.removed_message_texts as t
    ),
    'reviews', (select jsonb_agg(to_jsonb(t) order by t.id) from public.reviews as t),
    'reports', (select jsonb_agg(to_jsonb(t) order by t.id) from public.reports as t),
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

create function pg_temp.suspend(p_who text, p_target text, p_suspended boolean default true)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.set_user_suspension(%L, %L)', pg_temp.person(p_target), p_suspended
  ));
$$;

create function pg_temp.account(p_name text)
returns text
language sql
stable
security definer
as $$
  select status::text from public.profiles where id = pg_temp.person(p_name);
$$;

-- Kişinin listede ve aramada gördüğü ilan sayısı.
create function pg_temp.listed(p_who text, p_search text)
returns integer
language sql
as $$
  select pg_temp.run(p_who, format(
    'select count(*) from public.get_listed_listings(%L)', p_search
  ))::integer;
$$;

select pg_temp.fund(name, 300) from people;

select pg_temp.report('s_mert', 'elif', 'user', pg_temp.person('mert'), 'abuse');
select pg_temp.report('s_nil', 'elif', 'user', pg_temp.person('nil'), 'abuse');


-- ---------------------------------------------------------------------------
-- Askı yetkisi
-- ---------------------------------------------------------------------------

select pg_temp.rejected(
  who,
  format('select public.set_user_suspension(%L, %L)', pg_temp.person(target), suspended),
  code, name
)
from (values
  ('elif', 'kerem', true, 'forbidden', '[SEC-010] Öğrenci kimseyi askıya alamaz'),
  ('elif', 'elif', true, 'forbidden', 'Öğrenci kendisini askıya alamaz'),
  ('burak', 'mert', true, 'forbidden',
    '[FR-074 AC5, T21] Moderatör başka bir moderatörü askıya alamaz'),
  ('burak', 'ece', true, 'forbidden', '[FR-074 AC5] Moderatör admini askıya alamaz'),
  ('burak', 'burak', true, 'forbidden', '[SEC-010] Moderatör kendisini askıya alamaz'),
  ('ece', 'nil', true, 'forbidden',
    '[FR-074 AC8, T34] Admin başka bir admini askıya alamaz'),
  ('ece', 'ece', true, 'forbidden', '[T34] Admin kendisini askıya alamaz'),
  ('burak', 'kerem', false, 'state_changed', 'Etkin hesabın askısı kaldırılamaz'),
  ('burak', 'kerem', null, 'invalid_input', 'İstenen durum boş olamaz')
) as call (who, target, suspended, code, name);

select pg_temp.rejected(
  'burak', 'select public.set_user_suspension(gen_random_uuid(), true)',
  'forbidden', 'Olmayan hesap askıya alınamaz'
);

select pg_temp.rejected(
  who, format('select public.resolve_report(%L, ''suspend'')', pg_temp.ref(report)),
  'forbidden', name
)
from (values
  ('burak', 's_mert',
    '[FR-074 AC5, T21] Moderatör şikâyet kararıyla da moderatörü askıya alamaz'),
  ('ece', 's_nil', '[FR-074 AC8, T34] Admin şikâyet kararıyla da admini askıya alamaz')
) as call (who, report, name);


-- ---------------------------------------------------------------------------
-- Askının işlere etkisi
-- ---------------------------------------------------------------------------

select pg_temp.set_clock('2026-12-20T11:30:00Z');

-- Selin askıya alınacak kişidir; hem satıcı hem alıcı olduğu işler vardır.
select pg_temp.new_listing('ders', 'selin', 'offer', 5);
select pg_temp.new_listing('duran', 'selin');
select pg_temp.new_listing('istek', 'selin', 'request');
select pg_temp.new_listing('kendi_istegi', 'selin', 'request');
select pg_temp.new_listing('baskasi', 'kerem', 'offer', 3);

select pg_temp.run(
  'selin', $$select public.set_listing_status(pg_temp.ref('duran'), 'paused')$$
);

select pg_temp.book('d_bekleyen', 'elif', 'ders');
select pg_temp.book('d_suren', 'kerem', 'ders', 'accepted');
select pg_temp.book('d_teslim', 'can', 'ders', 'delivered');
select pg_temp.book('d_itiraz', 'mert', 'ders', 'disputed');
-- Talepte kredi, başvuru kabul edilince emanete girer.
select pg_temp.book('i_bekleyen', 'elif', 'istek');
select pg_temp.book('i_suren', 'can', 'kendi_istegi', 'accepted');
select pg_temp.book('b_bekleyen', 'selin', 'baskasi');

-- Selin'in taraf olmadığı iş.
select pg_temp.book('yabanci', 'elif', 'baskasi', 'accepted');

create temporary table before_suspension as
select name, pg_temp.balance(name) as amount from people;

select is(
  pg_temp.listed('kerem', 'ders'), 1, 'Askıdan önce ilan aramada bulunur'
);

select pg_temp.report('s_selin', 'elif', 'user', pg_temp.person('selin'), 'fraud');
select pg_temp.report('s_selin2', 'kerem', 'user', pg_temp.person('selin'), 'spam');

select pg_temp.set_clock('2026-12-20T12:00:00Z');

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.resolve('burak', 's_selin', 'suspend')
  $sql$)
$$, array[
  'd_bekleyen: İş iptal edildi. Kredi geri döndü.',
  'd_suren: İş iptal edildi. Kredi geri döndü.',
  'i_bekleyen: İş iptal edildi.',
  'i_suren: İş iptal edildi. Kredi geri döndü.',
  'b_bekleyen: İş iptal edildi. Kredi geri döndü.',
  'elif booking_cancelled {"booking_id": "d_bekleyen"}',
  'kerem booking_cancelled {"booking_id": "d_suren"}',
  'elif booking_cancelled {"booking_id": "i_bekleyen"}',
  'can booking_cancelled {"booking_id": "i_suren"}',
  'kerem booking_cancelled {"booking_id": "b_bekleyen"}'
], '[FR-074] İptaller sohbete yazılır, yalnız askıya alınmayan tarafa bildirilir');

select results_eq($$
  select refs.name, booking.status::text, booking.cancelled_by, booking.cancelled_at,
    escrow.status::text
  from public.bookings as booking
  join refs on refs.id = booking.id
  left join public.escrows as escrow on escrow.booking_id = booking.id
  order by refs.name
$$, $$
  values
    ('b_bekleyen', 'cancelled', null::uuid, '2026-12-20T12:00:00Z'::timestamptz, 'refunded'),
    ('d_bekleyen', 'cancelled', null, '2026-12-20T12:00:00Z', 'refunded'),
    ('d_itiraz', 'disputed', null, null, 'held'),
    ('d_suren', 'cancelled', null, '2026-12-20T12:00:00Z', 'refunded'),
    ('d_teslim', 'delivered', null, null, 'held'),
    ('i_bekleyen', 'cancelled', null, '2026-12-20T12:00:00Z', null),
    ('i_suren', 'cancelled', null, '2026-12-20T12:00:00Z', 'refunded'),
    ('yabanci', 'accepted', null, null, 'held')
$$, '[FR-074 AC4] Yalnız bekleyen ve süren işler iptal olur; iptal eden boş kalır');

select results_eq($$
  select name, pg_temp.balance(name) - amount from before_suspension order by name
$$, $$
  values ('burak', 0), ('can', 0), ('ece', 0), ('elif', 30), ('kerem', 30), ('mert', 0),
    ('nil', 0), ('selin', 60)
$$, '[FR-074 AC4] Emanetteki kredi alıcılara döner');

select is(
  pg_temp.account('selin') || ', ' || pg_temp.verdicts('s_selin', 's_selin2'),
  'suspended, s_selin resolved burak, s_selin2 resolved burak',
  '[FR-073 AC1, AC6] Hesap askıya alınır, hakkındaki bütün açık şikâyetler kapanır'
);

select is(
  (
    select string_agg(title || ' ' || status, ', ' order by title)
    from public.listings
    where owner_id = pg_temp.person('selin')
  ),
  'İlan ders active, İlan duran paused, İlan istek active, İlan kendi_istegi closed',
  '[FR-074] Askı ilanların durumunu değiştirmez'
);

select is(
  pg_temp.listed('kerem', 'ders'), 0,
  '[FR-074 AC6] Askıdaki kullanıcının active ilanı aramada görünmez'
);

select pg_temp.rejected(
  'can',
  $$select public.apply_booking(pg_temp.ref('istek'), 30, null)$$,
  'state_changed', '[FR-074] Askıdaki kullanıcının ilanına başvurulamaz'
);


-- ---------------------------------------------------------------------------
-- Askıdaki kullanıcının isteği
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('selin'));

select throws_ok(
  'select public.check_request()', 'P0001', 'account_suspended',
  '[FR-074 AC2, AC3, T17] Askıdaki kullanıcının açık oturumuyla gelen ilk isteği reddedilir'
);

select throws_ok(
  'select public.check_session()', 'P0001', 'account_suspended',
  '[FR-074 AC3] Oturum denetimi de askıyı bildirir'
);

select is_empty(
  'select id from public.messages',
  '[FR-074 AC9] Askıdaki kullanıcı mesaj okuyamaz; canlı mesaj da bu kurala bağlıdır'
);

select tests.logout();


-- ---------------------------------------------------------------------------
-- Teslim edilmiş ve itirazlı işler
-- ---------------------------------------------------------------------------

select pg_temp.set_clock('2026-12-22T11:29:59Z');
select private.auto_complete_bookings();

select is(
  pg_temp.status('d_teslim'), 'delivered',
  '[FR-074 AC4] Süre dolmadan teslim edilmiş iş bekler'
);

select pg_temp.set_clock('2026-12-22T11:30:00Z');
select private.auto_complete_bookings();

select results_eq($$
  select pg_temp.status('d_teslim'), pg_temp.balance('selin') - amount
  from before_suspension
  where name = 'selin'
$$, $$
  values ('completed', 87)
$$, '[FR-074 AC4] Teslim edilmiş iş 48 saat sonunda tamamlanır, kredi askıdaki satıcıya geçer');

select pg_temp.run(
  'burak',
  $$select public.resolve_dispute(pg_temp.ref('d_itiraz'), 'refunded', 'Test')$$
);

select is(
  pg_temp.status('d_itiraz'), 'refunded',
  '[FR-074] İtirazlı iş moderatör kararıyla biter'
);


-- ---------------------------------------------------------------------------
-- Zaten askıda olan hesap
-- ---------------------------------------------------------------------------

select pg_temp.report('s_selin3', 'can', 'user', pg_temp.person('selin'), 'spam');

select pg_temp.rejected('burak', sql, 'state_changed', name)
from (values
  ($$select public.set_user_suspension(pg_temp.person('selin'), true)$$,
    'Askıdaki hesap yeniden askıya alınamaz'),
  ($$select public.resolve_report(pg_temp.ref('s_selin3'), 'suspend')$$,
    'Askıdaki hesaba şikâyet kararıyla da yeniden askı verilemez')
) as call (sql, name);

select pg_temp.resolve('burak', 's_selin3', 'close');

select is(
  pg_temp.verdicts('s_selin3'), 's_selin3 resolved burak',
  '[FR-073 AC9] Askıdaki kullanıcının şikâyeti kapatılınca resolved olur'
);

-- İçerik kaldırılır, askı değişmez.
select pg_temp.report('s_duran', 'can', 'listing', pg_temp.ref('duran'), 'spam');
select pg_temp.resolve('burak', 's_duran', 'remove_and_suspend');

select results_eq($$
  select status::text, pg_temp.account('selin'), pg_temp.verdicts('s_duran')
  from public.listings
  where id = pg_temp.ref('duran')
$$, $$
  values ('removed', 'suspended', 's_duran resolved burak')
$$, 'Sahibi zaten askıdaysa yalnız içerik kaldırılır');


-- ---------------------------------------------------------------------------
-- Askıyı kaldırma
-- ---------------------------------------------------------------------------

select is_empty(
  $$select pg_temp.effects($sql$select pg_temp.suspend('mert', 'selin', false)$sql$)$$,
  'Askı kalkınca mesaj ve bildirim yazılmaz'
);

select results_eq($$
  select pg_temp.account('selin'), pg_temp.listed('kerem', 'ders'),
    pg_temp.listed('kerem', 'duran'), pg_temp.status('d_suren'),
    pg_temp.status('d_bekleyen')
$$, $$
  values ('active', 1, 0, 'cancelled', 'cancelled')
$$, '[FR-074 AC6] Askı kalkınca active ilan yeniden görünür; iptal edilen işler geri gelmez');

-- Moderatör hesabını yalnız admin askıya alır ve askıdan çıkarır.
select pg_temp.resolve('ece', 's_mert', 'suspend');

select is(pg_temp.account('mert'), 'suspended', '[SEC-010] Admin moderatörü askıya alır');

select pg_temp.rejected(
  'burak', $$select public.set_user_suspension(pg_temp.person('mert'), false)$$,
  'forbidden', '[SEC-010] Moderatör başka bir moderatörün askısını kaldıramaz'
);

-- Hesabı zaten askıda olsa da yetkisi aranır.
select pg_temp.new_listing('askili_ilan', 'mert');
select pg_temp.report('s_askili', 'elif', 'listing', pg_temp.ref('askili_ilan'), 'spam');

select pg_temp.rejected(
  'burak',
  $$select public.resolve_report(pg_temp.ref('s_askili'), 'remove_and_suspend')$$,
  'forbidden', 'Moderatör, askıdaki başka bir moderatör için askılı karar veremez'
);

select pg_temp.suspend('ece', 'mert', false);

select is(
  pg_temp.account('mert'), 'active', '[SEC-010] Admin moderatörün askısını kaldırır'
);

-- Admin hesabı uygulamadan askıya alınamaz; elle askıya alınmışsa askısı da
-- uygulamadan kaldırılmaz.
update public.profiles set status = 'suspended' where id = pg_temp.person('nil');

select pg_temp.rejected(
  'ece', $$select public.set_user_suspension(pg_temp.person('nil'), false)$$,
  'forbidden', '[FR-074] Admin hesabının askısı uygulamadan kaldırılamaz'
);


-- ---------------------------------------------------------------------------
-- Kaldırma ve askı birlikte
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('kotu', 'kerem', 'offer', 3);
select pg_temp.new_listing('oteki', 'kerem', 'offer', 3);
select pg_temp.book('k_bekleyen', 'can', 'kotu');
select pg_temp.book('k_suren', 'elif', 'kotu', 'accepted');
select pg_temp.book('t_bekleyen', 'can', 'oteki');
select pg_temp.report('s_kotu', 'elif', 'listing', pg_temp.ref('kotu'), 'fraud');

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.resolve('burak', 's_kotu', 'remove_and_suspend')
  $sql$)
$$, array[
  'k_bekleyen: Başvuru reddedildi.',
  'can booking_rejected {"booking_id": "k_bekleyen"}',
  'k_suren: İş iptal edildi. Kredi geri döndü.',
  'elif booking_cancelled {"booking_id": "k_suren"}',
  't_bekleyen: İş iptal edildi. Kredi geri döndü.',
  'can booking_cancelled {"booking_id": "t_bekleyen"}',
  'yabanci: İş iptal edildi. Kredi geri döndü.',
  'elif booking_cancelled {"booking_id": "yabanci"}'
], '[FR-073, FR-074] İlan kaldırılır ve sahibi askıya alınır; bekleyen başvuru reddedilmiş sayılır');

select results_eq($$
  select listing.status::text, pg_temp.account('kerem'), pg_temp.verdicts('s_kotu')
  from public.listings as listing
  where listing.id = pg_temp.ref('kotu')
$$, $$
  values ('removed', 'suspended', 's_kotu resolved burak')
$$, '[FR-073] İki sonuç tek kararla yazılır');

-- Yetki yoksa içerik de kaldırılmaz.
select pg_temp.new_listing('mert_ilani', 'mert');
select pg_temp.report('s_mert_ilani', 'elif', 'listing', pg_temp.ref('mert_ilani'), 'spam');

select pg_temp.rejected(
  'burak',
  $$select public.resolve_report(pg_temp.ref('s_mert_ilani'), 'remove_and_suspend')$$,
  'forbidden', '[FR-074 AC5] Moderatörün ilanı askıyla birlikte kaldırılamaz'
);

select pg_temp.resolve('burak', 's_mert_ilani', 'remove_content');

select results_eq($$
  select status::text, pg_temp.account('mert')
  from public.listings
  where id = pg_temp.ref('mert_ilani')
$$, $$
  values ('removed', 'active')
$$, 'Moderatörün ilanını başka bir moderatör askısız kaldırır');


-- ---------------------------------------------------------------------------
-- Kredi sınırı ve denetim eşitliği
-- ---------------------------------------------------------------------------

select results_eq($$
  select circulating + held from private.credit_totals()
$$, $$
  select minted - burned from private.credit_totals()
$$, 'Askı kararlarından sonra denetim eşitliği sağlanır');

select pg_temp.new_listing('sinir', 'can');
select pg_temp.book('sinirda', 'elif', 'sinir', 'accepted');
select tests.set_balance(pg_temp.person('elif'), 2147483647);

select pg_temp.rejected(
  'burak', $$select public.set_user_suspension(pg_temp.person('can'), true)$$,
  'credit_limit_exceeded', '[FR-020] İade bakiyeye sığmazsa askı da geri alınır'
);

select * from finish();

rollback;
