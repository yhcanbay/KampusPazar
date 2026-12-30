-- KampüsMentör: ilan listesi ve kontenjanın üst sınırı.

-- ---------------------------------------------------------------------------
-- Kontenjan
-- ---------------------------------------------------------------------------

-- En az 1'i ve talep ilanındaki 1'i tablonun kendi kısıtları denetler.
alter table public.listings
  add constraint listings_capacity_max_check check (capacity <= 99);


-- ---------------------------------------------------------------------------
-- İlan listesi
-- ---------------------------------------------------------------------------

-- Üniversite ve bölüm ilanda değil, sahibindedir. İstemci fonksiyonun sonucunu
-- yalnız ilanın kendi sütunlarına göre süzebildiği için ikisi burada süzülür.
create function public.get_listed_listings(
  p_search text default null,
  p_university_id uuid default null,
  p_department_id uuid default null
)
returns setof public.listings
language sql
stable
security definer
set search_path = ''
as $$
  select listing.*
  from public.listings as listing
  join public.profiles as owner on owner.id = listing.owner_id
  -- Boş arama her metinde bulunur, hiçbir ilanı elemez.
  cross join (
    select private.tr_lower(btrim(coalesce(p_search, ''))) as text
  ) as search
  where listing.status = 'active'
    and owner.status = 'active'
    and not private.is_blocked_between(listing.owner_id, (select auth.uid()))
    and (p_university_id is null or owner.university_id = p_university_id)
    and (p_department_id is null or owner.department_id = p_department_id)
    and (
      strpos(private.tr_lower(listing.title), search.text) > 0
      or strpos(private.tr_lower(listing.description), search.text) > 0
    );
$$;

comment on function public.get_listed_listings(text, uuid, uuid) is
  'Listelerde görünebilen ilanlar; İlanlar, Favoriler ve Defter kullanır.';

revoke execute on function public.get_listed_listings(text, uuid, uuid)
from public, anon, authenticated, service_role;

grant execute on function public.get_listed_listings(text, uuid, uuid)
to authenticated;
