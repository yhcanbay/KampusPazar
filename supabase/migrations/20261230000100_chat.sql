-- KampüsMentör: sohbet.
--
-- Mesajın saati ve bildirimi, sohbet listesi, okuma sınırı, mesaj silme ve
-- canlı yayın.


-- ---------------------------------------------------------------------------
-- Okunmamış mesajlar
-- ---------------------------------------------------------------------------

create function private.unread_message_count(p_conversation_id uuid, p_user uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
  from public.conversations as conversation
  cross join lateral (
    select
      case when conversation.user_a_id = p_user
        then conversation.user_a_last_read_at
        else conversation.user_b_last_read_at
      end as at,
      case when conversation.user_a_id = p_user
        then conversation.user_a_last_read_message_id
        else conversation.user_b_last_read_message_id
      end as message_id
  ) as last_read
  join public.messages as message
    on message.conversation_id = conversation.id
  where conversation.id = p_conversation_id
    and message.kind = 'text'
    and message.sender_id <> p_user
    and message.deleted_at is null
    and message.removed_at is null
    and (
      last_read.at is null
      or (message.created_at, message.id) > (last_read.at, last_read.message_id)
    );
$$;

comment on function private.unread_message_count(uuid, uuid) is
  'Karşı tarafın yazdığı ve kullanıcının okuma sınırından sonra gelen mesajların sayısı.';


-- ---------------------------------------------------------------------------
-- Yeni mesaj
-- ---------------------------------------------------------------------------

create function private.stamp_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_last_message_at timestamptz;
begin
  -- Kilit işlem bitene kadar sürer: aynı sohbete aynı anda yazılan ikinci mesaj
  -- burada bekler ve saatini ilki kaydedildikten sonra alır. Böylece hiçbir
  -- mesaj, daha önce okunmuş bir mesajın gerisinde kalmaz.
  select last_message_at into v_last_message_at
  from public.conversations
  where id = new.conversation_id
  for no key update;

  -- greatest() boş değeri atlar.
  new.created_at := greatest(
    clock_timestamp(), v_last_message_at + interval '1 microsecond'
  );

  return new;
end;
$$;

comment on function private.stamp_message() is
  'Mesajın saatini sohbet kilitliyken verir; saat sırası kaydedilme sırasıyla aynıdır.';

create trigger messages_stamp_message
  before insert on public.messages
  for each row
  execute function private.stamp_message();

create function private.handle_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
  v_recipient uuid;
  v_payload jsonb := jsonb_build_object('conversation_id', new.conversation_id);
begin
  update public.conversations
  set last_message_at = greatest(last_message_at, new.created_at)
  where id = new.conversation_id
  returning * into v_conversation;

  if new.kind = 'text' then
    v_recipient := case when new.sender_id = v_conversation.user_a_id
      then v_conversation.user_b_id
      else v_conversation.user_a_id
    end;

    if not exists (
      select 1
      from public.notifications
      where user_id = v_recipient
        and type = 'new_message'
        and payload = v_payload
        and read_at is null
    ) then
      perform private.notify(v_recipient, 'new_message', v_payload);
    end if;
  end if;

  return null;
end;
$$;

comment on function private.handle_message() is
  'Sohbetin son mesaj zamanını yazar; kullanıcının mesajını karşı tarafa bildirir.';

create trigger messages_handle_message
  after insert on public.messages
  for each row
  execute function private.handle_message();

-- Trigger'dan önce yazılmış mesajlar.
update public.conversations as conversation
set last_message_at = (
  select max(created_at)
  from public.messages
  where conversation_id = conversation.id
);


-- ---------------------------------------------------------------------------
-- Sohbet listesi
-- ---------------------------------------------------------------------------

create function public.get_conversations(
  p_before timestamptz default null,
  p_before_id uuid default null
)
returns table (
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
stable
security definer
set search_path = ''
as $$
begin
  if (p_before is null) <> (p_before_id is null) then
    raise exception 'invalid_input';
  end if;

  return query
  -- Son mesaj ve sayı yalnız dönecek 20 sohbet için hesaplanır.
  with page as (
    select
      conversation.id,
      case when conversation.user_a_id = auth.uid()
        then conversation.user_b_id
        else conversation.user_a_id
      end as other_id,
      conversation.last_message_at as sort_at
    from public.conversations as conversation
    where auth.uid() in (conversation.user_a_id, conversation.user_b_id)
      and (
        p_before is null
        or (conversation.last_message_at, conversation.id) < (p_before, p_before_id)
      )
    order by conversation.last_message_at desc, conversation.id desc
    limit 20
  )
  select
    page.id,
    page.other_id,
    other.full_name,
    page.sort_at,
    last_message.kind,
    last_message.body,
    last_message.sender_id,
    last_message.deleted_at is not null,
    last_message.removed_at is not null,
    private.unread_message_count(page.id, auth.uid())
  from page
  join public.profiles as other on other.id = page.other_id
  left join lateral (
    select message.*
    from public.messages as message
    where message.conversation_id = page.id
    order by message.created_at desc, message.id desc
    limit 1
  ) as last_message on true
  order by page.sort_at desc, page.id desc;
end;
$$;

comment on function public.get_conversations(timestamptz, uuid) is
  'Çağıranın sohbetleri, son mesajı en yeni olan üstte, 20''şer; sonraki sayfa son satırın ikilisiyle istenir.';

create function public.get_unread_message_count()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(private.unread_message_count(id, auth.uid())), 0)::integer
  from public.conversations
  where auth.uid() in (user_a_id, user_b_id);
$$;

comment on function public.get_unread_message_count() is
  'Çağıranın bütün sohbetlerindeki okunmamış mesajların toplamı.';


-- ---------------------------------------------------------------------------
-- Açık sohbet
-- ---------------------------------------------------------------------------

create function public.mark_conversation_read(
  p_conversation_id uuid,
  p_through_message_id uuid
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation public.conversations;
  v_through_at timestamptz;
begin
  -- Yeni mesaj da bu satırı kilitler; sayı ile bildirim arasına mesaj giremez.
  select * into v_conversation
  from public.conversations
  where id = p_conversation_id
  for no key update;

  if not found
    or auth.uid() is null
    or auth.uid() not in (v_conversation.user_a_id, v_conversation.user_b_id)
  then
    raise exception 'forbidden';
  end if;

  select created_at into v_through_at
  from public.messages
  where id = p_through_message_id and conversation_id = p_conversation_id;

  if not found then
    raise exception 'invalid_input';
  end if;

  -- Sınır yalnız ileri gider.
  if auth.uid() = v_conversation.user_a_id then
    update public.conversations
    set
      user_a_last_read_at = v_through_at,
      user_a_last_read_message_id = p_through_message_id
    where id = p_conversation_id
      and (
        user_a_last_read_at is null
        or (user_a_last_read_at, user_a_last_read_message_id)
          < (v_through_at, p_through_message_id)
      );
  else
    update public.conversations
    set
      user_b_last_read_at = v_through_at,
      user_b_last_read_message_id = p_through_message_id
    where id = p_conversation_id
      and (
        user_b_last_read_at is null
        or (user_b_last_read_at, user_b_last_read_message_id)
          < (v_through_at, p_through_message_id)
      );
  end if;

  if private.unread_message_count(p_conversation_id, auth.uid()) = 0 then
    update public.notifications
    set read_at = private.clock_now()
    where user_id = auth.uid()
      and type = 'new_message'
      and payload = jsonb_build_object('conversation_id', p_conversation_id)
      and read_at is null;
  end if;
end;
$$;

comment on function public.mark_conversation_read(uuid, uuid) is
  'Çağıranın okuma sınırını verilen mesaja kadar ileri alır; okunmamış mesaj kalmazsa bildirimi de okundu yapar.';

create function public.is_conversation_blocked(p_conversation_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_participant(p_conversation_id) then
    raise exception 'forbidden';
  end if;

  return private.is_conversation_closed(p_conversation_id);
end;
$$;

comment on function public.is_conversation_blocked(uuid) is
  'İki taraf arasında engelleme olup olmadığı; engeli kimin koyduğunu söylemez.';

create function public.delete_message(p_message_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_message public.messages;
begin
  select * into v_message
  from public.messages
  where id = p_message_id
  for update;

  -- Sistem mesajının yazanı yoktur; o da burada reddedilir.
  if not found or v_message.sender_id is distinct from auth.uid() then
    raise exception 'forbidden';
  end if;

  if v_message.deleted_at is not null or v_message.removed_at is not null then
    raise exception 'state_changed';
  end if;

  insert into private.removed_message_texts (message_id, body)
  values (p_message_id, v_message.body);

  update public.messages
  set body = null, deleted_at = private.clock_now()
  where id = p_message_id;
end;
$$;

comment on function public.delete_message(uuid) is
  'Çağıranın kendi mesajını iki tarafta da siler; metni istemcinin okuyamadığı tabloya taşır.';


-- ---------------------------------------------------------------------------
-- Canlı yayın
-- ---------------------------------------------------------------------------

-- Tablonun replica identity ayarı varsayılanda kalır: güncellemede satırın
-- yalnız yeni hâli gider, silinen metin yayına girmez.
alter publication supabase_realtime add table public.messages;


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  private.unread_message_count(uuid, uuid),
  private.stamp_message(),
  private.handle_message(),
  public.get_conversations(timestamptz, uuid),
  public.get_unread_message_count(),
  public.mark_conversation_read(uuid, uuid),
  public.is_conversation_blocked(uuid),
  public.delete_message(uuid)
from public, anon, authenticated, service_role;

grant execute on function
  public.get_conversations(timestamptz, uuid),
  public.get_unread_message_count(),
  public.mark_conversation_read(uuid, uuid),
  public.is_conversation_blocked(uuid),
  public.delete_message(uuid)
to authenticated;
