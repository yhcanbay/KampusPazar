-- Kullanıcı yönetimi: kullanıcı arama ve moderatör rolü.
--
-- Kredi düzeltme ekonomi, askı moderasyon migration'ındadır.


-- ---------------------------------------------------------------------------
-- Kullanıcı arama
-- ---------------------------------------------------------------------------

-- E-posta auth.users'tadır ve istemciye yalnız buradan, yalnız admine döner.
create function public.search_users(
  p_query text,
  p_filter text,
  p_page integer
)
returns table (
  id uuid,
  full_name text,
  department_name text,
  class_year integer,
  university_name text,
  avatar_url text,
  suspended boolean,
  roles text[],
  email text,
  balance integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  c_page_size constant integer := 20;
  v_is_admin boolean := private.has_role('admin');
  v_query text := btrim(p_query, ' ');
begin
  if not private.is_staff() then
    raise exception 'forbidden';
  end if;

  -- Boş bir değer karşılaştırmayı da boş yapar; o da geçersizdir.
  if (
    char_length(v_query) <> 1
    and p_page >= 0
    and (
      p_filter in ('all', 'suspended')
      or (p_filter = 'moderators' and v_is_admin)
    )
  ) is not true then
    raise exception 'invalid_input';
  end if;

  return query
  select
    profile.id,
    profile.full_name,
    department.name,
    profile.class_year,
    university.name,
    profile.avatar_url,
    profile.status = 'suspended',
    held.codes,
    case when v_is_admin then account.email::text end,
    case when v_is_admin then wallet.balance end
  from public.profiles as profile
  join public.departments as department on department.id = profile.department_id
  join public.universities as university on university.id = profile.university_id
  join public.wallets as wallet on wallet.user_id = profile.id
  join auth.users as account on account.id = profile.id
  cross join lateral (
    select coalesce(array_agg(role.code order by role.code), '{}') as codes
    from public.user_roles as user_role
    join public.roles as role on role.id = user_role.role_id
    where user_role.user_id = profile.id
  ) as held
  where (v_is_admin or not held.codes && array['moderator', 'admin'])
    and case p_filter
      when 'moderators' then 'moderator' = any (held.codes)
      when 'suspended' then profile.status = 'suspended'
      else true
    end
    -- Boş arama her metinde bulunur, hiç kimseyi elemez.
    and (
      strpos(private.tr_lower(profile.full_name), private.tr_lower(v_query)) > 0
      -- E-postada Türkçe harf yoktur; "I" burada "ı" değil "i" olur.
      or (v_is_admin and strpos(lower(account.email), lower(v_query)) > 0)
    )
  order by profile.full_name collate "tr-TR-x-icu", profile.id
  limit c_page_size
  offset p_page::bigint * c_page_size;
end;
$$;

comment on function public.search_users(text, text, integer) is
  'Kullanıcıları ada göre 20''şer listeler. Admin herkesi ad ya da e-postayla, moderatör yalnız öğrencileri adla arar; e-posta ve bakiye yalnız admine döner.';


-- ---------------------------------------------------------------------------
-- Moderatör rolü
-- ---------------------------------------------------------------------------

create function public.set_moderator_role(p_user_id uuid, p_is_moderator boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role_id uuid;
begin
  if not private.has_role('admin') then
    raise exception 'forbidden';
  end if;

  if p_is_moderator is null
    or not exists (select 1 from public.profiles where id = p_user_id)
  then
    raise exception 'invalid_input';
  end if;

  if p_user_id = auth.uid() or private.has_role('admin', p_user_id) then
    raise exception 'forbidden';
  end if;

  select id into strict v_role_id from public.roles where code = 'moderator';

  if p_is_moderator then
    insert into public.user_roles (user_id, role_id, granted_by)
    values (p_user_id, v_role_id, auth.uid())
    on conflict do nothing;
  else
    delete from public.user_roles
    where user_id = p_user_id and role_id = v_role_id;
  end if;

  if not found then
    raise exception 'state_changed';
  end if;
end;
$$;

comment on function public.set_moderator_role(uuid, boolean) is
  'Admin, moderatör rolünü verir ya da geri alır. Kendisinin ve başka bir adminin rolünü değiştiremez; başka rol verilemez.';


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  public.search_users(text, text, integer),
  public.set_moderator_role(uuid, boolean)
from public, anon, authenticated, service_role;

grant execute on function
  public.search_users(text, text, integer),
  public.set_moderator_role(uuid, boolean)
to authenticated;
