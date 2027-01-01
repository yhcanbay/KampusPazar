-- Moderasyon: şikâyet, karar, içerik kaldırma ve itirazlı işin sohbeti.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(118);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan, rezervasyon, mesaj ve şikâyetlerin testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p14.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p14.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p14.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('can', tests.create_user('p14.can@ogr.ornekuni.edu.tr', 'Can Demir')),
  ('burak', tests.create_user(
    'p14.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('mert', tests.create_user(
    'p14.mert@ogr.ornekuni.edu.tr', 'Mert Aksoy', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p14.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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

-- Kişinin gördüğü açık şikâyetler: "tür başlık nedenler sayı ilk şikâyet".
create function pg_temp.open_reports(p_who text)
returns setof text
language plpgsql
as $$
begin
  perform tests.login(pg_temp.person(p_who));
  return query
  select concat_ws(' | ', target_type, title, reasons::text, report_count)
  from public.get_open_reports();
  perform tests.logout();
end;
$$;

create function pg_temp.conversation(p_a text, p_b text)
returns uuid
language sql
stable
security definer
as $$
  select id
  from public.conversations
  where user_a_id = least(pg_temp.person(p_a), pg_temp.person(p_b))
    and user_b_id = greatest(pg_temp.person(p_a), pg_temp.person(p_b));
$$;

-- Kişi, karşı tarafla olan sohbetine yazar.
create function pg_temp.send(p_ref text, p_who text, p_other text, p_body text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body)
     values (gen_random_uuid(), %L, %L, ''text'', %L) returning id',
    pg_temp.conversation(p_who, p_other), pg_temp.person(p_who), p_body
  ), p_ref);
$$;

create function pg_temp.review(
  p_ref text, p_who text, p_other text, p_booking text, p_rating integer
)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'insert into public.reviews (booking_id, reviewer_id, reviewee_id, rating, comment)
     values (%L, %L, %L, %s, ''Yorum'') returning id',
    pg_temp.ref(p_booking), pg_temp.person(p_who), pg_temp.person(p_other), p_rating
  ), p_ref);
$$;

select pg_temp.fund(name, 300) from people;

select pg_temp.new_listing('kitap', 'selin', 'offer', 3);
select pg_temp.new_listing('soru', 'elif', 'request');
select pg_temp.new_listing('ozet', 'burak');
select pg_temp.new_listing('proje', 'ece');
select pg_temp.new_listing('ders', 'selin', 'offer', 5);

select pg_temp.book('k_bekleyen', 'elif', 'kitap');
select pg_temp.book('k_suren', 'kerem', 'kitap', 'accepted');
select pg_temp.book('biten_elif', 'elif', 'ders', 'completed');
select pg_temp.book('biten_kerem', 'kerem', 'ders', 'completed');

select pg_temp.send('m_kaba', 'selin', 'elif', 'Kaba bir söz.');
select pg_temp.send('m_silinen', 'selin', 'elif', 'Silinen kaba söz.');
select pg_temp.send('m_olagan', 'selin', 'elif', 'Yarın görüşelim.');
select pg_temp.run(
  'selin', format('select public.delete_message(%L)', pg_temp.ref('m_silinen'))
);

select pg_temp.review('y_dort', 'elif', 'selin', 'biten_elif', 4);
select pg_temp.review('y_bes', 'kerem', 'selin', 'biten_kerem', 5);


-- ---------------------------------------------------------------------------
-- Şikâyet yazma
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('kerem'));

select throws_ok(
  format(
    'insert into public.reports (reporter_id, target_type, target_id, reason, details)
     values (%L, ''listing'', %L, ''other'', %L)',
    pg_temp.person('kerem'), pg_temp.ref('kitap'), details
  ),
  '23514', null, name
)
from (values
  (null, '[FR-073 AC7] Ayrıntısı olmayan "Diğer" şikâyeti oluşmaz'),
  ('', '[FR-073 AC7] Ayrıntısı boş "Diğer" şikâyeti oluşmaz'),
  ('   ', '[FR-073 AC7] Ayrıntısı yalnız boşluk olan "Diğer" şikâyeti oluşmaz')
) as entry (details, name);

select tests.logout();

select pg_temp.report('s_kitap', 'kerem', 'listing', pg_temp.ref('kitap'), 'fraud');
select pg_temp.report('s_burak', 'elif', 'user', pg_temp.person('burak'), 'abuse');
select pg_temp.report(
  's_kaba', 'elif', 'message', pg_temp.ref('m_kaba'), 'other', repeat('ç', 500)
);
select pg_temp.report('s_kitap2', 'elif', 'listing', pg_temp.ref('kitap'), 'spam');
select pg_temp.report('s_yorum', 'selin', 'review', pg_temp.ref('y_dort'), 'abuse');
select pg_temp.report('s_kitap3', 'can', 'listing', pg_temp.ref('kitap'), 'fraud');
select pg_temp.report('s_ozet', 'elif', 'listing', pg_temp.ref('ozet'), 'spam');
select pg_temp.report('s_ece', 'elif', 'user', pg_temp.person('ece'), 'spam');

select results_eq($$
  select status::text, handled_by, handled_at
  from public.reports
  where id = pg_temp.ref('s_kitap')
$$, $$
  values ('open', null::uuid, null::timestamptz)
$$, '[FR-073 AC1] Şikâyet open durumunda oluşur');

select throws_ok(
  $$select pg_temp.report('yine', 'kerem', 'listing', pg_temp.ref('kitap'), 'spam')$$,
  '23505', null, '[FR-073 AC5] Aynı kişi, şikâyeti açıkken aynı ilanı yeniden şikâyet edemez'
);

select tests.logout();


-- ---------------------------------------------------------------------------
-- Açık şikâyetler
-- ---------------------------------------------------------------------------

select results_eq(
  $$select pg_temp.open_reports('mert')$$,
  array[
    'listing | İlan kitap | {fraud,spam} | 3',
    'user | Burak Şen | {abuse} | 1',
    'message | Selin Koç | {other} | 1',
    'review | Elif Aydın | {abuse} | 1',
    'listing | İlan ozet | {spam} | 1',
    'user | Ece Yıldız | {spam} | 1'
  ],
  '[FR-073] İçerik başına tek satır, ilk şikâyeti en eski olan üstte; nedenler yinelenmez'
);

select tests.login(pg_temp.person('mert'));

select results_eq($$
  select report_id, target_id, first_reported_at
  from public.get_open_reports()
  where title = 'İlan kitap'
$$, $$
  select id, target_id, created_at from public.reports where id = pg_temp.ref('s_kitap')
$$, '[FR-073] Satır, ilk şikâyetin kimliğini ve zamanını taşır');

select tests.logout();

select results_eq(
  $$select pg_temp.open_reports('burak')$$,
  array[
    'listing | İlan kitap | {fraud,spam} | 3',
    'message | Selin Koç | {other} | 1',
    'review | Elif Aydın | {abuse} | 1',
    'user | Ece Yıldız | {spam} | 1'
  ],
  '[FR-073 AC4] Moderatör kendisi ve kendi ilanı hakkındaki şikâyeti listede görmez'
);

select results_eq(
  $$select pg_temp.open_reports('ece')$$,
  array[
    'listing | İlan kitap | {fraud,spam} | 3',
    'user | Burak Şen | {abuse} | 1',
    'message | Selin Koç | {other} | 1',
    'review | Elif Aydın | {abuse} | 1',
    'listing | İlan ozet | {spam} | 1'
  ],
  '[FR-073 AC4] Admin de kendisi hakkındaki şikâyeti listede görmez'
);

select tests.login(pg_temp.person('burak'));

select is_empty(
  $$select id from public.reports
    where id in (pg_temp.ref('s_burak'), pg_temp.ref('s_ozet'))$$,
  '[T32] Moderatör kendisi hakkındaki şikâyeti okuyamaz'
);

select tests.login(pg_temp.person('elif'));

select is_empty(
  'select id from public.reports',
  '[FR-073 AC8, T33] Öğrenci kendi yazdığı şikâyeti okuyamaz'
);

select tests.logout();

select pg_temp.rejected('elif', sql, 'forbidden', name)
from (values
  ('select public.get_open_reports()', '[SEC-029] Öğrenci açık şikâyetleri listeleyemez'),
  ($$select public.get_reported_message(pg_temp.ref('s_kaba'))$$,
    '[SEC-005] Öğrenci şikâyet edilen mesajı bu yoldan okuyamaz'),
  ($$select public.resolve_report(pg_temp.ref('s_kitap'), 'dismiss')$$,
    '[FR-073 AC2] Öğrenci şikâyet çözemez')
) as call (sql, name);


-- ---------------------------------------------------------------------------
-- Şikâyet edilen mesaj
-- ---------------------------------------------------------------------------

select pg_temp.report('s_silinen', 'elif', 'message', pg_temp.ref('m_silinen'), 'abuse');

select tests.login(pg_temp.person('burak'));

select results_eq($$
  select sender_id, sender_name, body, deleted_at, removed_at
  from public.get_reported_message(pg_temp.ref('s_kaba'))
$$, $$
  values (pg_temp.person('selin'), 'Selin Koç', 'Kaba bir söz.',
    null::timestamptz, null::timestamptz)
$$, '[FR-073 AC3, T13] Moderatör şikâyet edilen mesajı okur');

select results_eq($$
  select body, deleted_at from public.get_reported_message(pg_temp.ref('s_silinen'))
$$, $$
  values ('Silinen kaba söz.', now())
$$, '[FR-055 AC3] Gönderenin sildiği mesajın metnini de okur');

select is_empty(
  'select id from public.messages',
  '[FR-073 AC3, T7, T14] Aynı sohbetin öteki mesajlarını okuyamaz'
);

select tests.logout();

select pg_temp.rejected(who, sql, 'forbidden', name)
from (values
  ('burak', $$select public.get_reported_message(pg_temp.ref('s_kitap'))$$,
    'Mesaj hakkında olmayan şikâyetten mesaj okunamaz'),
  ('burak', $$select public.get_reported_message(gen_random_uuid())$$,
    'Olmayan şikâyetten mesaj okunamaz')
) as call (who, sql, name);


-- ---------------------------------------------------------------------------
-- Karar yetkisi ve geçersiz kararlar
-- ---------------------------------------------------------------------------

select pg_temp.rejected(
  who, format('select public.resolve_report(%L, %L)', pg_temp.ref(report), decision),
  code, name
)
from (values
  ('burak', 's_burak', 'dismiss', 'forbidden',
    '[FR-073 AC4, T20] Moderatör kendisi hakkındaki şikâyeti çözemez'),
  ('burak', 's_ozet', 'dismiss', 'forbidden',
    '[FR-073 AC4] Moderatör kendi ilanı hakkındaki şikâyeti çözemez'),
  ('ece', 's_ece', 'dismiss', 'forbidden',
    '[FR-073 AC4] Admin kendisi hakkındaki şikâyeti çözemez'),
  ('burak', 's_kitap', 'suspend', 'invalid_input',
    'İlan şikâyetinde yalnız askı kararı verilemez'),
  ('burak', 's_ece', 'remove_content', 'invalid_input',
    'Kullanıcı şikâyetinde içerik kaldırılamaz'),
  ('burak', 's_ece', 'remove_and_suspend', 'invalid_input',
    'Kullanıcı şikâyetinde kaldırma ve askı birlikte verilemez'),
  ('burak', 's_kitap', 'delete', 'invalid_input', 'Bilinmeyen karar verilemez'),
  ('burak', 's_kitap', null, 'invalid_input', 'Karar boş olamaz'),
  ('burak', 's_kitap', 'close', 'state_changed',
    'Duran ilanın şikâyeti kararsız kapatılamaz'),
  ('burak', 's_silinen', 'close', 'state_changed',
    'Yalnız göndereni silmişse mesaj kalkmış sayılmaz'),
  ('burak', 's_ece', 'close', 'state_changed',
    'Etkin hesabın şikâyeti kararsız kapatılamaz')
) as call (who, report, decision, code, name);

select pg_temp.rejected(
  'burak', $$select public.resolve_report(gen_random_uuid(), 'dismiss')$$,
  'forbidden', 'Olmayan şikâyet çözülemez'
);


-- ---------------------------------------------------------------------------
-- Şikâyeti reddetme
-- ---------------------------------------------------------------------------

select is_empty(
  $$select pg_temp.effects($sql$
    select pg_temp.resolve('burak', 's_ece', 'dismiss')
  $sql$)$$,
  '[FR-073] Şikâyet edene ve edilene sonuç bildirilmez'
);

select is(
  pg_temp.verdicts('s_ece'), 's_ece dismissed burak',
  '[FR-073 AC1] Reddedilen şikâyet dismissed olur ve kararı veren saklanır'
);

select lives_ok(
  $$select pg_temp.report('s_ece2', 'elif', 'user', pg_temp.person('ece'), 'abuse')$$,
  '[FR-073 AC5] İlki kapandıktan sonra aynı kişi yeniden şikâyet eder'
);

select pg_temp.rejected(
  'burak', $$select public.resolve_report(pg_temp.ref('s_ece'), 'dismiss')$$,
  'state_changed', 'Kapanmış şikâyet hakkında yeniden karar verilemez'
);

select is(
  pg_temp.verdicts('s_ece', 's_ece2'), 's_ece dismissed burak, s_ece2 open',
  'Yeni şikâyet, eski şikâyetin kimliğiyle kapatılamaz'
);

select is(
  (select row from pg_temp.open_reports('mert') as row where row like 'user | Ece%'),
  'user | Ece Yıldız | {abuse} | 1',
  '[FR-073] Kapanmış şikâyet listede sayılmaz'
);


-- ---------------------------------------------------------------------------
-- İlan kaldırma
-- ---------------------------------------------------------------------------

select is(
  pg_temp.run('kerem', $$
    select string_agg(title, ', ' order by title) from public.get_listed_listings('kitap')
  $$),
  'İlan kitap', 'İlan kaldırılmadan önce aramada bulunur'
);

create temporary table before_removal as select pg_temp.balance('elif') as amount;

select bag_eq($$
  select pg_temp.effects($sql$
    select pg_temp.resolve('burak', 's_kitap2', 'remove_content')
  $sql$)
$$, array[
  'k_bekleyen: Başvuru reddedildi.',
  'elif booking_rejected {"booking_id": "k_bekleyen"}'
], '[FR-034, FR-074] Kaldırılan ilanın yalnız bekleyen başvuruları reddedilir');

select results_eq($$
  select status::text, pg_temp.status('k_bekleyen'), pg_temp.status('k_suren'),
    pg_temp.balance('elif') - (select amount from before_removal)
  from public.listings
  where id = pg_temp.ref('kitap')
$$, $$
  values ('removed', 'rejected', 'accepted', 30)
$$, '[FR-034] Bekleyen başvurunun kredisi döner, süren iş sürer');

select is(
  pg_temp.verdicts('s_kitap', 's_kitap2', 's_kitap3'),
  's_kitap resolved burak, s_kitap2 resolved burak, s_kitap3 resolved burak',
  '[FR-073 AC1, AC6] Aynı ilanın bütün açık şikâyetleri tek kararla resolved olur'
);

select is(
  pg_temp.run(
    who, $$select count(*) from public.get_listed_listings('kitap')$$
  ),
  '0', '[FR-074 AC1] Kaldırılan ilan listede ve aramada görünmez: ' || who
)
from (values ('kerem'), ('selin'), ('burak')) as reader (who);

select pg_temp.rejected(
  'selin', $$select public.set_listing_status(pg_temp.ref('kitap'), 'active')$$,
  'state_changed', '[T18] Sahibi kaldırılan ilanı yeniden açamaz'
);

-- İlan kaldırıldıktan sonra yazılan şikâyet.
select pg_temp.report('s_gec', 'kerem', 'listing', pg_temp.ref('kitap'), 'spam');

select pg_temp.rejected(
  'mert', format('select public.resolve_report(%L, %L)', pg_temp.ref('s_gec'), decision),
  'state_changed', name
)
from (values
  ('remove_content', 'Kaldırılmış ilan yeniden kaldırılamaz'),
  ('remove_and_suspend', 'Kaldırılmış ilanda kaldırma ve askı birlikte verilemez')
) as call (decision, name);

select pg_temp.resolve('mert', 's_gec', 'close');

select is(
  pg_temp.verdicts('s_gec'), 's_gec resolved mert',
  '[FR-073] Kaldırılmış içeriğin şikâyeti resolved olarak kapatılır'
);

-- Sahibinin kapattığı ilan kalkmış sayılmaz.
select pg_temp.run(
  'elif', $$select public.set_listing_status(pg_temp.ref('soru'), 'closed')$$
);
select pg_temp.report('s_soru_eski', 'can', 'listing', pg_temp.ref('soru'), 'spam');
select pg_temp.resolve('mert', 's_soru_eski', 'dismiss');
select pg_temp.report('s_soru', 'kerem', 'listing', pg_temp.ref('soru'), 'spam');

select pg_temp.rejected(
  'burak', $$select public.resolve_report(pg_temp.ref('s_soru'), 'close')$$,
  'state_changed', '[FR-073] Sahibinin kapattığı ilan kaldırılmış sayılmaz'
);

select pg_temp.resolve('burak', 's_soru', 'remove_content');

select is(
  (select status::text from public.listings where id = pg_temp.ref('soru')),
  'removed', '[FR-034] Kapatılmış ilan da kaldırılır'
);

select is(
  pg_temp.verdicts('s_soru', 's_soru_eski'),
  's_soru resolved burak, s_soru_eski dismissed mert',
  'Yeni karar, daha önce kapanmış şikâyeti değiştirmez'
);


-- ---------------------------------------------------------------------------
-- Mesaj kaldırma
-- ---------------------------------------------------------------------------

select pg_temp.resolve('burak', 's_kaba', 'remove_content');
select pg_temp.resolve('burak', 's_silinen', 'remove_content');

select results_eq($$
  select refs.name, message.body, message.deleted_at is not null, message.removed_at,
    removed.body
  from public.messages as message
  join refs on refs.id = message.id
  left join private.removed_message_texts as removed on removed.message_id = message.id
  where refs.name like 'm\_%'
  order by refs.name
$$, $$
  values
    ('m_kaba', null, false, now(), 'Kaba bir söz.'),
    ('m_olagan', 'Yarın görüşelim.', false, null, null),
    ('m_silinen', null, true, now(), 'Silinen kaba söz.')
$$, '[FR-055] Kaldırılan mesajın metni taşınır; önceden silinmiş mesaj da kaldırılır');

select is(
  pg_temp.verdicts('s_kaba', 's_silinen'),
  's_kaba resolved burak, s_silinen resolved burak',
  '[FR-073 AC1] Kaldırılan mesajın şikâyeti resolved olur'
);

select is(
  pg_temp.run('elif', $$
    select count(*) from public.messages
    where id in (pg_temp.ref('m_kaba'), pg_temp.ref('m_silinen')) and body is not null
  $$),
  '0', '[FR-055 AC3] Kaldırılan metin karşı tarafın aldığı veride bulunmaz'
);

select pg_temp.rejected(
  'burak', $$select public.get_reported_message(pg_temp.ref('s_kaba'))$$,
  'forbidden', '[SEC-005] Şikâyet kapanınca mesaj okunamaz'
);

select pg_temp.rejected(
  'selin', $$select public.delete_message(pg_temp.ref('m_kaba'))$$,
  'state_changed', 'Kaldırılmış mesajı göndereni silemez'
);

-- Moderatör kendi yazdığı mesajın şikâyetini göremez ve çözemez.
select pg_temp.book('o_bekleyen', 'kerem', 'ozet');
select pg_temp.send('m_burak', 'burak', 'kerem', 'Moderatörün mesajı.');
select pg_temp.report('s_mod_mesaj', 'kerem', 'message', pg_temp.ref('m_burak'), 'abuse');

select pg_temp.rejected('burak', sql, 'forbidden', name)
from (values
  ($$select public.get_reported_message(pg_temp.ref('s_mod_mesaj'))$$,
    'Moderatör kendi mesajını şikâyet yoluyla okuyamaz'),
  ($$select public.resolve_report(pg_temp.ref('s_mod_mesaj'), 'remove_content')$$,
    '[FR-073 AC4] Moderatör kendi mesajı hakkındaki şikâyeti çözemez')
) as call (sql, name);


-- ---------------------------------------------------------------------------
-- Değerlendirme kaldırma
-- ---------------------------------------------------------------------------

select results_eq($$
  select rating_avg, rating_count from public.profiles where id = pg_temp.person('selin')
$$, $$
  values (4.5::numeric(3, 2), 2)
$$, 'Kaldırmadan önce ortalama iki değerlendirmeyle hesaplanır');

select pg_temp.resolve('burak', 's_yorum', 'remove_content');

select results_eq($$
  select profile.rating_avg, profile.rating_count, review.removed_at,
    pg_temp.verdicts('s_yorum')
  from public.profiles as profile, public.reviews as review
  where profile.id = pg_temp.person('selin') and review.id = pg_temp.ref('y_dort')
$$, $$
  values (5::numeric(3, 2), 1, now(), 's_yorum resolved burak')
$$, '[FR-046 AC4] 4 yıldızlı değerlendirme kaldırılınca ortalama 5, sayı 1 olur');

select is(
  pg_temp.run('kerem', $$
    select count(*) from public.reviews where id = pg_temp.ref('y_dort')
  $$),
  '0', '[FR-046] Kaldırılan değerlendirme başkalarına görünmez'
);

select pg_temp.report('s_yorum2', 'kerem', 'review', pg_temp.ref('y_dort'), 'spam');
select pg_temp.resolve('burak', 's_yorum2', 'close');

select is(
  pg_temp.verdicts('s_yorum2'), 's_yorum2 resolved burak',
  '[FR-073] Kaldırılmış değerlendirmenin şikâyeti kapatılır'
);


-- ---------------------------------------------------------------------------
-- İtirazlı işin sohbeti
-- ---------------------------------------------------------------------------

select pg_temp.new_listing('itirazli', 'selin');
select pg_temp.book('itiraz', 'elif', 'itirazli', 'disputed');
select pg_temp.new_listing('burak_satici', 'burak');
select pg_temp.book('itiraz_burak', 'elif', 'burak_satici', 'disputed');
select pg_temp.new_listing('ece_satici', 'ece');
select pg_temp.book('itiraz_ece', 'elif', 'ece_satici', 'disputed');

select tests.login(pg_temp.person('burak'));

select results_eq($$
  select id, sender_id, sender_name, body, deleted_at, removed_at
  from public.get_dispute_messages(pg_temp.ref('itiraz'))
  where kind = 'text'
$$, $$
  values
    (pg_temp.ref('m_olagan'), pg_temp.person('selin'), 'Selin Koç', 'Yarın görüşelim.',
      null::timestamptz, null::timestamptz),
    (pg_temp.ref('m_silinen'), pg_temp.person('selin'), 'Selin Koç', 'Silinen kaba söz.',
      now(), now()),
    (pg_temp.ref('m_kaba'), pg_temp.person('selin'), 'Selin Koç', 'Kaba bir söz.',
      null, now())
$$, '[FR-044, FR-055 AC3, T6] İtirazı inceleyen moderatör silinen ve kaldırılan metinleri de okur');

select results_eq($$
  select sender_id, sender_name, body, listing_title
  from public.get_dispute_messages(pg_temp.ref('itiraz'))
  where kind = 'system'
  limit 2
$$, $$
  values
    (null::uuid, null::text, 'İtiraz açıldı. Moderatör bu sohbeti okuyabilir.', 'İlan itirazli'),
    (null, null, 'Başvuru kabul edildi.', 'İlan itirazli')
$$, '[FR-051] Sistem mesajı ilanın başlığıyla gelir; en yeni mesaj üsttedir');

select is_empty(
  $$select id from public.messages
    where conversation_id = pg_temp.conversation('elif', 'selin')$$,
  '[T7] Moderatör itirazlı sohbeti tablodan okuyamaz'
);

select tests.logout();

select pg_temp.rejected(who, sql, code, name)
from (values
  ('kerem', $$select public.get_dispute_messages(pg_temp.ref('itiraz'))$$,
    'forbidden', '[SEC-005] Öğrenci itirazlı sohbeti okuyamaz'),
  ('elif', $$select public.get_dispute_messages(pg_temp.ref('itiraz'))$$,
    'forbidden', 'Taraf olan öğrenci bu yoldan silinen metinleri okuyamaz'),
  ('burak', $$select public.get_dispute_messages(pg_temp.ref('biten_elif'))$$,
    'forbidden', '[SEC-005] İtirazı olmayan işin sohbeti okunamaz'),
  ('burak', $$select public.get_dispute_messages(pg_temp.ref('itiraz_burak'))$$,
    'forbidden', 'Moderatör taraf olduğu itirazın sohbetini bu yoldan okuyamaz'),
  ('ece', $$select public.get_dispute_messages(pg_temp.ref('itiraz_ece'))$$,
    'forbidden', 'Admin taraf olduğu itirazın sohbetini bu yoldan okuyamaz'),
  ('burak', $$select public.get_dispute_messages(gen_random_uuid())$$,
    'forbidden', 'Olmayan rezervasyonun sohbeti okunamaz'),
  ('burak', $$select public.get_dispute_messages(pg_temp.ref('itiraz'), now())$$,
    'invalid_input', 'Sayfa sınırının yalnız saati verilemez'),
  ('burak',
    $$select public.get_dispute_messages(pg_temp.ref('itiraz'), null, gen_random_uuid())$$,
    'invalid_input', 'Sayfa sınırının yalnız kimliği verilemez')
) as call (who, sql, code, name);

-- Aynı saati taşıyan 65 mesajla üç sayfa.
insert into public.messages (conversation_id, sender_id, kind, body)
select pg_temp.conversation('elif', 'selin'), pg_temp.person('elif'), 'text', 'Sayfa ' || n
from generate_series(1, 65) as n;

update public.messages set created_at = now() + interval '1 day' where body like 'Sayfa %';

create function pg_temp.dispute_pages()
returns table (page integer, size integer, id uuid, created_at timestamptz)
language plpgsql
as $$
declare
  v_at timestamptz;
  v_id uuid;
  v_page integer := 0;
begin
  perform tests.login(pg_temp.person('burak'));

  loop
    v_page := v_page + 1;

    return query
    select v_page, count(*) over ()::integer, message.id, message.created_at
    from public.get_dispute_messages(pg_temp.ref('itiraz'), v_at, v_id) as message;

    exit when not found or v_page = 9;

    select message.created_at, message.id into v_at, v_id
    from public.get_dispute_messages(pg_temp.ref('itiraz'), v_at, v_id) as message
    order by message.created_at, message.id
    limit 1;
  end loop;

  perform tests.logout();
end;
$$;

create temporary table pages as select * from pg_temp.dispute_pages();

select results_eq(
  'select distinct page, size from pages where page <= 2 order by page',
  'values (1, 30), (2, 30)', '[FR-044] Sohbet 30''ar mesajla gelir'
);

select results_eq($$
  select count(*), count(distinct id) from pages
$$, $$
  select count(*), count(*)
  from public.messages
  where conversation_id = pg_temp.conversation('elif', 'selin')
$$, 'Aynı saatli mesajlarda da hiçbir mesaj atlanmaz ve yinelenmez');


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

select ok(
  has_function_privilege('authenticated', name, 'execute')
    and not has_function_privilege('anon', name, 'execute')
    and not has_function_privilege('service_role', name, 'execute'),
  name || ' yalnız oturumlu istemciye açıktır'
)
from unnest(array[
  'public.get_open_reports()',
  'public.get_reported_message(uuid)',
  'public.get_dispute_messages(uuid, timestamptz, uuid)',
  'public.resolve_report(uuid, text)',
  'public.set_user_suspension(uuid, boolean)'
]) as name;

select ok(
  not has_function_privilege('authenticated', name, 'execute')
    and not has_function_privilege('anon', name, 'execute'),
  name || ' istemciye kapalıdır'
)
from unnest(array[
  'private.check_suspension_right(uuid)',
  'private.lock_open_work(uuid)',
  'private.suspend_user(uuid)'
]) as name;

select results_eq($$
  select circulating + held from private.credit_totals()
$$, $$
  select minted - burned from private.credit_totals()
$$, 'Moderasyon kararlarından sonra denetim eşitliği sağlanır');

select * from finish();

rollback;
