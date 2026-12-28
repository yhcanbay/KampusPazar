-- Kredi ekonomisi: bakiye hareketi, bonus, admin düzeltmesi, ayarlar, denetim.
--
-- Yardımcılar 000_setup.sql dosyasındadır. Bütün test verisi geri alınır.

begin;

create extension if not exists pgtap with schema extensions;

select plan(84);


-- ---------------------------------------------------------------------------
-- Bu dosyanın yardımcıları
-- ---------------------------------------------------------------------------

create temporary table people (name text primary key, id uuid not null unique);

grant select on people to public;

insert into people values
  ('elif', tests.create_user('p06.elif@ogr.ornekuni.edu.tr', 'Elif Aydın')),
  ('selin', tests.create_user('p06.selin@ogr.ornekuni.edu.tr', 'Selin Koç')),
  ('kerem', tests.create_user('p06.kerem@ogr.ornekuni.edu.tr', 'Kerem Tunç')),
  ('mod', tests.create_user(
    'p06.mod@ogr.ornekuni.edu.tr', 'Moderatör Test', '{student,moderator}'
  )),
  ('admin', tests.create_user(
    'p06.admin@ogr.ornekuni.edu.tr', 'Admin Test', '{student,admin}'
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

create function pg_temp.balance(p_name text)
returns integer
language sql
stable
security definer
as $$
  select balance from public.wallets where user_id = pg_temp.person(p_name);
$$;

create function pg_temp.move(
  p_name text,
  p_amount integer,
  p_type public.ledger_type default 'admin_adjust'
)
returns uuid
language sql
as $$
  select private.wallet_move(
    pg_temp.person(p_name), p_amount, p_type,
    case p_type when 'admin_adjust' then 'admin_adjust' end,
    case p_type when 'admin_adjust' then gen_random_uuid() end,
    case p_type when 'admin_adjust' then 'Test' end
  );
$$;

-- Kredi tablolarının tamamı. Reddedilen işlem hiçbirini değiştirmemelidir.
-- Çağıranın göremediği satırlar da sayılsın diye tablo sahibiyle çalışır.
create function pg_temp.credit_state()
returns jsonb
language sql
stable
security definer
as $$
  select jsonb_build_object(
    'wallets', (select jsonb_agg(to_jsonb(w) order by w.user_id) from public.wallets as w),
    'ledger', (select jsonb_agg(to_jsonb(l) order by l.id) from public.point_ledger as l),
    'escrows', (select jsonb_agg(to_jsonb(e) order by e.id) from public.escrows as e)
  );
$$;

-- İşlemin verilen kodla reddedildiğini ve krediye dokunmadığını denetler.
create function pg_temp.rejected(p_sql text, p_code text, p_name text)
returns setof text
language plpgsql
as $$
declare
  v_before jsonb := pg_temp.credit_state();
begin
  return next throws_ok(p_sql, 'P0001', p_code, p_name);
  return next is(
    pg_temp.credit_state(), v_before, p_name || ' (kredi tabloları değişmez)'
  );
end;
$$;

create temporary table totals_before as select * from private.credit_totals();


-- ---------------------------------------------------------------------------
-- Başlangıç bonusu
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('elif'));

select is(
  public.claim_signup_bonus(), 50, '[FR-006 AC1] Bonus çağrısı yüklenen tutarı döner'
);

select results_eq($$
  select amount, balance_after, type::text, ref_type, ref_id, note
  from public.point_ledger
$$, $$
  values (50, 50, 'signup_bonus', null::text, null::uuid, null::text)
$$, '[FR-006 AC1] Defterde yalnız bir signup_bonus satırı vardır');

select is(
  pg_temp.balance('elif'), 50, '[FR-006 AC1] İlk girişten sonra bakiye 50''dir'
);

select is(
  (select signup_bonus_given from public.profiles where id = auth.uid()), true,
  '[FR-006] Bonusun verildiği profile yazılır'
);

create temporary table state_before as select pg_temp.credit_state() as state;

select is(public.claim_signup_bonus(), 0, '[FR-006 AC2] İkinci çağrı 0 döner');

select is(
  pg_temp.credit_state(), (select state from state_before),
  '[FR-006 AC2] İkinci çağrı bakiyeyi ve defteri değiştirmez'
);

select tests.logout();


-- ---------------------------------------------------------------------------
-- Denetim eşitliği
-- ---------------------------------------------------------------------------

-- Bakiyeyi doğrudan yazan set_balance eşitliği bozduğu için bu bölüm onu
-- kullanan testlerden öncedir.

select tests.login(pg_temp.person('admin'));

select is(
  public.admin_adjust_balance(
    pg_temp.person('selin'), 100, 'Ekleme', gen_random_uuid()
  ),
  100, '[FR-025] Artı yönlü düzeltme güncel bakiyeyi döner'
);

select is(
  public.admin_adjust_balance(
    pg_temp.person('selin'), -15, 'Çıkarma', gen_random_uuid()
  ),
  85, '[FR-025] Eksi yönlü düzeltme güncel bakiyeyi döner'
);

select tests.logout();

select results_eq($$
  select
    now_.circulating - before.circulating, now_.held - before.held,
    now_.minted - before.minted, now_.burned - before.burned
  from private.credit_totals() as now_ cross join totals_before as before
$$, $$
  values (135::bigint, 0::bigint, 150::bigint, 15::bigint)
$$, '[FR-024] Bonus ve artı düzeltme üretilen, eksi düzeltme yakılan krediye girer');

select ok(
  (select circulating + held = minted - burned from private.credit_totals()),
  '[FR-024] Bonus ve iki yönlü düzeltmeden sonra eşitlik sağlanır'
);

-- Elif iki yardım alır: biri tamamlanır ve 3 kredisi yakılır, biri emanettedir.
create temporary table help as
select
  tests.create_listing(pg_temp.person('selin'), 'offer', 20, 5) as listing_id,
  gen_random_uuid() as completed_id,
  gen_random_uuid() as accepted_id;

insert into public.bookings (
  id, listing_id, applicant_id, buyer_id, seller_id, price_snapshot,
  fee_percent_snapshot, status
)
select
  booking.id, help.listing_id, pg_temp.person('elif'), pg_temp.person('elif'),
  pg_temp.person('selin'), 20, 15, booking.status::public.booking_status
from help
cross join lateral (
  values (help.completed_id, 'completed'), (help.accepted_id, 'accepted')
) as booking (id, status);

insert into public.escrows (booking_id, amount, status, fee_amount)
select completed_id, 20, 'released'::public.escrow_status, 3 from help
union all
select accepted_id, 20, 'held', null from help;

do $$
begin
  perform pg_temp.move('elif', -20, 'escrow_hold');
  perform pg_temp.move('elif', -20, 'escrow_hold');
  perform pg_temp.move('selin', 17, 'escrow_release');
end;
$$;

select results_eq($$
  select
    now_.circulating - before.circulating, now_.held - before.held,
    now_.minted - before.minted, now_.burned - before.burned
  from private.credit_totals() as now_ cross join totals_before as before
$$, $$
  values (112::bigint, 20::bigint, 150::bigint, 18::bigint)
$$, '[FR-024] Tutulan emanet ayrı sayılır, kesinti yakılan krediye girer');

select ok(
  (select circulating + held = minted - burned from private.credit_totals()),
  '[FR-024] Emanet ve kesintiyle de eşitlik sağlanır'
);


-- ---------------------------------------------------------------------------
-- Bakiye hareketi
-- ---------------------------------------------------------------------------

select tests.set_balance(pg_temp.person('kerem'), 10);

create temporary table moved as
select
  gen_random_uuid() as booking_id,
  null::uuid as ledger_id;

update moved set ledger_id = private.wallet_move(
  pg_temp.person('kerem'), 5, 'escrow_refund', 'booking', booking_id, null
);

select results_eq($$
  select id, amount, balance_after, type::text, ref_type, ref_id, note
  from public.point_ledger where user_id = pg_temp.person('kerem')
$$, $$
  select ledger_id, 5, 15, 'escrow_refund', 'booking', booking_id, null::text from moved
$$, '[FR-021 AC1] Hareket tam bir satır yazar ve satırın kimliğini döner');

select is(pg_temp.balance('kerem'), 15, '[FR-021] Bakiye satırdaki son bakiyedir');

update state_before set state = pg_temp.credit_state();

select is(pg_temp.move('kerem', 0), null, '[FR-023] Tutar 0 ise null döner');

select is(
  pg_temp.credit_state(), (select state from state_before),
  '[FR-023] Tutar 0 ise bakiye ve defter değişmez'
);

select pg_temp.rejected(
  $$select pg_temp.move('kerem', -16)$$, 'insufficient_balance',
  '[FR-020 AC1] Bakiyeyi eksiye düşüren işlem reddedilir'
);

select lives_ok(
  $$select pg_temp.move('kerem', -15)$$, '[FR-020] Bakiye tam 0''a inebilir'
);

select pg_temp.rejected(
  $$select pg_temp.move('kerem', -1)$$, 'insufficient_balance',
  '[FR-020] Sıfır bakiyeden 1 kredi çıkmaz'
);

select tests.set_balance(pg_temp.person('kerem'), 2147483646);

select lives_ok(
  $$select pg_temp.move('kerem', 1)$$, '[FR-020] Bakiye üst sınıra çıkabilir'
);

select is(pg_temp.balance('kerem'), 2147483647, '[FR-020] Üst sınır 2.147.483.647''dir');

select pg_temp.rejected(
  $$select pg_temp.move('kerem', 1)$$, 'credit_limit_exceeded',
  '[FR-020] Üst sınırı 1 aşan işlem reddedilir'
);

select pg_temp.rejected(
  $$select pg_temp.move('kerem', 2147483647)$$, 'credit_limit_exceeded',
  '[FR-020] int toplamını taşıran işlem reddedilir'
);


-- ---------------------------------------------------------------------------
-- Admin düzeltmesi
-- ---------------------------------------------------------------------------

select tests.set_balance(pg_temp.person('elif'), 50);
select tests.set_balance(pg_temp.person('selin'), 10);

create function pg_temp.adjust(
  p_amount integer,
  p_note text default 'Test düzeltmesi',
  p_request_id uuid default '00000000-0000-4000-8000-000000000009',
  p_name text default 'elif'
)
returns integer
language sql
as $$
  select public.admin_adjust_balance(
    pg_temp.person(p_name), p_amount, p_note, p_request_id
  );
$$;

select tests.login(pg_temp.person('admin'));

select is(
  pg_temp.adjust(5, '  Test düzeltmesi '), 55,
  '[T9] Admin gerekçe yazarak kredi düzeltir'
);

select results_eq($$
  select user_id, amount, balance_after, type::text, ref_type, note
  from public.point_ledger
  where ref_id = '00000000-0000-4000-8000-000000000009'
$$, $$
  select pg_temp.person('elif'), 5, 55, 'admin_adjust', 'admin_adjust', 'Test düzeltmesi'
$$, '[T9] Defterde işlem anahtarını ve kırpılmış gerekçeyi taşıyan tek satır vardır');

update state_before set state = pg_temp.credit_state();

select is(
  pg_temp.adjust(25, 'İkinci', '00000000-0000-4000-8000-000000000025'), 80,
  '[FR-025 AC4] 25 kredilik düzeltme bakiyeyi 25 artırır'
);

update state_before set state = pg_temp.credit_state();

select is(
  pg_temp.adjust(25, ' İkinci  ', '00000000-0000-4000-8000-000000000025'), 80,
  '[FR-025 AC4] Aynı düzeltme yeniden gönderilince güncel bakiye döner'
);

select is(
  pg_temp.credit_state(), (select state from state_before),
  '[FR-025 AC4] Aynı düzeltme ikinci kez uygulanmaz'
);

select pg_temp.rejected(
  $$select pg_temp.adjust(26, 'İkinci', '00000000-0000-4000-8000-000000000025')$$,
  'state_changed', '[FR-025 AC5] Aynı anahtar başka tutarla reddedilir'
);

select pg_temp.rejected(
  $$select pg_temp.adjust(25, 'Başka', '00000000-0000-4000-8000-000000000025')$$,
  'state_changed', '[FR-025 AC5] Aynı anahtar başka gerekçeyle reddedilir'
);

select pg_temp.rejected(
  $$select pg_temp.adjust(25, 'İkinci', '00000000-0000-4000-8000-000000000025', 'selin')$$,
  'state_changed', '[FR-025 AC5] Aynı anahtar başka kullanıcıyla reddedilir'
);

select pg_temp.rejected(
  $$select pg_temp.adjust(-15, 'Çıkarma', gen_random_uuid(), 'selin')$$,
  'insufficient_balance', '[FR-025 AC2] Bakiyesi 10 olan kullanıcıdan 15 kredi çıkmaz'
);

select pg_temp.rejected(
  format('select pg_temp.adjust(%s, %L, %L)', amount, note, request_id),
  'invalid_input', '[FR-025 AC1] ' || name
)
from (values
  ('Gerekçesiz düzeltme reddedilir', '5', null, gen_random_uuid()),
  ('Yalnız boşluktan oluşan gerekçe reddedilir', '5', '   ', gen_random_uuid()),
  ('200 karakterden uzun gerekçe reddedilir', '5', repeat('a', 201), gen_random_uuid()),
  ('Tutarı 0 olan düzeltme reddedilir', '0', 'Test', gen_random_uuid()),
  ('Tutarı boş olan düzeltme reddedilir', 'null', 'Test', gen_random_uuid()),
  ('İşlem anahtarı olmayan düzeltme reddedilir', '5', 'Test', null)
) as wrong (name, amount, note, request_id);

select lives_ok(
  format('select pg_temp.adjust(1, %L, gen_random_uuid())', ' ' || repeat('İ', 200) || ' '),
  '[FR-025] Kırpılınca 200 karakter olan gerekçe kabul edilir'
);

select pg_temp.rejected(
  $$select public.admin_adjust_balance(null, 5, 'Test', gen_random_uuid())$$,
  'invalid_input', '[FR-025] Hedefi boş düzeltme reddedilir'
);

select pg_temp.rejected(
  $$select public.admin_adjust_balance(gen_random_uuid(), 5, 'Test', gen_random_uuid())$$,
  'invalid_input', '[FR-025] Var olmayan kullanıcının düzeltmesi reddedilir'
);


-- ---------------------------------------------------------------------------
-- Düzeltmenin durumu
-- ---------------------------------------------------------------------------

select is(
  public.get_admin_adjustment_status(
    '00000000-0000-4000-8000-000000000025', pg_temp.person('elif')
  ),
  '{"applied": true, "balance": 81}',
  '[FR-025] Uygulanan düzeltmede hedefin güncel bakiyesi döner'
);

select is(
  public.get_admin_adjustment_status(gen_random_uuid(), pg_temp.person('elif')),
  '{"applied": false, "balance": null}',
  '[FR-025] Defterde olmayan anahtar uygulanmamış döner'
);

select throws_ok(
  $$select public.get_admin_adjustment_status(
    '00000000-0000-4000-8000-000000000025', pg_temp.person('selin')
  )$$,
  'P0001', 'state_changed', '[FR-025] Başka hedefin anahtarı reddedilir'
);

select throws_ok(
  $$select public.get_admin_adjustment_status(null, pg_temp.person('elif'))$$,
  'P0001', 'invalid_input', '[FR-025] Durum sorgusu boş anahtarı reddeder'
);

select throws_ok(
  $$select public.get_admin_adjustment_status(gen_random_uuid(), null)$$,
  'P0001', 'invalid_input', '[FR-025] Durum sorgusu boş hedefi reddeder'
);


-- ---------------------------------------------------------------------------
-- Ekonomi ayarları
-- ---------------------------------------------------------------------------

update state_before set state = pg_temp.credit_state();

select lives_ok(
  $$select public.update_economy_setting('game_reward', 3)$$,
  '[FR-023] Admin ayarı değiştirir'
);

select results_eq($$
  select key, value, updated_by, updated_at from public.economy_settings
  where updated_by is not null
$$, $$
  select 'game_reward', 3, auth.uid(), now()
$$, '[FR-023] Yalnız o ayar değişir; değiştiren ve zamanı yazılır');

select throws_ok(
  format('select public.update_economy_setting(%L, %s)', key, value),
  'P0001', 'invalid_input', name
)
from (values
  ('platform_fee_percent', '51', '[FR-023 AC2] Kesinti oranı 51 olamaz'),
  ('platform_fee_percent', '-1', '[FR-023 AC2] Kesinti oranı −1 olamaz'),
  ('platform_fee_percent', 'null', '[FR-023] Ayarın değeri boş olamaz'),
  ('new_setting', '1', '[FR-023] Olmayan ayar değiştirilemez')
) as wrong (key, value, name);

select tests.logout();

select is(
  private.setting('game_reward'), 3,
  '[FR-023] Sonraki işlemler yeni değeri okur'
);

select is(
  pg_temp.credit_state(), (select state from state_before),
  '[FR-023] Ayar değişince mevcut defter satırları değişmez'
);

update public.economy_settings set value = 0 where key = 'signup_bonus';

select tests.login(pg_temp.person('selin'));

select is(public.claim_signup_bonus(), 0, '[FR-023] Bonus ayarı 0 ise 0 döner');

select tests.logout();

select results_eq($$
  select
    profile.signup_bonus_given,
    exists (
      select 1 from public.point_ledger as entry
      where entry.user_id = profile.id and entry.type = 'signup_bonus'
    )
  from public.profiles as profile where profile.id = pg_temp.person('selin')
$$, $$
  values (true, false)
$$, '[FR-023] Bonus ayarı 0 ise verildi sayılır ama deftere satır yazılmaz');


-- ---------------------------------------------------------------------------
-- Yetkiler
-- ---------------------------------------------------------------------------

select tests.login(pg_temp.person('mod'));

-- Yanlış parametreyle de `forbidden` döner: yetki her şeyden önce denetlenir.
select throws_ok(sql, 'P0001', 'forbidden', name)
from (values
  ($$select public.admin_adjust_balance(null, 0, null, null)$$,
    '[SEC-014] Moderatör kredi düzeltemez'),
  ($$select public.get_admin_adjustment_status(null, null)$$,
    '[SEC-014] Moderatör düzeltmenin durumunu soramaz'),
  ($$select public.update_economy_setting('game_reward', 99)$$,
    '[T8] Moderatör ekonomi ayarı değiştiremez')
) as call (sql, name);

select is(
  (select count(*) from public.economy_settings), 7::bigint,
  '[SEC-025] Moderatör ekonomi ayarlarını okur'
);

select tests.login(pg_temp.person('elif'));

select throws_ok(sql, 'P0001', 'forbidden', name)
from (values
  ($$select public.admin_adjust_balance(auth.uid(), 5, 'Test', gen_random_uuid())$$,
    '[SEC-014] Öğrenci kredi düzeltemez'),
  ($$select public.update_economy_setting('game_reward', 5)$$,
    '[FR-023 AC3] Öğrenci ekonomi ayarı değiştiremez')
) as call (sql, name);

select throws_ok(
  'update public.wallets set balance = 51 where user_id = auth.uid()', '42501', null,
  '[FR-022 AC1, T3] Öğrenci kendi bakiyesini doğrudan güncelleyemez'
);

select is_empty(
  $$select balance from public.wallets where user_id = pg_temp.person('selin')$$,
  '[T12] Öğrenci başkasının bakiyesini okuyamaz'
);

select tests.login(pg_temp.person('admin'));

select throws_ok(
  $$delete from public.point_ledger where user_id = pg_temp.person('elif')$$, '42501', null,
  '[T10] Admin defter satırını silemez'
);

select tests.logout();

select is_empty($$
  select role_name, privilege
  from unnest(array['anon', 'authenticated', 'service_role']) as role_name
  cross join unnest(array['update', 'delete', 'truncate']) as privilege
  where has_table_privilege(role_name, 'public.point_ledger', privilege)
$$, '[FR-021 AC2] Hiçbir rol defter satırını güncelleyemez ve silemez');

create temporary table functions (signature text, client boolean, volatility "char");

insert into functions values
  ('private.setting(text)', false, 's'),
  ('private.wallet_move(uuid, integer, public.ledger_type, text, uuid, text)', false, 'v'),
  ('private.credit_totals()', false, 's'),
  ('public.claim_signup_bonus()', true, 'v'),
  ('public.admin_adjust_balance(uuid, integer, text, uuid)', true, 'v'),
  ('public.get_admin_adjustment_status(uuid, uuid)', true, 's'),
  ('public.update_economy_setting(text, integer)', true, 'v');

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
$$, '[FR-022] İstemci fonksiyonları yalnız oturumlu istemciye açıktır, iç fonksiyonlar hiç kimseye');

select * from finish();

rollback;
