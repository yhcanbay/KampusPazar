-- İstatistikler: adminin gördüğü sayılar ve kredi toplamları.


-- ---------------------------------------------------------------------------
-- Sistem özeti
-- ---------------------------------------------------------------------------

-- Tek sorgu olduğu için bütün değerler aynı anın verisidir; kredi toplamları
-- işlem sürerken okunsa da eşitlik bozuk görünmez.
create function public.get_admin_stats()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.has_role('admin') then
    raise exception 'forbidden';
  end if;

  return (
    select jsonb_build_object(
      'user_count', (select count(*) from public.profiles),
      'active_listing_count', (
        select count(*) from public.listings where status = 'active'
      ),
      'completed_booking_count', (
        select count(*) from public.bookings where status = 'completed'
      ),
      'open_report_count', (
        select count(*) from public.reports where status = 'open'
      ),
      'circulating', totals.circulating,
      'held', totals.held,
      'minted', totals.minted,
      'burned', totals.burned
    )
    from private.credit_totals() as totals
  );
end;
$$;

comment on function public.get_admin_stats() is
  'Kullanıcı, yayındaki ilan, tamamlanan iş ve açık şikâyet sayıları ile kredi toplamları; yalnız admin okur.';


-- ---------------------------------------------------------------------------
-- İzinler
-- ---------------------------------------------------------------------------

revoke execute on function
  public.get_admin_stats()
from public, anon, authenticated, service_role;

grant execute on function
  public.get_admin_stats()
to authenticated;
