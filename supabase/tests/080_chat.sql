-- Sohbet: mesajın saati, bildirimi, listesi, okuma sınırı, silme ve canlı yayın.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(81);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

-- Sohbet, rezervasyon ve mesajların testlerdeki kısa adları.
create temporary table refs (name text primary key, id uuid not null unique);

grant select on people, refs to public;

insert into people values
  ('elif', tests.create_user('p11.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p11.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p11.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('deniz', tests.create_user('p11.deniz@ogr.ornekuni.edu.tr', 'Deniz Ak')),
  ('burak', tests.create_user(
    'p11.burak@ogr.ornekuni.edu.tr', 'Burak Şen', '{student,moderator}'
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

-- Kişi mesajı istemcinin yazdığı sütunlarla yazar.
create function pg_temp.send(p_ref text, p_who text, p_conversation text, p_body text)
returns void
language plpgsql
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  perform pg_temp.run(p_who, format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body)
     values (%L, %L, %L, ''text'', %L) returning id',
    v_id, pg_temp.ref(p_conversation), pg_temp.person(p_who), p_body
  ));
  insert into refs values (p_ref, v_id);
end;
$$;

create function pg_temp.mark_read(p_who text, p_conversation text, p_message text)
returns void
language sql
as $$
  select pg_temp.run(p_who, format(
    'select public.mark_conversation_read(%L, %L)',
    pg_temp.ref(p_conversation), pg_temp.ref(p_message)
  ));
$$;

create function pg_temp.unread(p_who text)
returns integer
language sql
as $$
  select pg_temp.run(p_who, 'select public.get_unread_message_count()')::integer;
$$;

-- Kişinin sohbet listesinin bir sayfası, sıra numarasıyla.
create function pg_temp.conversations(
  p_who text,
  p_before timestamptz default null,
  p_before_id uuid default null
)
returns table (
  n bigint,
  conversation_id uuid,
  other_user_id uuid,
  other_name text,
  last_message_at timestamptz,
  last_message_kind public.message_kind,
  last_message_body text,
  last_message_sender_id uuid,
  last_message_deleted boolean,
  last_message_removed boolean,
  unread_count integer
)
language plpgsql
as $$
begin
  perform tests.login(pg_temp.person(p_who));
  return query
  select row_number() over (), page.*
  from public.get_conversations(p_before, p_before_id) as page;
  perform tests.logout();
end;
$$;

create function pg_temp.listed_unread(p_who text, p_conversation text)
returns integer
language sql
as $$
  select unread_count
  from pg_temp.conversations(p_who)
  where conversation_id = pg_temp.ref(p_conversation);
$$;

-- Sohbetin bu kişiye yazılmış bildirimleri: okunmamış / hepsi.
create function pg_temp.notices(p_who text, p_conversation text)
returns text
language sql
stable
as $$
  select count(*) filter (where read_at is null) || '/' || count(*)
  from public.notifications
  where user_id = pg_temp.person(p_who)
    and type = 'new_message'
    and payload = jsonb_build_object('conversation_id', pg_temp.ref(p_conversation));
$$;

-- Kişinin okuma sınırındaki mesajın kısa adı.
create function pg_temp.boundary(p_who text, p_conversation text)
returns text
language sql
stable
as $$
  select refs.name
  from public.conversations as conversation
  join refs on refs.id = case
    when conversation.user_a_id = pg_temp.person(p_who)
      then conversation.user_a_last_read_message_id
    else conversation.user_b_last_read_message_id
  end
  where conversation.id = pg_temp.ref(p_conversation);
$$;

create function pg_temp.sent_at(p_message text)
returns timestamptz
language sql
stable
as $$
  select created_at from public.messages where id = pg_temp.ref(p_message);
$$;

-- Rezervasyonla birlikte açılan sohbet. Başvuran, ilan sahibinin teklifine
-- başvurur.
create function pg_temp.open_conversation(p_ref text, p_owner text, p_applicant text)
returns void
language plpgsql
as $$
declare
  v_listing_id uuid;
begin
  perform tests.set_balance(pg_temp.person(p_applicant), 100);
  v_listing_id := tests.create_listing(pg_temp.person(p_owner), 'offer', 5, 3);

  insert into refs values (
    'booking_' || p_ref,
    pg_temp.run(p_applicant, format(
      'select public.apply_booking(%L, 5, null)', v_listing_id
    ))::uuid
  );

  insert into refs
  select p_ref, id
  from public.conversations
  where user_a_id = least(pg_temp.person(p_owner), pg_temp.person(p_applicant))
    and user_b_id = greatest(pg_temp.person(p_owner), pg_temp.person(p_applicant));
end;
$$;

select pg_temp.open_conversation('elif_selin', 'selin', 'elif');
select pg_temp.open_conversation('elif_kerem', 'kerem', 'elif');


-- ---------------------------------------------------------------------------
-- Sistem mesajı
-- ---------------------------------------------------------------------------

select is(
  pg_temp.listed_unread('selin', 'elif_selin'), 0,
  '[FR-054 AC2] Yalnız sistem mesajı olan sohbet okunmamış saymaz'
);
select is(pg_temp.unread('selin'), 0, '[FR-054 AC2] Sekmedeki sayı da 0''dır');
select is(
  pg_temp.notices('selin', 'elif_selin') || ' ' || pg_temp.notices('elif', 'elif_selin'),
  '0/0 0/0', 'Sistem mesajı new_message bildirimi yazmaz'
);
select is(
  (
    select last_message_at from public.conversations
    where id = pg_temp.ref('elif_selin')
  ),
  (
    select created_at from public.messages
    where conversation_id = pg_temp.ref('elif_selin')
  ),
  'Sistem mesajı sohbetin son mesaj zamanını yazar'
);

select private.post_booking_message(pg_temp.ref('booking_elif_selin'), 'Birinci.');
select private.post_booking_message(pg_temp.ref('booking_elif_selin'), 'İkinci.');

select is(
  (
    select string_agg(body, ' ' order by created_at, id)
    from public.messages
    where conversation_id = pg_temp.ref('elif_selin')
  ),
  'Elif Aydın başvurdu. Birinci. İkinci.',
  'Aynı işlemde yazılan sistem mesajları yazılma sırasındadır'
);
select is(
  (
    select count(distinct created_at)::integer
    from public.messages
    where conversation_id = pg_temp.ref('elif_selin')
  ),
  3, 'Aynı sohbette iki mesajın saati aynı olmaz'
);

select throws_ok(
  $$select pg_temp.run('elif', format(
    'insert into public.messages (conversation_id, sender_id, kind, body)
     values (%L, %L, ''system'', ''Sahte.'')',
    pg_temp.ref('elif_selin'), pg_temp.person('elif')
  ))$$,
  '42501', null, '[FR-051 AC2] İstemci system türünde mesaj yazamaz'
);


-- ---------------------------------------------------------------------------
-- Mesaj yazma
-- ---------------------------------------------------------------------------

create temporary table before_send as select clock_timestamp() as at;

select lives_ok(
  $$select pg_temp.send('s1', 'elif', 'elif_selin', 'Merhaba')$$,
  'Katılımcı mesaj yazar'
);
select ok(
  pg_temp.sent_at('s1') > (select at from before_send),
  'Mesajın saati işlemin başladığı an değil, yazıldığı andır'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'insert into public.messages (conversation_id, sender_id, kind, body, created_at)
     values (%L, %L, ''text'', ''Eski'', ''2020-01-01'')',
    pg_temp.ref('elif_selin'), pg_temp.person('elif')
  ))$$,
  '42501', null, 'İstemci mesajın saatini veremez'
);

update public.conversations
set last_message_at = '2099-01-01T00:00:00Z'
where id = pg_temp.ref('elif_kerem');

select lives_ok(
  $$select pg_temp.send('k_future', 'kerem', 'elif_kerem', 'Gelecek')$$,
  'Saati ileride kalan sohbete de yazılır'
);
select is(
  pg_temp.sent_at('k_future'), '2099-01-01T00:00:00.000001Z'::timestamptz,
  'Mesajın saati sohbetin son mesajından en az 1 mikrosaniye sonradır'
);
select is(
  (
    select last_message_at from public.conversations
    where id = pg_temp.ref('elif_kerem')
  ),
  '2099-01-01T00:00:00.000001Z'::timestamptz,
  'Yeni mesaj sohbetin son mesaj zamanını yazar'
);

delete from public.messages where id = pg_temp.ref('k_future');
delete from public.notifications where user_id = pg_temp.person('elif');
update public.conversations
set last_message_at = (
  select max(created_at) from public.messages
  where conversation_id = pg_temp.ref('elif_kerem')
)
where id = pg_temp.ref('elif_kerem');

select throws_ok(
  $$select pg_temp.send('x', 'elif', 'elif_selin', '')$$,
  '23514', null, '[FR-055 AC1] Boş mesaj yazılamaz'
);
select throws_ok(
  $$select pg_temp.send('x', 'elif', 'elif_selin', '   ')$$,
  '23514', null, '[FR-055 AC1] Yalnız boşluktan oluşan mesaj yazılamaz'
);
select throws_ok(
  $$select pg_temp.send('x', 'elif', 'elif_selin', repeat('a', 2001))$$,
  '23514', null, '[FR-055 AC1] 2001 karakterlik mesaj yazılamaz'
);
select lives_ok(
  $$select pg_temp.send('s_long', 'elif', 'elif_selin', repeat('😀', 2000))$$,
  '2000 karakterlik mesaj yazılır'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'insert into public.messages (conversation_id, sender_id, kind, body)
     values (%L, %L, ''text'', ''Taklit'')',
    pg_temp.ref('elif_selin'), pg_temp.person('selin')
  ))$$,
  '42501', null, 'Başkasının adına mesaj yazılamaz'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'insert into public.messages (id, conversation_id, sender_id, kind, body)
     values (%L, %L, %L, ''text'', ''Merhaba'')',
    pg_temp.ref('s1'), pg_temp.ref('elif_selin'), pg_temp.person('elif')
  ))$$,
  '23505', null, 'Aynı kimlikle yeniden gönderilen mesaj ikinci kez eklenmez'
);


-- ---------------------------------------------------------------------------
-- Katılımcı olmayanlar
-- ---------------------------------------------------------------------------

select is(
  pg_temp.run('deniz', format(
    'select count(*) from public.messages where conversation_id = %L',
    pg_temp.ref('elif_selin')
  )),
  '0', '[FR-052 AC1] [T4] Katılımcı olmayan öğrenci mesajları okuyamaz'
);
select is(
  pg_temp.run('burak', format(
    'select count(*) from public.messages where conversation_id = %L',
    pg_temp.ref('elif_selin')
  )),
  '0', '[T7] Moderatör, katılımcısı olmadığı itirazsız sohbeti okuyamaz'
);
select throws_ok(
  $$select pg_temp.send('x', 'deniz', 'elif_selin', 'Merhaba')$$,
  '42501', null, '[FR-052 AC1] Katılımcı olmayan mesaj yazamaz'
);
select is(
  pg_temp.run('deniz', 'select count(*) from public.get_conversations()'),
  '0', 'Sohbeti olmayanın listesi boştur'
);
select is(pg_temp.unread('deniz'), 0, 'Sohbeti olmayanın okunmamış sayısı 0''dır');
select throws_ok(
  $$select pg_temp.mark_read('deniz', 'elif_selin', 's1')$$,
  'P0001', 'forbidden', 'Katılımcı olmayan okundu işaretleyemez'
);
select throws_ok(
  $$select pg_temp.run('deniz', format(
    'select public.is_conversation_blocked(%L)', pg_temp.ref('elif_selin')
  ))$$,
  'P0001', 'forbidden', 'Katılımcı olmayan engeli soramaz'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.mark_conversation_read(%L, %L)',
    gen_random_uuid(), pg_temp.ref('s1')
  ))$$,
  'P0001', 'forbidden', 'Olmayan sohbet okundu işaretlenemez'
);


-- ---------------------------------------------------------------------------
-- Bildirim ve okunmamış sayısı
-- ---------------------------------------------------------------------------

-- Önceki iki mesaj okunur; sayılar baştan başlar.
select pg_temp.mark_read('selin', 'elif_selin', 's_long');

select is(pg_temp.unread('selin'), 0, 'Son mesaja kadar okununca okunmamış kalmaz');
select is(
  pg_temp.notices('selin', 'elif_selin'), '0/1',
  '[FR-070 AC4] Okunmamış mesaj kalmayınca bildirim okundu olur'
);

select pg_temp.send('a1', 'elif', 'elif_selin', 'Bir');

select is(
  pg_temp.notices('selin', 'elif_selin'), '1/2',
  '[FR-070 AC4] Sohbetten çıktıktan sonra gelen mesaj yeni bildirim oluşturur'
);

select pg_temp.send('a2', 'elif', 'elif_selin', 'İki');
select pg_temp.send('a3', 'elif', 'elif_selin', 'Üç');

select is(
  pg_temp.notices('selin', 'elif_selin'), '1/2',
  '[FR-070 AC3] Okunmamış bildirim varken sonraki mesajlar yenisini yazmaz'
);
select is(
  pg_temp.notices('elif', 'elif_selin'), '0/0',
  'Yazan kendi mesajının bildirimini almaz'
);
select is(
  pg_temp.listed_unread('selin', 'elif_selin'), 3,
  '[FR-054 AC1] Okunmamış 3 mesajı olan sohbet listede 3 gösterir'
);
select is(
  pg_temp.listed_unread('elif', 'elif_selin'), 0,
  'Kişinin kendi mesajları okunmamış sayılmaz'
);

select pg_temp.send('k1', 'kerem', 'elif_kerem', 'Selam');
select pg_temp.send('k2', 'kerem', 'elif_kerem', 'Yarın uygun mu?');
select pg_temp.send('b1', 'selin', 'elif_selin', 'Tamam');
select pg_temp.send('b2', 'selin', 'elif_selin', 'Olur');
select pg_temp.send('b3', 'selin', 'elif_selin', 'Görüşürüz');

select is(
  pg_temp.unread('elif'), 5,
  '[FR-054 AC3] Bir sohbette 3, diğerinde 2 okunmamış mesaj toplam 5 sayılır'
);
select is(
  pg_temp.notices('elif', 'elif_kerem') || ' ' || pg_temp.notices('elif', 'elif_selin'),
  '1/1 1/1', 'Her sohbetin bildirimi ayrıdır'
);

select pg_temp.mark_read('selin', 'elif_selin', 'a2');

select is(
  pg_temp.unread('selin'), 1,
  '[FR-054 AC4] Ekrana alınmamış üçüncü mesaj okunmamış kalır'
);
select is(
  pg_temp.notices('selin', 'elif_selin'), '1/2',
  '[FR-054 AC4] Okunmamış mesaj kaldıkça bildirim de okunmamıştır'
);

select pg_temp.mark_read('selin', 'elif_selin', 'a3');

select is(pg_temp.unread('selin'), 0, '[FR-054 AC4] Üçüncü okununca sayı 0 olur');
select is(
  pg_temp.notices('selin', 'elif_selin'), '0/2',
  '[FR-054 AC4] Üçüncü okununca bildirim okundu olur'
);
select is(
  pg_temp.boundary('selin', 'elif_selin'), 'a3', 'Okuma sınırı verilen mesajdır'
);

select pg_temp.mark_read('selin', 'elif_selin', 'a1');

select is(
  pg_temp.boundary('selin', 'elif_selin'), 'a3', 'Okuma sınırı geriye gitmez'
);
select is(
  pg_temp.boundary('elif', 'elif_selin'), null,
  'Bir tarafın okuması ötekinin sınırını değiştirmez'
);
select throws_ok(
  $$select pg_temp.mark_read('elif', 'elif_selin', 'k1')$$,
  'P0001', 'invalid_input', 'Başka sohbetin mesajıyla okundu işaretlenemez'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.mark_conversation_read(%L, null)', pg_temp.ref('elif_selin')
  ))$$,
  'P0001', 'invalid_input', 'Mesaj verilmeden okundu işaretlenemez'
);

select pg_temp.mark_read('elif', 'elif_selin', 'b3');

select pg_temp.mark_read('elif', 'elif_selin', 'b1');

select is(
  pg_temp.boundary('elif', 'elif_selin'), 'b3',
  'Öteki tarafın okuma sınırı da geriye gitmez'
);
select is(pg_temp.unread('elif'), 2, 'Okunan sohbet ötekinin sayısını değiştirmez');
select is(
  pg_temp.notices('elif', 'elif_kerem') || ' ' || pg_temp.notices('elif', 'elif_selin'),
  '1/1 0/1', 'Yalnız okunan sohbetin bildirimi okundu olur'
);


-- ---------------------------------------------------------------------------
-- Mesaj silme
-- ---------------------------------------------------------------------------

select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.delete_message(%L)', pg_temp.ref('k1')
  ))$$,
  'P0001', 'forbidden', '[FR-055 AC2] Karşı tarafın mesajı silinemez'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.delete_message(%L)',
    (
      select id from public.messages
      where conversation_id = pg_temp.ref('elif_kerem') and kind = 'system'
      limit 1
    )
  ))$$,
  'P0001', 'forbidden', 'Sistem mesajı silinemez'
);
select throws_ok(
  $$select pg_temp.run('elif', format(
    'select public.delete_message(%L)', gen_random_uuid()
  ))$$,
  'P0001', 'forbidden', 'Olmayan mesaj silinemez'
);
select lives_ok(
  $$select pg_temp.run('kerem', format(
    'select public.delete_message(%L)', pg_temp.ref('k2')
  ))$$,
  'Yazan kendi mesajını siler'
);
select results_eq(
  $$select body, deleted_at is not null, removed_at is null
    from public.messages where id = pg_temp.ref('k2')$$,
  $$values (null::text, true, true)$$,
  '[FR-055 AC3] Silinen mesajın metni tabloda boştur'
);
select is(
  (
    select body from private.removed_message_texts
    where message_id = pg_temp.ref('k2')
  ),
  'Yarın uygun mu?', '[FR-055 AC3] Silinen metin ayrı tabloya taşınır'
);
select throws_ok(
  $$select pg_temp.run('elif', 'select body from private.removed_message_texts')$$,
  '42501', null, '[FR-055 AC3] Silinen metni istemci okuyamaz'
);
select throws_ok(
  $$select pg_temp.run('kerem', format(
    'select public.delete_message(%L)', pg_temp.ref('k2')
  ))$$,
  'P0001', 'state_changed', 'Silinmiş mesaj yeniden silinemez'
);
select is(pg_temp.unread('elif'), 1, 'Silinen mesaj okunmamış sayılmaz');
select results_eq(
  $$select last_message_body, last_message_deleted, last_message_removed
    from pg_temp.conversations('elif')
    where conversation_id = pg_temp.ref('elif_kerem')$$,
  $$values (null::text, true, false)$$,
  'Listede silinen son mesajın metni bulunmaz'
);

update public.messages
set body = null, removed_at = now()
where id = pg_temp.ref('k1');

select is(pg_temp.unread('elif'), 0, 'Kaldırılan mesaj okunmamış sayılmaz');
select throws_ok(
  $$select pg_temp.run('kerem', format(
    'select public.delete_message(%L)', pg_temp.ref('k1')
  ))$$,
  'P0001', 'state_changed', 'Kaldırılmış mesaj silinemez'
);


-- ---------------------------------------------------------------------------
-- Engelleme
-- ---------------------------------------------------------------------------

select is(
  pg_temp.run('elif', format(
    'select public.is_conversation_blocked(%L)', pg_temp.ref('elif_selin')
  )),
  'false', 'Engelleme yoksa sohbet açıktır'
);

insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.person('selin'), pg_temp.person('elif'));

select is(
  pg_temp.run('elif', format(
    'select public.is_conversation_blocked(%L)', pg_temp.ref('elif_selin')
  )) || ' ' || pg_temp.run('selin', format(
    'select public.is_conversation_blocked(%L)', pg_temp.ref('elif_selin')
  )),
  'true true', 'Engeli iki taraf da görür'
);
select throws_ok(
  $$select pg_temp.send('x', 'elif', 'elif_selin', 'Merhaba')$$,
  '42501', null, '[FR-052 AC2] Engellenen yazamaz'
);
select throws_ok(
  $$select pg_temp.send('x', 'selin', 'elif_selin', 'Merhaba')$$,
  '42501', null, '[FR-052 AC2] Engelleyen yazamaz'
);
select is(
  pg_temp.run('elif', format(
    'select count(*) from public.messages where conversation_id = %L',
    pg_temp.ref('elif_selin')
  )),
  '11', '[FR-052 AC2] Engellenen eski mesajları okur'
);
select is(
  pg_temp.run('selin', format(
    'select count(*) from public.messages where conversation_id = %L',
    pg_temp.ref('elif_selin')
  )),
  '11', '[FR-052 AC2] Engelleyen eski mesajları okur'
);


-- ---------------------------------------------------------------------------
-- Sayfalama
-- ---------------------------------------------------------------------------

insert into people
select
  'kisi_' || lpad(n::text, 2, '0'),
  tests.create_user(
    'p11.kisi' || n || '@ogr.ornekuni.edu.tr',
    'Kişi ' || translate(n::text, '0123456789', 'ABCDEFGHIJ')
  )
from generate_series(1, 21) as n;

insert into public.conversations (user_a_id, user_b_id, last_message_at)
select
  least(id, pg_temp.person('deniz')), greatest(id, pg_temp.person('deniz')),
  '2026-12-20T11:30:00.123456Z'
from people
where name like 'kisi_%';

create temporary table first_page as
select * from pg_temp.conversations('deniz');

create temporary table second_page as
select page.*
from first_page
cross join lateral pg_temp.conversations(
  'deniz', first_page.last_message_at, first_page.conversation_id
) as page
where first_page.n = 20;

select is((select count(*)::integer from first_page), 20, 'Sohbetler 20''şer gelir');
select is(
  (select count(*)::integer from second_page), 1,
  'Eşit saatli 21. sohbet ikinci sayfadadır'
);
select results_eq(
  $$select conversation_id from (
      select 1 as page, * from first_page union all select 2, * from second_page
    ) as pages order by page, n$$,
  $$select id from public.conversations
    where pg_temp.person('deniz') in (user_a_id, user_b_id)
    order by last_message_at desc, id desc$$,
  'Sayfalar kimlik sırasıyla kayıpsız ve yinelenmeden devam eder'
);
select throws_ok(
  $$select pg_temp.run('deniz', 'select public.get_conversations(now(), null)')$$,
  'P0001', 'invalid_input', 'Yalnız saat verilerek sonraki sayfa istenemez'
);
select throws_ok(
  $$select pg_temp.run('deniz',
    'select public.get_conversations(null, gen_random_uuid())')$$,
  'P0001', 'invalid_input', 'Yalnız kimlik verilerek sonraki sayfa istenemez'
);

-- Eşit saatli 31 mesaj; saat trigger'dan sonra eşitlenir.
insert into refs
select 'esit', id
from public.conversations
where pg_temp.person('deniz') in (user_a_id, user_b_id)
  and pg_temp.person('kisi_01') in (user_a_id, user_b_id);

insert into public.messages (conversation_id, sender_id, kind, body)
select pg_temp.ref('esit'), pg_temp.person('kisi_01'), 'text', 'Mesaj ' || n
from generate_series(1, 31) as n;

update public.messages
set created_at = '2026-12-20T11:30:00.123456Z'
where conversation_id = pg_temp.ref('esit');

insert into refs
select 'esit_' || row_number() over (order by id), id
from public.messages
where conversation_id = pg_temp.ref('esit');

select is(pg_temp.unread('deniz'), 31, 'Eşit saatli mesajların hepsi sayılır');

select pg_temp.mark_read('deniz', 'esit', 'esit_30');

select is(
  pg_temp.unread('deniz'), 1,
  'Eşit saatli mesajlarda okuma sınırı kimlik sırasına göredir'
);
select is(
  pg_temp.notices('deniz', 'esit'), '1/1',
  'Eşit saatli son mesaj okunmadan bildirim okundu olmaz'
);

select pg_temp.mark_read('deniz', 'esit', 'esit_31');
select pg_temp.mark_read('deniz', 'esit', 'esit_2');

select is(
  pg_temp.boundary('deniz', 'esit'), 'esit_31',
  'Eşit saatli mesajlarda da okuma sınırı geriye gitmez'
);


-- ---------------------------------------------------------------------------
-- Liste
-- ---------------------------------------------------------------------------

select results_eq(
  $$select other_name, last_message_kind::text, last_message_body,
      last_message_sender_id = pg_temp.person('selin'),
      other_user_id = pg_temp.person('selin'), last_message_deleted, unread_count
    from pg_temp.conversations('elif') where conversation_id = pg_temp.ref('elif_selin')$$,
  $$values ('Selin Koç', 'text', 'Görüşürüz', true, true, false, 0)$$,
  'Satırda karşı taraf, son mesaj ve yazanı bulunur'
);
select results_eq(
  $$select conversation_id from pg_temp.conversations('elif') order by n$$,
  $$select id from public.conversations
    where pg_temp.person('elif') in (user_a_id, user_b_id)
    order by last_message_at desc$$,
  'Son mesajı en yeni olan sohbet üsttedir'
);


-- ---------------------------------------------------------------------------
-- Canlı yayın ve izinler
-- ---------------------------------------------------------------------------

select is(
  (
    select string_agg(format('%s.%s', schemaname, tablename), ', ')
    from pg_publication_tables
    where pubname = 'supabase_realtime'
  ),
  'public.messages',
  'Yalnız mesajlar canlı yayınlanır'
);
select is(
  (select relreplident::text from pg_class where oid = 'public.messages'::regclass),
  'd', 'Güncellemede mesajın eski metni yayına girmez'
);

create temporary table chat_functions (signature text, client boolean);

insert into chat_functions values
  ('private.unread_message_count(uuid, uuid)', false),
  ('private.stamp_message()', false),
  ('private.handle_message()', false),
  ('public.get_conversations(timestamptz, uuid)', true),
  ('public.get_unread_message_count()', true),
  ('public.mark_conversation_read(uuid, uuid)', true),
  ('public.is_conversation_blocked(uuid)', true),
  ('public.delete_message(uuid)', true);

select is_empty(
  $$select signature from chat_functions
    where has_function_privilege('authenticated', signature, 'execute') <> client
      or has_function_privilege('anon', signature, 'execute')$$,
  'Yalnız istemcinin çağırdığı fonksiyonlar, yalnız oturumla çalışır'
);
select is_empty(
  $$select signature
    from chat_functions
    join pg_proc on pg_proc.oid = signature::regprocedure
    where not prosecdef or proconfig is distinct from array['search_path=""']$$,
  'Fonksiyonlar security definer''dır ve arama yolları boştur'
);

select * from finish();

rollback;
