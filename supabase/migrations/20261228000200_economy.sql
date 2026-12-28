-- KampüsMentör: kredi ekonomisi.
--
-- Bakiyeyi yalnız private.wallet_move değiştirir; her değişiklik defterde tam
-- bir satırdır. Başlangıç bonusu, admin düzeltmesi, ekonomi ayarları ve denetim
-- toplamları da buradadır.


-- ---------------------------------------------------------------------------
-- İç fonksiyonlar
-- ---------------------------------------------------------------------------

create function private.setting(p_key text)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select value from public.economy_settings where key = p_key;
$$;

comment on function private.setting(text) is 'Ekonomi ayarının değeri.';

create function private.wallet_move(
  p_user uuid,
  p_amount integer,
  p_type public.ledger_type,
  p_ref_type text,
  p_ref_id uuid,
  p_note text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_balance bigint;
  v_ledger_id uuid;
begin
  if p_amount = 0 then
    return null;
  end if;

  select balance into strict v_balance
  from public.wallets
  where user_id = p_user
  for update;

  -- Toplam bigint'tir; int sınırını aşan sonuç da burada görülür.
  v_balance := v_balance + p_amount;

  if v_balance < 0 then
    raise exception 'insufficient_balance';
  end if;

  if v_balance > 2147483647 then
    raise exception 'credit_limit_exceeded';
  end if;

  update public.wallets
  set balance = v_balance::integer
  where user_id = p_user;

  insert into public.point_ledger (
    user_id, amount, balance_after, type, ref_type, ref_id, note
  )
  values (
    p_user, p_amount, v_balance::integer, p_type, p_ref_type, p_ref_id, p_note
  )
  returning id into v_ledger_id;

  return v_ledger_id;
end;
$$;

comment on function private.wallet_move(uuid, integer, public.ledger_type, text, uuid, text) is
  'Bakiyeyi değiştiren tek fonksiyon. Defter satırının kimliğini döner; tutar 0 ise hiçbir şey yazmaz.';

-- Denetim: circulating + held = minted - burned
create function private.credit_totals()
returns table (circulating bigint, held bigint, minted bigint, burned bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select
    (select coalesce(sum(balance), 0) from public.wallets),
    (select coalesce(sum(amount), 0) from public.escrows where status = 'held'),
    (
      select coalesce(sum(amount), 0)
      from public.point_ledger
      where type in ('signup_bonus', 'game_reward', 'streak_bonus')
        or (type = 'admin_adjust' and amount > 0)
    ),
    (select coalesce(sum(fee_amount), 0) from public.escrows)
      - (
        select coalesce(sum(amount), 0)
        from public.point_ledger
        where type = 'admin_adjust' and amount < 0
      );
$$;

comment on function private.credit_totals() is
  'Dolaşan, emanetteki, üretilen ve yakılan kredinin toplamları.';

revoke execute on function
  private.setting(text),
  private.wallet_move(uuid, integer, public.ledger_type, text, uuid, text),
  private.credit_totals()
from public, anon, authenticated, service_role;


-- ---------------------------------------------------------------------------
-- Başlangıç bonusu
-- ---------------------------------------------------------------------------

create function public.claim_signup_bonus()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_given boolean;
  v_bonus integer;
begin
  select signup_bonus_given into v_given
  from public.profiles
  where id = v_user
  for update;

  if not found then
    raise exception 'forbidden';
  end if;

  if v_given then
    return 0;
  end if;

  update public.profiles set signup_bonus_given = true where id = v_user;

  v_bonus := private.setting('signup_bonus');
  perform private.wallet_move(v_user, v_bonus, 'signup_bonus', null, null, null);

  return v_bonus;
end;
$$;

comment on function public.claim_signup_bonus() is
  'Başlangıç bonusunu hesap başına bir kez yükler; yüklenen tutarı döner.';


-- ---------------------------------------------------------------------------
-- Admin kredi düzeltmesi
-- ---------------------------------------------------------------------------

create function public.admin_adjust_balance(
  p_user_id uuid,
  p_amount integer,
  p_note text,
  p_request_id uuid
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_note text := btrim(p_note, ' ');
  v_previous record;
begin
  if not private.has_role('admin') then
    raise exception 'forbidden';
  end if;

  -- Boş bir değer karşılaştırmayı da boş yapar; o da geçersizdir.
  if (
    p_request_id is not null
    and p_user_id is not null
    and p_amount <> 0
    and char_length(v_note) between 1 and 200
  ) is not true then
    raise exception 'invalid_input';
  end if;

  -- Aynı anahtarlı eşzamanlı çağrılar sıraya girer; ikincisi ilkinin yazdığı
  -- satırı görür.
  perform pg_advisory_xact_lock(hashtextextended(p_request_id::text, 0));

  select user_id, amount, note into v_previous
  from public.point_ledger
  where type = 'admin_adjust' and ref_id = p_request_id;

  if found then
    if (v_previous.user_id, v_previous.amount, v_previous.note)
      is distinct from (p_user_id, p_amount, v_note)
    then
      raise exception 'state_changed';
    end if;
  else
    perform 1 from public.wallets where user_id = p_user_id for update;

    if not found then
      raise exception 'invalid_input';
    end if;

    perform private.wallet_move(
      p_user_id, p_amount, 'admin_adjust', 'admin_adjust', p_request_id, v_note
    );
  end if;

  return (select balance from public.wallets where user_id = p_user_id);
end;
$$;

comment on function public.admin_adjust_balance(uuid, integer, text, uuid) is
  'Admin, gerekçe yazarak kredi ekler ya da çıkarır; güncel bakiyeyi döner. Aynı işlem anahtarı ikinci kez uygulanmaz.';

-- Sonucu belirsiz kalan düzeltmenin deftere yazılıp yazılmadığını söyler.
create function public.get_admin_adjustment_status(
  p_request_id uuid,
  p_user_id uuid
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_adjusted_user uuid;
begin
  if not private.has_role('admin') then
    raise exception 'forbidden';
  end if;

  if p_request_id is null or p_user_id is null then
    raise exception 'invalid_input';
  end if;

  select user_id into v_adjusted_user
  from public.point_ledger
  where type = 'admin_adjust' and ref_id = p_request_id;

  if not found then
    return jsonb_build_object('applied', false, 'balance', null);
  end if;

  if v_adjusted_user <> p_user_id then
    raise exception 'state_changed';
  end if;

  return jsonb_build_object(
    'applied', true,
    'balance', (select balance from public.wallets where user_id = p_user_id)
  );
end;
$$;

comment on function public.get_admin_adjustment_status(uuid, uuid) is
  'Kredi düzeltmenin uygulanıp uygulanmadığı ve hedefin güncel bakiyesi.';


-- ---------------------------------------------------------------------------
-- Ekonomi ayarları
-- ---------------------------------------------------------------------------

create function public.update_economy_setting(p_key text, p_value integer)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not private.has_role('admin') then
    raise exception 'forbidden';
  end if;

  -- Değerlerin sınırları tablonun kısıtıdır.
  begin
    update public.economy_settings
    set value = p_value, updated_by = auth.uid(), updated_at = now()
    where key = p_key;
  exception
    when check_violation or not_null_violation then
      raise exception 'invalid_input';
  end;

  if not found then
    raise exception 'invalid_input';
  end if;
end;
$$;

comment on function public.update_economy_setting(text, integer) is
  'Admin bir ekonomi ayarının değerini değiştirir.';


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  public.claim_signup_bonus(),
  public.admin_adjust_balance(uuid, integer, text, uuid),
  public.get_admin_adjustment_status(uuid, uuid),
  public.update_economy_setting(text, integer)
from public, anon, authenticated, service_role;

grant execute on function
  public.claim_signup_bonus(),
  public.admin_adjust_balance(uuid, integer, text, uuid),
  public.get_admin_adjustment_status(uuid, uuid),
  public.update_economy_setting(text, integer)
to authenticated;
