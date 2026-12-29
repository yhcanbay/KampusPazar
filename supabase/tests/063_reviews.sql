-- Değerlendirmeler: yazma, puan hesabı, bildirim, kaldırma.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(24);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- İlan ve rezervasyonların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p08r.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p08r.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p08r.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('burak', tests.create_user(
    'p08r.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
  )),
  ('can', tests.create_user(
    'p08r.can@ogr.ornekuni.edu.tr', 'Can Demir', '{student,moderator}'
  )),
  ('ece', tests.create_user(
    'p08r.ece@ogr.ornekuni.edu.tr', 'Ece Yıldız', '{student,admin}'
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

-- Elif alıcı olduğu işi tamamlanana kadar götürür.
create function pg_temp.complete(p_ref text, p_seller text)
returns void
language plpgsql
as $$
begin
  perform pg_temp.new_listing('ilan_' || p_ref, p_seller, 'offer', 10);
  perform pg_temp.apply(p_ref, 'elif', 'ilan_' || p_ref);
  perform pg_temp.act(p_seller, 'accept_booking', p_ref);
  perform pg_temp.act(p_seller, 'mark_delivered', p_ref);
  perform pg_temp.act('elif', 'confirm_received', p_ref);
end;
$$;

-- Oturumdaki kişinin değerlendirme eklemesi, uygulamadaki sütunlarla.
create function pg_temp.review(p_booking text, p_reviewee text, p_rating integer)
returns void
language sql
as $$
  insert into public.reviews (booking_id, reviewer_id, reviewee_id, rating, comment)
  values (
    pg_temp.ref(p_booking), auth.uid(), pg_temp.person(p_reviewee), p_rating, 'Yorum'
  );
$$;

create function pg_temp.score(p_name text)
returns text
language sql
stable
security definer
as $$
  select coalesce(round(rating_avg, 4)::text, 'yok') || ' / ' || rating_count
  from public.profiles where id = pg_temp.person(p_name);
$$;

create function pg_temp.review_notifications()
returns bigint
language sql
stable
security definer
as $$
  select count(*) from public.notifications where type = 'review_received';
$$;

select pg_temp.fund('elif', 100);
select pg_temp.complete('r1', 'selin');
select pg_temp.complete('r2', 'selin');
select pg_temp.complete('r3', 'selin');

select pg_temp.new_listing('ilan_r4', 'selin', 'offer', 10);
select pg_temp.apply('r4', 'elif', 'ilan_r4');
select pg_temp.act('selin', 'accept_booking', 'r4');
select pg_temp.act('selin', 'mark_delivered', 'r4');


-- ---------------------------------------------------------------------------
-- Yazma
-- ---------------------------------------------------------------------------

select is(pg_temp.score('selin'), 'yok / 0', 'Değerlendirilmeyenin puanı boştur');

select tests.login(pg_temp.person('elif'));

select lives_ok(
  $$select pg_temp.review('r1', 'selin', 5)$$,
  '[FR-046, SEC-020] Alıcı tamamlanmış işin satıcısını değerlendirir'
);

select throws_ok(sql, code, null, name)
from (values
  ($$select pg_temp.review('r1', 'selin', 1)$$, '23505',
    '[FR-046 AC1] Aynı rezervasyon ikinci kez değerlendirilemez'),
  ($$select pg_temp.review('r4', 'selin', 5)$$, '42501',
    '[FR-046 AC2] Teslim edilmiş ama tamamlanmamış iş değerlendirilemez'),
  ($$select pg_temp.review('r2', 'kerem', 5)$$, '42501',
    '[SEC-020] İşin tarafı olmayan kişi değerlendirilemez'),
  ($$select pg_temp.review('r2', 'selin', 6)$$, '23514',
    '[FR-046] Puan 5''i aşamaz')
) as call (sql, code, name);

select is(
  pg_temp.score('selin'), '5.0000 / 1',
  '[FR-046] Reddedilen denemeler puanı değiştirmez'
);

select lives_ok(
  $$select pg_temp.review('r2', 'selin', 4)$$, 'İkinci iş ayrıca değerlendirilir'
);

select is(
  pg_temp.score('selin'), '4.5000 / 2',
  '[FR-046 AC3] 5 ve 4 yıldızın ortalaması 4,5, sayısı 2''dir'
);

select tests.login(pg_temp.person('kerem'));

select throws_ok(
  $$select pg_temp.review('r3', 'selin', 1)$$, '42501', null,
  '[SEC-020] Taraf olmayan kişi değerlendirme yazamaz'
);

select tests.login(pg_temp.person('selin'));

select lives_ok(
  $$select pg_temp.review('r1', 'elif', 3)$$,
  '[FR-046] Satıcı da aynı işin alıcısını değerlendirir'
);

select tests.logout();

select is(pg_temp.score('elif'), '3.0000 / 1', 'Alıcının puanı ayrı hesaplanır');
select is(pg_temp.score('selin'), '4.5000 / 2', 'Yazanın kendi puanı değişmez');
select is(pg_temp.score('kerem'), 'yok / 0', 'İlgisiz kullanıcının puanı değişmez');

select bag_eq($$
  select people.name || ' ' || booking.name || ' ' || (notification.payload ->> 'rating')
  from public.notifications as notification
  join people on people.id = notification.user_id
  join public.reviews as review
    on notification.payload
      = jsonb_build_object('review_id', review.id, 'rating', review.rating)
  join refs as booking on booking.id = review.booking_id
  where notification.type = 'review_received'
$$, array['selin r1 5', 'selin r2 4', 'elif r1 3'],
  '[FR-070] Her değerlendirme değerlendirilene kimliği ve puanıyla bildirilir');

select is(pg_temp.review_notifications(), 3::bigint, 'Başka review_received bildirimi yoktur');


-- ---------------------------------------------------------------------------
-- Değiştirme ve kaldırma
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('elif'));

select throws_ok(sql, '42501', null, name)
from (values
  ('update public.reviews set rating = 1 where reviewer_id = auth.uid()',
    '[FR-046 AC5] Gönderilmiş değerlendirmenin yıldızı değiştirilemez'),
  ('update public.reviews set removed_at = now() where reviewer_id = auth.uid()',
    '[FR-046] Gönderen değerlendirmesini kaldıramaz'),
  ('delete from public.reviews where reviewer_id = auth.uid()',
    '[FR-046] Gönderen değerlendirmesini silemez')
) as call (sql, name);

select tests.logout();

update public.reviews set removed_at = now() where booking_id = pg_temp.ref('r2');

select is(
  pg_temp.score('selin'), '5.0000 / 1',
  '[FR-046 AC4] 4 yıldızlı değerlendirme kaldırılınca ortalama 5, sayı 1 olur'
);

select tests.login(pg_temp.person('elif'));

select throws_ok(
  $$select pg_temp.review('r2', 'selin', 5)$$, '23505', null,
  '[FR-046] Değerlendirmesi kaldırılan aynı işi yeniden değerlendiremez'
);

select tests.logout();

update public.reviews set removed_at = now()
where booking_id = pg_temp.ref('r1') and reviewee_id = pg_temp.person('selin');

select is(
  pg_temp.score('selin'), 'yok / 0',
  '[FR-046] Bütün değerlendirmeler kaldırılınca ortalama boş, sayı 0 olur'
);

select is(pg_temp.score('elif'), '3.0000 / 1', 'Kaldırma öteki tarafın puanını etkilemez');

select is(
  pg_temp.review_notifications(), 3::bigint, 'Kaldırma yeni bildirim yazmaz'
);

select * from finish();

rollback;
