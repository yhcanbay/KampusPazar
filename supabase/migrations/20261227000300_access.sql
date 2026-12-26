-- KampüsMentör: yetki kuralları ve askı kontrolü.
--
-- Hangi rolün hangi sütuna yazabileceğini tablo izinleri, hangi satırı
-- görebileceğini ya da yazabileceğini RLS politikaları belirler. İstemcide
-- düğme gizlemek güvenlik sayılmaz.


-- ---------------------------------------------------------------------------
-- Yardımcı fonksiyonlar
-- ---------------------------------------------------------------------------

-- Politikalar başka tabloya yalnız bu fonksiyonlarla bakar. Fonksiyonlar tablo
-- sahibinin yetkisiyle çalıştığı için okudukları tablonun RLS'sine takılmaz.
-- `private` şeması istemciye kapalıdır; politikadaki çağrı şema izni istemez.

create function private.is_active(p_user uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles
    where id = p_user and status = 'active'
  );
$$;

create function private.has_role(p_code text, p_user uuid default auth.uid())
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.user_roles as user_role
    join public.roles as role on role.id = user_role.role_id
    where user_role.user_id = p_user and role.code = p_code
  );
$$;

create function private.is_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select private.has_role('moderator') or private.has_role('admin');
$$;

create function private.is_blocked_between(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.blocks
    where (blocker_id = p_a and blocked_id = p_b)
      or (blocker_id = p_b and blocked_id = p_a)
  );
$$;

create function private.is_party_to_listing(p_listing_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.bookings
    where listing_id = p_listing_id
      and (select auth.uid()) in (buyer_id, seller_id)
  );
$$;

-- `bookings` okuma kuralının aynısı; emanetin görünürlüğü buna bağlıdır.
create function private.can_see_booking(p_booking_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.bookings
    where id = p_booking_id
      and (
        (select auth.uid()) in (buyer_id, seller_id)
        or (status = 'disputed' and private.is_staff())
      )
  );
$$;

create function private.is_participant(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.conversations
    where id = p_conversation_id
      and (select auth.uid()) in (user_a_id, user_b_id)
  );
$$;

create function private.is_conversation_closed(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.conversations
    where id = p_conversation_id
      and private.is_blocked_between(user_a_id, user_b_id)
  );
$$;

-- Şikâyet edilen içeriğin sahibi. Kayıt yoksa ya da sistem mesajıysa null.
create function private.report_subject(p_type public.report_target, p_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select case p_type
    when 'user' then (select id from public.profiles where id = p_id)
    when 'listing' then (select owner_id from public.listings where id = p_id)
    when 'message' then (select sender_id from public.messages where id = p_id)
    when 'review' then (select reviewer_id from public.reviews where id = p_id)
  end;
$$;

-- `listings` okuma kuralının aynısı; ilan kimliğiyle çalışan fonksiyonlar için.
-- Oturumsuz çağrı hiçbir ilanı görmez.
create function private.can_see_listing(p_listing_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.listings
    where id = p_listing_id
      and (
        private.is_staff()
        or owner_id = (select auth.uid())
        or private.is_party_to_listing(id)
        or (
          status = 'active'
          and (select auth.uid()) is not null
          and private.is_active(owner_id)
          and not private.is_blocked_between(owner_id, (select auth.uid()))
        )
      )
  );
$$;

-- Türkiye'de bugün. İstemci rolleri private.clock_now() fonksiyonunu
-- çalıştıramadığı için politika günü buradan alır.
create function private.turkey_today()
returns date
language sql
stable
security definer
set search_path = ''
as $$
  select (private.clock_now() at time zone 'Europe/Istanbul')::date;
$$;

-- lower() Türkçedeki I/ı ve İ/i çiftlerini bilmez; ikisi önce çevrilir.
create function private.tr_lower(p_text text)
returns text
language sql
immutable
security definer
set search_path = ''
as $$
  select lower(translate(p_text, 'İI', 'iı'));
$$;

revoke execute on function
  private.is_active(uuid),
  private.has_role(text, uuid),
  private.is_staff(),
  private.is_blocked_between(uuid, uuid),
  private.is_party_to_listing(uuid),
  private.can_see_booking(uuid),
  private.is_participant(uuid),
  private.is_conversation_closed(uuid),
  private.report_subject(public.report_target, uuid),
  private.can_see_listing(uuid),
  private.turkey_today(),
  private.tr_lower(text)
from public, anon, authenticated;

grant execute on function
  private.is_active(uuid),
  private.has_role(text, uuid),
  private.is_staff(),
  private.is_blocked_between(uuid, uuid),
  private.is_party_to_listing(uuid),
  private.can_see_booking(uuid),
  private.is_participant(uuid),
  private.is_conversation_closed(uuid),
  private.report_subject(public.report_target, uuid),
  private.can_see_listing(uuid),
  private.turkey_today(),
  private.tr_lower(text)
to anon, authenticated;


-- ---------------------------------------------------------------------------
-- Tablo izinleri
-- ---------------------------------------------------------------------------

-- Supabase yeni tablolarda istemci rollerine bütün izinleri verebilir. Hepsi
-- geri alınır; okuma herkese açılır, satırları politikalar süzer.
revoke all on all tables in schema public from anon, authenticated;

grant select on all tables in schema public to anon, authenticated;

-- service_role RLS'i atlar; izinleri Supabase'in varsayılanına bırakılmaz.
-- Bakiye, defter ve emaneti yalnız okur.
grant select, insert, update, delete on all tables in schema public to service_role;

revoke insert, update, delete, truncate
  on public.wallets, public.point_ledger, public.escrows
  from public, anon, authenticated, service_role;

grant update (full_name, department_id, class_year, bio, avatar_url)
  on public.profiles to authenticated;

grant insert (
    id, owner_id, type, category_id, title, description, price, capacity,
    delivery_mode, location_text
  ),
  update (
    category_id, title, description, price, capacity, delivery_mode,
    location_text
  )
  on public.listings to authenticated;

grant insert (booking_id, reviewer_id, reviewee_id, rating, comment)
  on public.reviews to authenticated;

grant insert (id, conversation_id, sender_id, kind, body)
  on public.messages to authenticated;

grant update (read_at) on public.notifications to authenticated;

grant insert (reporter_id, target_type, target_id, reason, details)
  on public.reports to authenticated;

grant insert, delete on public.blocks to authenticated;

grant insert, delete on public.favorites to authenticated;


-- ---------------------------------------------------------------------------
-- Ortak listeler
-- ---------------------------------------------------------------------------

-- Kayıt formu bu iki listeyi oturum açılmadan okur.
create policy universities_select_all on public.universities
  for select to anon, authenticated
  using (true);

create policy departments_select_all on public.departments
  for select to anon, authenticated
  using (true);

create policy categories_select_authenticated on public.categories
  for select to authenticated
  using (true);

create policy games_select_authenticated on public.games
  for select to authenticated
  using (true);

create policy roles_select_authenticated on public.roles
  for select to authenticated
  using (true);

create policy economy_settings_select_authenticated on public.economy_settings
  for select to authenticated
  using (true);


-- ---------------------------------------------------------------------------
-- Profiller ve roller
-- ---------------------------------------------------------------------------

create policy profiles_select_authenticated on public.profiles
  for select to authenticated
  using (true);

create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

create policy user_roles_select_own_or_staff on public.user_roles
  for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_staff()));


-- ---------------------------------------------------------------------------
-- Bakiye ve kredi defteri
-- ---------------------------------------------------------------------------

create policy wallets_select_own_or_admin on public.wallets
  for select to authenticated
  using (user_id = (select auth.uid()) or (select private.has_role('admin')));

create policy point_ledger_select_own_or_admin on public.point_ledger
  for select to authenticated
  using (user_id = (select auth.uid()) or (select private.has_role('admin')));


-- ---------------------------------------------------------------------------
-- İlanlar
-- ---------------------------------------------------------------------------

create policy listings_select_visible on public.listings
  for select to authenticated
  using (
    (select private.is_staff())
    or owner_id = (select auth.uid())
    or private.is_party_to_listing(id)
    or (
      status = 'active'
      and private.is_active(owner_id)
      and not private.is_blocked_between(owner_id, (select auth.uid()))
    )
  );

create policy listings_insert_own on public.listings
  for insert to authenticated
  with check (owner_id = (select auth.uid()));

create policy listings_update_own on public.listings
  for update to authenticated
  using (owner_id = (select auth.uid()) and status <> 'removed')
  with check (owner_id = (select auth.uid()) and status <> 'removed');


-- ---------------------------------------------------------------------------
-- Rezervasyonlar, emanetler ve değerlendirmeler
-- ---------------------------------------------------------------------------

create policy bookings_select_party_or_disputed on public.bookings
  for select to authenticated
  using (
    (select auth.uid()) in (buyer_id, seller_id)
    or (status = 'disputed' and (select private.is_staff()))
  );

create policy escrows_select_visible_booking on public.escrows
  for select to authenticated
  using (private.can_see_booking(booking_id));

-- Yazan, kaldırılmış değerlendirmesini de okur; böylece rezervasyon ekranında
-- "Değerlendir" seçeneği yeniden çıkmaz.
create policy reviews_select_kept_or_own on public.reviews
  for select to authenticated
  using (removed_at is null or reviewer_id = (select auth.uid()));

-- Rezervasyonun tarafı kendi rezervasyonunu zaten okuyabildiği için alt sorgu
-- `bookings` politikasına takılmaz.
create policy reviews_insert_completed_party on public.reviews
  for insert to authenticated
  with check (
    reviewer_id = (select auth.uid())
    and exists (
      select 1
      from public.bookings as booking
      where booking.id = booking_id
        and booking.status = 'completed'
        and (
          (booking.buyer_id = reviewer_id and booking.seller_id = reviewee_id)
          or (booking.seller_id = reviewer_id and booking.buyer_id = reviewee_id)
        )
    )
  );


-- ---------------------------------------------------------------------------
-- Oyunlar
-- ---------------------------------------------------------------------------

-- Yarının bulmacası bir gün önceden çekilir; günü gelmeden görünmez.
create policy daily_puzzles_select_published on public.daily_puzzles
  for select to authenticated
  using (puzzle_date <= (select private.turkey_today()));

create policy game_plays_select_own on public.game_plays
  for select to authenticated
  using (user_id = (select auth.uid()));


-- ---------------------------------------------------------------------------
-- Sohbet
-- ---------------------------------------------------------------------------

create policy conversations_select_participant on public.conversations
  for select to authenticated
  using ((select auth.uid()) in (user_a_id, user_b_id));

-- Canlı mesajlar check_request() denetiminden geçmez; askı burada da denetlenir.
create policy messages_select_participant on public.messages
  for select to authenticated
  using (
    (select private.is_active())
    and private.is_participant(conversation_id)
  );

create policy messages_insert_participant on public.messages
  for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and kind = 'text'
    and (select private.is_active())
    and private.is_participant(conversation_id)
    and not private.is_conversation_closed(conversation_id)
  );


-- ---------------------------------------------------------------------------
-- Bildirimler
-- ---------------------------------------------------------------------------

create policy notifications_select_own on public.notifications
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy notifications_update_own on public.notifications
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));


-- ---------------------------------------------------------------------------
-- Şikâyetler, engellemeler ve favoriler
-- ---------------------------------------------------------------------------

-- Moderatör ve admin kendisi hakkındaki şikâyeti göremez; şikâyeti yazan
-- öğrenci de yazdığını geri okuyamaz.
create policy reports_select_staff on public.reports
  for select to authenticated
  using (
    (select private.is_staff())
    and private.report_subject(target_type, target_id)
      is distinct from (select auth.uid())
  );

-- Mesajı yalnız sohbetin katılımcısı okuyabilir; bu yüzden alt sorgu başka
-- sohbetin mesajında boş kalır ve ekleme reddedilir.
create policy reports_insert_own on public.reports
  for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and private.report_subject(target_type, target_id) is not null
    and (
      target_type <> 'message'
      or private.is_participant((
        select message.conversation_id
        from public.messages as message
        where message.id = target_id
      ))
    )
  );

create policy blocks_select_own on public.blocks
  for select to authenticated
  using (blocker_id = (select auth.uid()));

create policy blocks_insert_own on public.blocks
  for insert to authenticated
  with check (blocker_id = (select auth.uid()));

create policy blocks_delete_own on public.blocks
  for delete to authenticated
  using (blocker_id = (select auth.uid()));

create policy favorites_select_own on public.favorites
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy favorites_insert_own on public.favorites
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy favorites_delete_own on public.favorites
  for delete to authenticated
  using (user_id = (select auth.uid()));


-- ---------------------------------------------------------------------------
-- Askı kontrolü
-- ---------------------------------------------------------------------------

-- Her tablo sorgusundan ve fonksiyon çağrısından önce çalışır. Oturumsuz istekte
-- ve service_role isteğinde auth.uid() boştur; ikisi de geçer.
create function public.check_request()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1
    from public.profiles
    where id = (select auth.uid()) and status = 'suspended'
  ) then
    raise exception 'account_suspended';
  end if;
end;
$$;

revoke execute on function public.check_request() from public, anon, authenticated;
grant execute on function public.check_request() to anon, authenticated, service_role;

alter role authenticator set pgrst.db_pre_request = 'public.check_request';
notify pgrst, 'reload config';

-- Uygulama oturumun hâlâ geçerli olup olmadığını bununla sorar.
create function public.check_session()
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_status public.account_status;
begin
  select status into v_status
  from public.profiles
  where id = (select auth.uid());

  if v_status is null then
    raise exception 'forbidden';
  end if;

  if v_status = 'suspended' then
    raise exception 'account_suspended';
  end if;

  return true;
end;
$$;

revoke execute on function public.check_session()
  from public, anon, authenticated, service_role;
grant execute on function public.check_session() to authenticated;
