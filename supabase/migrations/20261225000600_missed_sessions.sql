-- A confirmed booking whose shift ended without a check-in is expired. It
-- keeps confirmed_at, which an unpaid hold that ran out never had. The advance
-- stays with the studio, as with a late cancellation.

-- Runs every minute already, for the holds.
create or replace function public.expire_holds() returns integer
  language sql security definer set search_path = '' as $$
  with gone as (
    update public.bookings set status = 'expired', hold_expires_at = null
    where (status = 'hold' and hold_expires_at <= now())
      or (status = 'confirmed'
          and public.slot_start(day, slot) + interval '3 hours' <= now())
    returning 1)
  select count(*)::integer from gone
$$;

-- The studio keeps seeing the bookings that were paid.
alter policy "own bookings" on public.bookings using (
  artist_id = (select auth.uid())
  or ((status not in ('hold', 'expired') or confirmed_at is not null)
      and public.owns_studio(studio_id)));

create or replace function public.payout_balance(studio uuid) returns integer
language sql stable security definer set search_path = '' as $$
  select case when public.owns_studio(studio) then greatest(0,
    coalesce((select sum(p.amount - b.platform_fee) from public.bookings b
      join public.payments p on p.booking_id = b.id and p.status = 'paid'
      where b.studio_id = studio
        and (b.status in ('completed', 'cancelled')
             or (b.status = 'expired' and b.confirmed_at is not null)
             or (b.status in ('confirmed', 'in_progress')
                 and public.slot_start(b.day, b.slot) + interval '3 hours' <= now()))), 0)
    - coalesce((select sum(r.amount) from public.payout_requests r
      where r.studio_id = studio), 0)) end::integer
$$;
