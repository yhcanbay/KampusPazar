-- KampüsMentör: şikâyet, itiraz incelemesi ve askıya alma.
--
-- Fonksiyonlar önce moderatör ya da admin rolünü denetler. Hiç kimse, admin de
-- olsa, kendisi ya da kendi içeriği hakkında karar veremez.
--
-- Kilit sırası: hesap, ilan, rezervasyon, cüzdan.


-- ---------------------------------------------------------------------------
-- Askıya alma
-- ---------------------------------------------------------------------------

create function private.check_suspension_right(p_user_id uuid)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_staff()
    or p_user_id = auth.uid()
    or not exists (select 1 from public.profiles where id = p_user_id)
    or private.has_role('admin', p_user_id)
    or (
      private.has_role('moderator', p_user_id)
      and not private.has_role('admin')
    )
  then
    raise exception 'forbidden';
  end if;
end;
$$;

comment on function private.check_suspension_right(uuid) is
  'Çağıran bu hesabı askıya alamıyorsa ya da askıdan çıkaramıyorsa reddeder: moderatör yalnız öğrenciyi, admin öğrenciyi ve moderatörü; hiç kimse kendisini ve admini.';

create function private.lock_open_work(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform 1
  from public.profiles
  where id = p_user_id
  for no key update;

  -- Kullanıcının ilanları da kilitlenir: o anda yazılan başvuru ya askıdan önce
  -- biter ve iptal edilir ya da askıyı görüp reddedilir.
  perform 1
  from public.listings
  where owner_id = p_user_id
    or id in (
      select listing_id
      from public.bookings
      where p_user_id in (buyer_id, seller_id)
        and status in ('requested', 'accepted')
    )
  order by id
  for update;

  perform 1
  from public.bookings
  where p_user_id in (buyer_id, seller_id)
    and status in ('requested', 'accepted')
  order by listing_id, id
  for update;
end;
$$;

comment on function private.lock_open_work(uuid) is
  'Askıya alınacak hesabı, ilanlarını ve bekleyen ya da süren işlerini hep aynı sırayla kilitler.';

create function private.suspend_user(p_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_booking record;
  v_refunded boolean;
begin
  perform private.check_suspension_right(p_user_id);
  perform private.lock_open_work(p_user_id);

  update public.profiles
  set status = 'suspended'
  where id = p_user_id and status = 'active';

  if not found then
    raise exception 'state_changed';
  end if;

  -- Satırlar yukarıda kilitlendi. Cüzdanlar, öteki fonksiyonlardaki gibi
  -- kullanıcı kimliği sırasıyla kilitlenir.
  for v_booking in
    select id, buyer_id, seller_id
    from public.bookings
    where p_user_id in (buyer_id, seller_id)
      and status in ('requested', 'accepted')
    order by buyer_id, id
  loop
    -- İptal edeni boş bırakmak, işi sistemin iptal ettiğini gösterir.
    update public.bookings
    set
      status = 'cancelled',
      status_changed_at = private.clock_now(),
      cancelled_at = private.clock_now()
    where id = v_booking.id;

    v_refunded := private.refund_escrow(v_booking.id);

    perform private.post_booking_message(
      v_booking.id,
      case when v_refunded
        then 'İş iptal edildi. Kredi geri döndü.'
        else 'İş iptal edildi.'
      end
    );
    perform private.notify(
      case when v_booking.buyer_id = p_user_id
        then v_booking.seller_id
        else v_booking.buyer_id
      end,
      'booking_cancelled', jsonb_build_object('booking_id', v_booking.id)
    );
  end loop;
end;
$$;

comment on function private.suspend_user(uuid) is
  'Hesabı askıya alır, bekleyen ve süren işlerini iptal edip kredileri alıcılara döner; teslim edilmiş ve itirazlı işlere dokunmaz.';

create function public.set_user_suspension(p_user_id uuid, p_suspended boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform private.check_suspension_right(p_user_id);

  if p_suspended is null then
    raise exception 'invalid_input';
  end if;

  if p_suspended then
    perform private.suspend_user(p_user_id);
    return;
  end if;

  update public.profiles
  set status = 'active'
  where id = p_user_id and status = 'suspended';

  if not found then
    raise exception 'state_changed';
  end if;
end;
$$;

comment on function public.set_user_suspension(uuid, boolean) is
  'Moderatör ya da admin hesabı askıya alır ya da askıdan çıkarır; iptal edilen işler geri gelmez.';


-- ---------------------------------------------------------------------------
-- Açık şikâyetler
-- ---------------------------------------------------------------------------

create function public.get_open_reports()
returns table (
  report_id uuid,
  target_type public.report_target,
  target_id uuid,
  title text,
  reasons public.report_reason[],
  report_count integer,
  first_reported_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_staff() then
    raise exception 'forbidden';
  end if;

  return query
  -- Önce neden başına toplanır; böylece nedenler ilk yazıldıkları sırada kalır.
  with by_reason as (
    select
      report.target_type as type,
      report.target_id as content_id,
      report.reason,
      count(*) as amount,
      min(report.created_at) as first_at,
      (array_agg(report.id order by report.created_at, report.id))[1] as first_id
    from public.reports as report
    where report.status = 'open'
      and private.report_subject(report.target_type, report.target_id)
        is distinct from auth.uid()
    group by report.target_type, report.target_id, report.reason
  ),
  by_content as (
    select
      by_reason.type,
      by_reason.content_id,
      array_agg(by_reason.reason order by first_at, first_id) as reasons,
      sum(by_reason.amount)::integer as amount,
      min(by_reason.first_at) as first_at,
      (array_agg(by_reason.first_id order by first_at, first_id))[1] as first_id
    from by_reason
    group by by_reason.type, by_reason.content_id
  )
  select
    by_content.first_id,
    by_content.type,
    by_content.content_id,
    case by_content.type
      when 'listing' then (
        select listing.title
        from public.listings as listing
        where listing.id = by_content.content_id
      )
      else (
        select profile.full_name
        from public.profiles as profile
        where profile.id
          = private.report_subject(by_content.type, by_content.content_id)
      )
    end,
    by_content.reasons,
    by_content.amount,
    by_content.first_at
  from by_content
  order by by_content.first_at, by_content.first_id;
end;
$$;

comment on function public.get_open_reports() is
  'Açık şikâyetler, içerik başına tek satır, ilk şikâyeti en eski olan üstte; çağıranın kendisi ya da içeriği hakkındakiler gelmez.';

create function public.get_reported_message(p_report_id uuid)
returns table (
  sender_id uuid,
  sender_name text,
  body text,
  created_at timestamptz,
  deleted_at timestamptz,
  removed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_staff() then
    raise exception 'forbidden';
  end if;

  return query
  select
    message.sender_id,
    sender.full_name,
    coalesce(message.body, removed.body),
    message.created_at,
    message.deleted_at,
    message.removed_at
  from public.reports as report
  join public.messages as message on message.id = report.target_id
  join public.profiles as sender on sender.id = message.sender_id
  left join private.removed_message_texts as removed
    on removed.message_id = message.id
  where report.id = p_report_id
    and report.target_type = 'message'
    and report.status = 'open'
    and message.sender_id is distinct from auth.uid();

  if not found then
    raise exception 'forbidden';
  end if;
end;
$$;

comment on function public.get_reported_message(uuid) is
  'Yalnız açık şikâyetin konusu olan mesaj; silinmiş ya da kaldırılmışsa saklanan metniyle.';


-- ---------------------------------------------------------------------------
-- Şikâyet kararı
-- ---------------------------------------------------------------------------

create function public.resolve_report(p_report_id uuid, p_decision text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_report public.reports;
  v_subject uuid;
  v_message_body text;
  v_subject_suspended boolean;
  v_gone boolean;
begin
  if not private.is_staff() then
    raise exception 'forbidden';
  end if;

  select * into v_report
  from public.reports
  where id = p_report_id;

  v_subject := private.report_subject(v_report.target_type, v_report.target_id);

  -- Olmayan şikâyetin içerik sahibi de yoktur.
  if v_subject is null or v_subject = auth.uid() then
    raise exception 'forbidden';
  end if;

  if (
    case p_decision
      when 'remove_content' then v_report.target_type <> 'user'
      when 'remove_and_suspend' then v_report.target_type <> 'user'
      when 'suspend' then v_report.target_type = 'user'
      else p_decision in ('dismiss', 'close')
    end
  ) is not true then
    raise exception 'invalid_input';
  end if;

  -- Aynı içerik ya da aynı kişi hakkındaki iki karar birbirini bekler.
  if p_decision in ('suspend', 'remove_and_suspend') then
    perform private.check_suspension_right(v_subject);
    perform private.lock_open_work(v_subject);
  end if;

  select status = 'suspended' into v_subject_suspended
  from public.profiles
  where id = v_subject
  for no key update;

  case v_report.target_type
    when 'user' then
      v_gone := v_subject_suspended;
    when 'listing' then
      select status = 'removed' into v_gone
      from public.listings
      where id = v_report.target_id
      for update;
    when 'message' then
      select removed_at is not null, body into v_gone, v_message_body
      from public.messages
      where id = v_report.target_id
      for update;
    when 'review' then
      select removed_at is not null into v_gone
      from public.reviews
      where id = v_report.target_id
      for update;
  end case;

  if not exists (
    select 1 from public.reports where id = p_report_id and status = 'open'
  ) then
    raise exception 'state_changed';
  end if;

  -- Kalkmış içerik yeniden kaldırılmaz; duran içeriğin şikâyeti kararsız kapanmaz.
  if (p_decision = 'close' and not v_gone)
    or (p_decision not in ('close', 'dismiss') and v_gone)
  then
    raise exception 'state_changed';
  end if;

  if p_decision in ('remove_content', 'remove_and_suspend') then
    case v_report.target_type
      when 'listing' then
        update public.listings
        set status = 'removed'
        where id = v_report.target_id;

        perform private.reject_pending(v_report.target_id, null);
      when 'message' then
        -- Gönderen mesajı silmişse metin zaten taşınmıştır.
        if v_message_body is not null then
          insert into private.removed_message_texts (message_id, body)
          values (v_report.target_id, v_message_body);
        end if;

        update public.messages
        set body = null, removed_at = private.clock_now()
        where id = v_report.target_id;
      when 'review' then
        update public.reviews
        set removed_at = private.clock_now()
        where id = v_report.target_id;
    end case;
  end if;

  if p_decision = 'suspend'
    or (p_decision = 'remove_and_suspend' and not v_subject_suspended)
  then
    perform private.suspend_user(v_subject);
  end if;

  update public.reports
  set
    status = case p_decision
      when 'dismiss' then 'dismissed'::public.report_status
      else 'resolved'::public.report_status
    end,
    handled_by = auth.uid(),
    handled_at = private.clock_now()
  where target_type = v_report.target_type
    and target_id = v_report.target_id
    and status = 'open';
end;
$$;

comment on function public.resolve_report(uuid, text) is
  'Kararı uygular (remove_content, remove_and_suspend, suspend, dismiss, close) ve aynı içeriğin bütün açık şikâyetlerini kapatır.';


-- ---------------------------------------------------------------------------
-- İtirazlı işin sohbeti
-- ---------------------------------------------------------------------------

create function public.get_dispute_messages(
  p_booking_id uuid,
  p_before timestamptz default null,
  p_before_id uuid default null
)
returns table (
  id uuid,
  sender_id uuid,
  sender_name text,
  kind public.message_kind,
  body text,
  listing_title text,
  created_at timestamptz,
  deleted_at timestamptz,
  removed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking
  from public.bookings
  where bookings.id = p_booking_id;

  if not found
    or not private.is_staff()
    or v_booking.status <> 'disputed'
    or auth.uid() in (v_booking.buyer_id, v_booking.seller_id)
  then
    raise exception 'forbidden';
  end if;

  if (p_before is null) <> (p_before_id is null) then
    raise exception 'invalid_input';
  end if;

  return query
  select
    message.id,
    message.sender_id,
    sender.full_name,
    message.kind,
    coalesce(message.body, removed.body),
    listing.title,
    message.created_at,
    message.deleted_at,
    message.removed_at
  from public.conversations as conversation
  join public.messages as message on message.conversation_id = conversation.id
  left join public.profiles as sender on sender.id = message.sender_id
  left join private.removed_message_texts as removed
    on removed.message_id = message.id
  left join public.bookings as booking on booking.id = message.booking_id
  left join public.listings as listing on listing.id = booking.listing_id
  where conversation.user_a_id = least(v_booking.buyer_id, v_booking.seller_id)
    and conversation.user_b_id = greatest(v_booking.buyer_id, v_booking.seller_id)
    and (
      p_before is null
      or (message.created_at, message.id) < (p_before, p_before_id)
    )
  order by message.created_at desc, message.id desc
  limit 30;
end;
$$;

comment on function public.get_dispute_messages(uuid, timestamptz, uuid) is
  'İtirazlı rezervasyonun iki tarafı arasındaki sohbet, yeniden eskiye 30''ar; silinen ve kaldırılan metinlerle. Taraf olmayan moderatör ya da admin okur.';


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  private.check_suspension_right(uuid),
  private.lock_open_work(uuid),
  private.suspend_user(uuid),
  public.set_user_suspension(uuid, boolean),
  public.get_open_reports(),
  public.get_reported_message(uuid),
  public.resolve_report(uuid, text),
  public.get_dispute_messages(uuid, timestamptz, uuid)
from public, anon, authenticated, service_role;

grant execute on function
  public.set_user_suspension(uuid, boolean),
  public.get_open_reports(),
  public.get_reported_message(uuid),
  public.resolve_report(uuid, text),
  public.get_dispute_messages(uuid, timestamptz, uuid)
to authenticated;
