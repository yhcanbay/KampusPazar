-- KampüsMentör: rezervasyon ve emanet.
--
-- Bir geçişin bütün sonuçları (durum, bakiye, emanet, defter, sohbet mesajı,
-- bildirim) aynı fonksiyonda ve tek işlemdedir; biri başarısız olursa hiçbiri
-- yazılmaz.
--
-- Kilit sırası her yerde aynıdır: ilan, rezervasyon, cüzdan. Yetki ve durum,
-- satır kilitlendikten sonra denetlenir.

create extension if not exists pg_cron with schema pg_catalog;


-- ---------------------------------------------------------------------------
-- Emanet
-- ---------------------------------------------------------------------------

create function private.hold_escrow(p_booking_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into strict v_booking
  from public.bookings
  where id = p_booking_id;

  -- Fiyat en çok 2.147.483.647'dir; eksi işaretlisi de int aralığındadır.
  perform private.wallet_move(
    v_booking.buyer_id, (-(v_booking.price_snapshot::bigint))::integer,
    'escrow_hold', 'booking', p_booking_id, null
  );

  insert into public.escrows (booking_id, amount)
  values (p_booking_id, v_booking.price_snapshot);
end;
$$;

comment on function private.hold_escrow(uuid) is
  'Rezervasyonun fiyatını alıcının bakiyesinden düşer ve emanete alır.';

create function private.refund_escrow(p_booking_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_amount integer;
begin
  update public.escrows
  set status = 'refunded'
  where booking_id = p_booking_id and status = 'held'
  returning amount into v_amount;

  if not found then
    return false;
  end if;

  perform private.wallet_move(
    (select buyer_id from public.bookings where id = p_booking_id),
    v_amount, 'escrow_refund', 'booking', p_booking_id, null
  );

  return true;
end;
$$;

comment on function private.refund_escrow(uuid) is
  'Emanetteki kredinin tamamını alıcıya döner. Emanet yoksa hiçbir şey yazmaz ve false döner.';

create function private.release_escrow(p_booking_id uuid)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_fee bigint;
  v_net integer;
begin
  select * into strict v_booking
  from public.bookings
  where id = p_booking_id;

  -- Tam sayı bölmesi aşağı yuvarlar.
  v_fee := (
    v_booking.price_snapshot::bigint * v_booking.fee_percent_snapshot::bigint
  ) / 100;
  v_net := (v_booking.price_snapshot::bigint - v_fee)::integer;

  update public.escrows
  set status = 'released', fee_amount = v_fee::integer
  where booking_id = p_booking_id and status = 'held';

  if not found then
    raise exception 'state_changed';
  end if;

  perform private.wallet_move(
    v_booking.seller_id, v_net, 'escrow_release', 'booking', p_booking_id, null
  );

  return v_net;
end;
$$;

comment on function private.release_escrow(uuid) is
  'Emanetteki krediyi kesintiyle satıcıya aktarır; satıcıya geçen tutarı döner.';


-- ---------------------------------------------------------------------------
-- Sohbet mesajı ve bildirim
-- ---------------------------------------------------------------------------

create function private.post_booking_message(p_booking_id uuid, p_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_a uuid;
  v_user_b uuid;
begin
  -- İki kişinin tek sohbeti olsun diye küçük kimlik hep A'dır.
  select least(buyer_id, seller_id), greatest(buyer_id, seller_id)
  into strict v_user_a, v_user_b
  from public.bookings
  where id = p_booking_id;

  insert into public.conversations (user_a_id, user_b_id)
  values (v_user_a, v_user_b)
  on conflict (user_a_id, user_b_id) do nothing;

  insert into public.messages (conversation_id, kind, body, booking_id)
  select id, 'system', p_text, p_booking_id
  from public.conversations
  where user_a_id = v_user_a and user_b_id = v_user_b;
end;
$$;

comment on function private.post_booking_message(uuid, text) is
  'Tarafların sohbetine, rezervasyona bağlı bir sistem mesajı ekler; sohbet yoksa açar.';

create function private.notify(p_user uuid, p_type text, p_payload jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications (user_id, type, payload)
  values (p_user, p_type, p_payload);
$$;

comment on function private.notify(uuid, text, jsonb) is
  'Kullanıcıya bir uygulama içi bildirim yazar.';


-- ---------------------------------------------------------------------------
-- Ortak adımlar
-- ---------------------------------------------------------------------------

-- Kapasiteyi dolduran işler. İtirazlı iş yer tutmaz.
create function private.active_booking_count(p_listing_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
  from public.bookings
  where listing_id = p_listing_id and status in ('accepted', 'delivered');
$$;

comment on function private.active_booking_count(uuid) is
  'İlanın kabul edilmiş ve teslim edilmiş rezervasyonlarının sayısı.';

-- Çağıran, ilan satırını kilitlemiş olmalıdır.
create function private.reject_pending(p_listing_id uuid, p_except uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking record;
begin
  -- Cüzdanlar hep kullanıcı kimliği sırasıyla kilitlenir; aynı kişilerin
  -- başvurduğu iki ilan aynı anda kapatılınca işlemler birbirini kilitlemez.
  for v_booking in
    select id, applicant_id
    from public.bookings
    where listing_id = p_listing_id
      and status = 'requested'
      and id is distinct from p_except
    order by applicant_id
    for update
  loop
    update public.bookings
    set status = 'rejected', status_changed_at = private.clock_now()
    where id = v_booking.id;

    perform private.refund_escrow(v_booking.id);
    perform private.post_booking_message(v_booking.id, 'Başvuru reddedildi.');
    perform private.notify(
      v_booking.applicant_id, 'booking_rejected',
      jsonb_build_object('booking_id', v_booking.id)
    );
  end loop;
end;
$$;

comment on function private.reject_pending(uuid, uuid) is
  'İlanın bekleyen başvurularını, verilen biri dışında, reddeder ve kredilerini iade eder.';

-- Çağıran, rezervasyon satırını kilitlemiş ve durumunu denetlemiş olmalıdır.
create function private.complete_booking(p_booking_id uuid, p_message text)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_net integer;
begin
  update public.bookings
  set
    status = 'completed',
    status_changed_at = private.clock_now(),
    completed_at = private.clock_now()
  where id = p_booking_id;

  v_net := private.release_escrow(p_booking_id);
  perform private.post_booking_message(p_booking_id, p_message);

  return v_net;
end;
$$;

comment on function private.complete_booking(uuid, text) is
  'Rezervasyonu tamamlar ve krediyi aktarır; satıcıya geçen tutarı döner.';


-- ---------------------------------------------------------------------------
-- Başvuru, kabul ve ret
-- ---------------------------------------------------------------------------

create function public.apply_booking(
  p_listing_id uuid,
  p_price integer,
  p_note text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_note text := nullif(btrim(p_note, ' '), '');
  v_listing public.listings;
  v_booking_id uuid;
begin
  select * into v_listing
  from public.listings
  where id = p_listing_id
  for update;

  -- Engelleme, ilanın durumu değişmiş gibi görünür; kimin engellediği söylenmez.
  if not found
    or v_listing.status <> 'active'
    or not private.is_active(v_listing.owner_id)
    or private.is_blocked_between(v_listing.owner_id, v_user)
  then
    raise exception 'state_changed';
  end if;

  if v_listing.owner_id = v_user then
    raise exception 'forbidden';
  end if;

  if char_length(v_note) > 500 then
    raise exception 'invalid_input';
  end if;

  if exists (
    select 1
    from public.bookings
    where listing_id = p_listing_id
      and applicant_id = v_user
      and status in ('requested', 'accepted', 'delivered', 'disputed')
  ) then
    raise exception 'state_changed';
  end if;

  if p_price is distinct from v_listing.price then
    raise exception 'price_changed';
  end if;

  -- Teklifte başvuran, talepte ilan sahibi öder.
  insert into public.bookings (
    listing_id, applicant_id, buyer_id, seller_id, price_snapshot,
    fee_percent_snapshot, note, status_changed_at
  )
  values (
    p_listing_id,
    v_user,
    case v_listing.type when 'offer' then v_user else v_listing.owner_id end,
    case v_listing.type when 'offer' then v_listing.owner_id else v_user end,
    v_listing.price,
    private.setting('platform_fee_percent'),
    v_note,
    private.clock_now()
  )
  returning id into v_booking_id;

  if v_listing.type = 'offer' then
    perform private.hold_escrow(v_booking_id);
  end if;

  perform private.post_booking_message(
    v_booking_id,
    (select full_name from public.profiles where id = v_user) || ' başvurdu.'
  );
  perform private.notify(
    v_listing.owner_id, 'booking_requested',
    jsonb_build_object('booking_id', v_booking_id)
  );

  return v_booking_id;
end;
$$;

comment on function public.apply_booking(uuid, integer, text) is
  'İlana başvurur; teklif ilanında krediyi emanete alır. Rezervasyonun kimliğini döner.';

create function public.accept_booking(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
  v_booking public.bookings;
begin
  -- Önce ilan kilitlenir; bu yüzden kimliği kilitsiz okunur.
  select * into v_listing
  from public.listings
  where id = (select listing_id from public.bookings where id = p_id)
  for update;

  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  if not found or v_listing.owner_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if v_booking.status <> 'requested' then
    raise exception 'state_changed';
  end if;

  if v_listing.type = 'offer' then
    if private.active_booking_count(v_listing.id) >= v_listing.capacity then
      raise exception 'capacity_full';
    end if;
  else
    perform private.hold_escrow(p_id);
  end if;

  update public.bookings
  set
    status = 'accepted',
    status_changed_at = private.clock_now(),
    accepted_at = private.clock_now()
  where id = p_id;

  perform private.post_booking_message(p_id, 'Başvuru kabul edildi.');
  perform private.notify(
    v_booking.applicant_id, 'booking_accepted',
    jsonb_build_object('booking_id', p_id)
  );

  -- Talep ilanı tek kişiyi arar.
  if v_listing.type = 'request' then
    update public.listings set status = 'closed' where id = v_listing.id;
    perform private.reject_pending(v_listing.id, p_id);
  end if;
end;
$$;

comment on function public.accept_booking(uuid) is
  'İlan sahibi başvuruyu kabul eder; talep ilanında krediyi emanete alır, ilanı kapatır ve öteki başvuruları reddeder.';

create function public.reject_booking(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_owner uuid;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  select owner_id into v_owner
  from public.listings
  where id = v_booking.listing_id;

  if v_owner is null or v_owner is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if v_booking.status <> 'requested' then
    raise exception 'state_changed';
  end if;

  update public.bookings
  set status = 'rejected', status_changed_at = private.clock_now()
  where id = p_id;

  perform private.refund_escrow(p_id);
  perform private.post_booking_message(p_id, 'Başvuru reddedildi.');
  perform private.notify(
    v_booking.applicant_id, 'booking_rejected',
    jsonb_build_object('booking_id', p_id)
  );
end;
$$;

comment on function public.reject_booking(uuid) is
  'İlan sahibi başvuruyu reddeder; emanetteki kredi alıcıya döner.';


-- ---------------------------------------------------------------------------
-- İptal, teslim ve onay
-- ---------------------------------------------------------------------------

create function public.cancel_booking(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_booking public.bookings;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  -- Kayıt ya da oturum yoksa karşılaştırma boştur; o da yetkisizdir.
  if (v_user in (v_booking.applicant_id, v_booking.seller_id)) is not true then
    raise exception 'forbidden';
  end if;

  if v_booking.status = 'requested' and v_user = v_booking.applicant_id then
    update public.bookings
    set
      status = 'cancelled',
      status_changed_at = private.clock_now(),
      cancelled_at = private.clock_now(),
      cancelled_by = v_user
    where id = p_id;

    perform private.refund_escrow(p_id);
    perform private.post_booking_message(p_id, 'Başvuru geri çekildi.');
    perform private.notify(
      (select owner_id from public.listings where id = v_booking.listing_id),
      'booking_withdrawn', jsonb_build_object('booking_id', p_id)
    );
  elsif v_booking.status = 'accepted' and v_user = v_booking.seller_id then
    update public.bookings
    set
      status = 'cancelled',
      status_changed_at = private.clock_now(),
      cancelled_at = private.clock_now(),
      cancelled_by = v_user
    where id = p_id;

    perform private.refund_escrow(p_id);
    perform private.post_booking_message(
      p_id, 'İş iptal edildi. Kredi geri döndü.'
    );
    perform private.notify(
      v_booking.buyer_id, 'booking_cancelled',
      jsonb_build_object('booking_id', p_id)
    );
  else
    raise exception 'state_changed';
  end if;
end;
$$;

comment on function public.cancel_booking(uuid) is
  'Kabulden önce başvuran vazgeçer, kabulden sonra satıcı işi iptal eder; emanetteki kredi alıcıya döner.';

create function public.mark_delivered(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  if not found or v_booking.seller_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if v_booking.status <> 'accepted' then
    raise exception 'state_changed';
  end if;

  update public.bookings
  set
    status = 'delivered',
    status_changed_at = private.clock_now(),
    delivered_at = private.clock_now()
  where id = p_id;

  perform private.post_booking_message(
    p_id,
    (select full_name from public.profiles where id = v_booking.seller_id)
      || ' işi tamamladığını bildirdi.'
  );
  perform private.notify(
    v_booking.buyer_id, 'booking_delivered',
    jsonb_build_object('booking_id', p_id)
  );
end;
$$;

comment on function public.mark_delivered(uuid) is
  'Satıcı işi tamamladığını bildirir; otomatik tamamlama süresi başlar.';

create function public.confirm_received(p_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
  v_net integer;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  if not found or v_booking.buyer_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if v_booking.status <> 'delivered' then
    raise exception 'state_changed';
  end if;

  v_net := private.complete_booking(p_id, 'Yardım onaylandı. Kredi aktarıldı.');

  perform private.notify(
    v_booking.seller_id, 'booking_completed',
    jsonb_build_object('booking_id', p_id, 'amount', v_net)
  );
end;
$$;

comment on function public.confirm_received(uuid) is
  'Alıcı yardımı aldığını onaylar; kredi kesintiyle satıcıya geçer.';


-- ---------------------------------------------------------------------------
-- İtiraz
-- ---------------------------------------------------------------------------

create function public.open_dispute(p_id uuid, p_reason text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_reason text := btrim(p_reason, ' ');
  v_booking public.bookings;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  if not found or v_booking.buyer_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if (char_length(v_reason) between 1 and 500) is not true then
    raise exception 'invalid_input';
  end if;

  if v_booking.status not in ('accepted', 'delivered') then
    raise exception 'state_changed';
  end if;

  update public.bookings
  set
    status = 'disputed',
    status_changed_at = private.clock_now(),
    dispute_reason = v_reason
  where id = p_id;

  perform private.post_booking_message(
    p_id, 'İtiraz açıldı. Moderatör bu sohbeti okuyabilir.'
  );
  perform private.notify(
    v_booking.seller_id, 'dispute_opened',
    jsonb_build_object('booking_id', p_id)
  );
end;
$$;

comment on function public.open_dispute(uuid, text) is
  'Alıcı, nedenini yazarak süren ya da teslim edilmiş işe itiraz eder.';

create function public.resolve_dispute(p_id uuid, p_outcome text, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_note text := btrim(p_note, ' ');
  v_booking public.bookings;
begin
  select * into v_booking
  from public.bookings
  where id = p_id
  for update;

  -- Hiç kimse, admin de olsa, taraf olduğu itirazı çözemez.
  if not found
    or not private.is_staff()
    or v_user in (v_booking.buyer_id, v_booking.seller_id)
  then
    raise exception 'forbidden';
  end if;

  if (
    p_outcome in ('completed', 'refunded')
    and char_length(v_note) between 1 and 500
  ) is not true then
    raise exception 'invalid_input';
  end if;

  if v_booking.status <> 'disputed' then
    raise exception 'state_changed';
  end if;

  if p_outcome = 'completed' then
    perform private.complete_booking(
      p_id, 'Moderatör karar verdi: kredi aktarıldı.'
    );
  else
    update public.bookings
    set status = 'refunded', status_changed_at = private.clock_now()
    where id = p_id;

    perform private.refund_escrow(p_id);
    perform private.post_booking_message(
      p_id, 'Moderatör karar verdi: kredi iade edildi.'
    );
  end if;

  update public.escrows
  set
    resolved_by = v_user,
    resolution_note = v_note,
    resolved_at = private.clock_now()
  where booking_id = p_id;

  perform private.notify(
    v_booking.buyer_id, 'dispute_resolved',
    jsonb_build_object('booking_id', p_id)
  );
  perform private.notify(
    v_booking.seller_id, 'dispute_resolved',
    jsonb_build_object('booking_id', p_id)
  );
end;
$$;

comment on function public.resolve_dispute(uuid, text, text) is
  'Taraf olmayan moderatör ya da admin, gerekçesini yazarak krediyi aktarır ya da iade eder.';


-- ---------------------------------------------------------------------------
-- İlan durumu ve kapasite
-- ---------------------------------------------------------------------------

create function public.set_listing_status(p_listing_id uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_listing public.listings;
begin
  select * into v_listing
  from public.listings
  where id = p_listing_id
  for update;

  if not found or v_listing.owner_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if (p_status in ('active', 'paused', 'closed')) is not true then
    raise exception 'invalid_input';
  end if;

  -- Kaldırılan ilan geri alınamaz; aynı duruma geçiş de yoktur.
  if not (
    case v_listing.status
      when 'active' then p_status in ('paused', 'closed')
      when 'paused' then p_status in ('active', 'closed')
      when 'closed' then p_status = 'active'
      else false
    end
  ) then
    raise exception 'state_changed';
  end if;

  if p_status = 'active'
    and v_listing.type = 'request'
    and private.active_booking_count(p_listing_id) > 0
  then
    raise exception 'state_changed';
  end if;

  update public.listings
  set status = p_status::public.listing_status
  where id = p_listing_id;

  if p_status = 'closed' then
    perform private.reject_pending(p_listing_id, null);
  end if;
end;
$$;

comment on function public.set_listing_status(uuid, text) is
  'İlan sahibi ilanını duraklatır, kapatır ya da yeniden açar; kapatınca bekleyen başvurular reddedilir.';

create function public.get_listing_active_count(p_listing_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.can_see_listing(p_listing_id) then
    raise exception 'forbidden';
  end if;

  return private.active_booking_count(p_listing_id);
end;
$$;

comment on function public.get_listing_active_count(uuid) is
  'İlanın dolu yer sayısı; yalnız ilanı görebilen okur.';

-- Trigger, ilan satırı kilitliyken çalışır; accept_booking da aynı satırı
-- kilitlediği için sayı, kapasite kaydedilene kadar değişmez.
create function private.check_listing_capacity()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.capacity < private.active_booking_count(new.id) then
    raise exception 'capacity_full';
  end if;

  return new;
end;
$$;

comment on function private.check_listing_capacity() is
  'Teklif ilanının yeni kapasitesi süren iş sayısından azsa değişikliği reddeder.';

create trigger listings_check_capacity
  before update of capacity on public.listings
  for each row
  when (
    new.type = 'offer' and new.capacity is distinct from old.capacity
  )
  execute function private.check_listing_capacity();


-- ---------------------------------------------------------------------------
-- Otomatik tamamlama
-- ---------------------------------------------------------------------------

create function private.auto_complete_bookings()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_hours integer := private.setting('auto_complete_hours');
  v_booking record;
  v_net integer;
begin
  -- Cüzdanlar burada da kullanıcı kimliği sırasıyla kilitlenir.
  for v_booking in
    select id, buyer_id, seller_id
    from public.bookings
    where status = 'delivered'
      and delivered_at <= private.clock_now() - make_interval(hours => v_hours)
    order by seller_id, delivered_at
  loop
    -- Her iş kendi alt işlemindedir: hata alan iş ötekileri durdurmaz ve
    -- sonraki çalışmada yeniden denenir.
    begin
      -- O anda başka bir işlemin elindeki rezervasyon beklenmez.
      perform 1
      from public.bookings
      where id = v_booking.id and status = 'delivered'
      for update skip locked;

      if found then
        v_net := private.complete_booking(
          v_booking.id,
          v_hours || ' saat yanıt gelmedi, iş kendiliğinden tamamlandı. '
            || 'Kredi aktarıldı.'
        );
        perform private.notify(
          v_booking.buyer_id, 'booking_auto_completed',
          jsonb_build_object('booking_id', v_booking.id)
        );
        perform private.notify(
          v_booking.seller_id, 'booking_completed',
          jsonb_build_object('booking_id', v_booking.id, 'amount', v_net)
        );
      end if;
    exception
      when others then
        raise warning 'Rezervasyon otomatik tamamlanamadı: % (%)',
          v_booking.id, sqlerrm;
    end;
  end loop;
end;
$$;

comment on function private.auto_complete_bookings() is
  'Teslimden sonra süresi dolan rezervasyonları tamamlar; saatte bir çalışır.';

select cron.schedule(
  'auto-complete-bookings',
  '0 * * * *',
  'select private.auto_complete_bookings()'
);


-- ---------------------------------------------------------------------------
-- Değerlendirmeler
-- ---------------------------------------------------------------------------

create function private.handle_review()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Aynı kişiye aynı anda yazılan iki değerlendirmeden ikincisi burada bekler
  -- ve ilkini de sayar.
  perform 1
  from public.profiles
  where id = new.reviewee_id
  for no key update;

  update public.profiles
  set (rating_avg, rating_count) = (
    select avg(rating), count(*)
    from public.reviews
    where reviewee_id = new.reviewee_id and removed_at is null
  )
  where id = new.reviewee_id;

  if tg_op = 'INSERT' then
    perform private.notify(
      new.reviewee_id, 'review_received',
      jsonb_build_object('review_id', new.id, 'rating', new.rating)
    );
  end if;

  return null;
end;
$$;

comment on function private.handle_review() is
  'Değerlendirilenin puanını yeniden hesaplar; yeni değerlendirmeyi ona bildirir.';

create trigger reviews_handle_review
  after insert or update of removed_at on public.reviews
  for each row
  execute function private.handle_review();


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  private.hold_escrow(uuid),
  private.refund_escrow(uuid),
  private.release_escrow(uuid),
  private.post_booking_message(uuid, text),
  private.notify(uuid, text, jsonb),
  private.active_booking_count(uuid),
  private.reject_pending(uuid, uuid),
  private.complete_booking(uuid, text),
  private.check_listing_capacity(),
  private.auto_complete_bookings(),
  private.handle_review(),
  public.apply_booking(uuid, integer, text),
  public.accept_booking(uuid),
  public.reject_booking(uuid),
  public.cancel_booking(uuid),
  public.mark_delivered(uuid),
  public.confirm_received(uuid),
  public.open_dispute(uuid, text),
  public.resolve_dispute(uuid, text, text),
  public.set_listing_status(uuid, text),
  public.get_listing_active_count(uuid)
from public, anon, authenticated, service_role;

grant execute on function
  public.apply_booking(uuid, integer, text),
  public.accept_booking(uuid),
  public.reject_booking(uuid),
  public.cancel_booking(uuid),
  public.mark_delivered(uuid),
  public.confirm_received(uuid),
  public.open_dispute(uuid, text),
  public.resolve_dispute(uuid, text, text),
  public.set_listing_status(uuid, text),
  public.get_listing_active_count(uuid)
to authenticated;
