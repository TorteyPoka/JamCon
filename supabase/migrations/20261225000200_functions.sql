-- Booking rules. The app calls these; it cannot write bookings, payments or
-- codes directly.

-- ---- Settings ----

create function public.platform_fee() returns integer
  language sql immutable set search_path = '' as 'select 100';

create function public.slot_start(day date, slot public.shift_slot)
returns timestamptz language sql immutable set search_path = '' as $$
  select (day + case slot
    when 'morning' then time '10:00'
    when 'afternoon' then time '13:00'
    when 'evening' then time '16:00'
    when 'night' then time '19:00'
  end) at time zone 'Asia/Dhaka'
$$;

create function public.slot_label(day date, slot public.shift_slot)
returns text language sql stable set search_path = '' as $$
  select to_char(day, 'Dy, FMDD Mon') || ' · ' || case slot
    when 'morning' then '10 AM – 1 PM'
    when 'afternoon' then '1 PM – 4 PM'
    when 'evening' then '4 PM – 7 PM'
    when 'night' then '7 PM – 10 PM'
  end
$$;

-- `size` characters without the ones that read alike.
create function public.random_code(size integer) returns text
  language plpgsql volatile set search_path = '' as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  result text := '';
begin
  while char_length(result) < size loop
    -- The first four bytes of a version 4 UUID are all random.
    result := result || substr(
      alphabet,
      1 + (('x' || left(gen_random_uuid()::text, 8))::bit(32)::bigint
           % char_length(alphabet))::integer,
      1
    );
  end loop;
  return result;
end $$;

-- ---- Who is asking ----

create function public.is_admin() returns boolean
  language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select p.is_admin from public.profiles p where p.id = auth.uid()), false)
$$;

create function public.owns_studio(studio uuid) returns boolean
  language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.studios s where s.id = studio and s.owner_id = auth.uid())
$$;

-- Every new account gets a profile. The role is chosen once, at sign-up.
create function public.handle_new_user() returns trigger
  language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, role, full_name)
  values (
    new.id,
    case when new.raw_user_meta_data ->> 'role' = 'manager'
      then 'manager' else 'artist' end::public.user_role,
    left(coalesce(new.raw_user_meta_data ->> 'full_name',
                  new.raw_user_meta_data ->> 'name', ''), 80)
  );
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- For people who register a studio with their Google account, which cannot
-- carry the role along.
create function public.become_manager() returns void
  language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null
     or exists (select 1 from public.bookings b where b.artist_id = auth.uid()) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  update public.profiles set role = 'manager' where id = auth.uid();
end $$;

-- ---- Notifications ----

create function public.notify_user(
  recipient uuid, kind text, title text, body text, booking uuid default null
) returns void language sql security definer set search_path = '' as $$
  insert into public.notifications (user_id, kind, title, body, booking_id)
  select recipient, kind, title, body, booking where recipient is not null
$$;

-- ---- Studios ----

create function public.on_studio_change() returns trigger
  language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    perform public.notify_user(p.id, 'studio_submitted', 'New studio to review',
                               new.name || ', ' || new.location)
    from public.profiles p where p.is_admin;
  elsif new.approval <> old.approval and new.approval = 'approved' then
    perform public.notify_user(new.owner_id, 'studio_approved',
      'Your studio is live', 'Artists can now find and book ' || new.name || '.');
  elsif new.approval <> old.approval and new.approval = 'rejected' then
    perform public.notify_user(new.owner_id, 'studio_rejected',
      'Your studio was not approved', 'Update the details of ' || new.name || '.');
  end if;
  return new;
end $$;
create trigger studio_changed after insert or update of approval on public.studios
  for each row execute function public.on_studio_change();

create function public.review_studio(studio uuid, approve boolean) returns void
  language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  update public.studios s
  set approval = case when approve then 'approved' else 'rejected' end::public.studio_approval
  where s.id = studio;
  if not found then raise exception 'studio_not_found'; end if;
end $$;

-- ---- Shifts ----

create function public.shift_setting(studio uuid, on_day date, for_slot public.shift_slot)
returns public.shift_status language sql stable security definer set search_path = '' as $$
  select coalesce(
    (select s.status from public.shift_settings s
     where s.studio_id = studio and s.slot = for_slot and s.day = on_day),
    (select s.status from public.shift_settings s
     where s.studio_id = studio and s.slot = for_slot
       and s.weekday = extract(isodow from on_day)),
    'available')
$$;

-- What an artist may know about a day: which shifts are open, not who has them.
create function public.day_shifts(studio uuid, on_day date)
returns table (slot public.shift_slot, open boolean)
language sql stable security definer set search_path = '' as $$
  select x.slot,
    x.slot = any (s.shifts)
      and public.shift_setting(s.id, on_day, x.slot) <> 'unavailable'
      and public.slot_start(on_day, x.slot) > now()
      and not exists (
        select 1 from public.bookings b
        where b.studio_id = s.id and b.day = on_day and b.slot = x.slot
          and (b.status in ('confirmed', 'in_progress', 'completed')
               or (b.status = 'hold' and b.hold_expires_at > now()
                   and b.artist_id is distinct from auth.uid())))
  from public.studios s
  cross join unnest(enum_range(null::public.shift_slot)) as x (slot)
  where s.id = studio
    and ((s.approval = 'approved' and s.online) or s.owner_id = auth.uid())
  order by x.slot
$$;

-- The open shifts of a studio over up to 31 days.
create function public.open_shifts(studio uuid, from_day date, days integer)
returns table (day date, slot public.shift_slot)
language sql stable security definer set search_path = '' as $$
  select d.day, s.slot
  from (select from_day + n as day from generate_series(0, least(days, 31) - 1) n) d
  cross join lateral public.day_shifts(studio, d.day) s
  where s.open
$$;

create function public.save_shifts(
  studio uuid, on_day date, statuses jsonb, weekly boolean
) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.owns_studio(studio) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  delete from public.shift_settings s
  where s.studio_id = studio
    and s.slot in (select k::public.shift_slot from jsonb_object_keys(statuses) k)
    and (s.day = on_day or (weekly and s.weekday = extract(isodow from on_day)));
  insert into public.shift_settings (studio_id, day, weekday, slot, status)
  select studio,
    case when weekly then null else on_day end,
    case when weekly then extract(isodow from on_day)::smallint end,
    e.key::public.shift_slot, e.value::public.shift_status
  from jsonb_each_text(statuses) e;
end $$;

-- ---- Booking and paying ----

create function public.expire_holds() returns integer
  language sql security definer set search_path = '' as $$
  with gone as (
    update public.bookings set status = 'expired', hold_expires_at = null
    where status = 'hold' and hold_expires_at <= now()
    returning 1)
  select count(*)::integer from gone
$$;

-- Reserves a shift for ten minutes while the artist pays. Asking again for the
-- same shift returns the same hold.
create function public.hold_shift(studio uuid, on_day date, for_slot public.shift_slot)
returns public.bookings language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  place public.studios;
  held public.bookings;
begin
  select * into me from public.profiles p where p.id = auth.uid() for update;
  if me.id is null or me.role <> 'artist' then
    raise exception 'artists_only' using errcode = '42501';
  end if;
  select * into place from public.studios s
  where s.id = studio and s.approval = 'approved' and s.online;
  if place.id is null then raise exception 'studio_not_found'; end if;

  update public.bookings b set status = 'expired', hold_expires_at = null
  where b.studio_id = studio and b.day = on_day and b.slot = for_slot
    and b.status = 'hold' and b.hold_expires_at <= now();

  select * into held from public.bookings b
  where b.artist_id = me.id and b.studio_id = studio and b.day = on_day
    and b.slot = for_slot and b.status = 'hold';
  if held.id is not null then return held; end if;

  if on_day > (now() at time zone 'Asia/Dhaka')::date + 90 then
    raise exception 'too_far_ahead';
  end if;
  if not exists (select 1 from public.day_shifts(studio, on_day) d
                 where d.slot = for_slot and d.open) then
    raise exception 'shift_taken';
  end if;
  -- One person cannot block many shifts without paying.
  if (select count(*) from public.bookings b
      where b.artist_id = me.id and b.status = 'hold'
        and b.hold_expires_at > now()) >= 3 then
    raise exception 'too_many_holds';
  end if;

  insert into public.bookings (
    reference, studio_id, artist_id, artist_name, artist_photo, studio_name, room,
    day, slot, session_fee, platform_fee, advance, hold_expires_at)
  values (
    'JC-' || public.random_code(6), studio, me.id, me.full_name, me.photo_path,
    place.name, place.room, on_day, for_slot, place.rate_per_shift, public.platform_fee(),
    round((place.rate_per_shift + public.platform_fee()) * 0.3),
    now() + interval '10 minutes')
  returning * into held;
  return held;
exception when unique_violation then
  raise exception 'shift_taken';
end $$;

create function public.release_hold(booking uuid) returns void
  language sql security definer set search_path = '' as $$
  update public.bookings b set status = 'expired', hold_expires_at = null
  where b.id = booking and b.artist_id = auth.uid() and b.status = 'hold'
$$;

-- Called by the payment function after bKash says the money has arrived.
-- Safe to call twice. Returns the booking's status. When the shift was lost in
-- the meantime the payment is queued for a full refund.
create function public.confirm_payment(payment_ref text, trx text, paid integer)
returns public.booking_status language plpgsql security definer set search_path = '' as $$
declare
  pay public.payments;
  b public.bookings;
  owner uuid;
begin
  select * into pay from public.payments p
  where p.provider_payment_id = payment_ref for update;
  if pay.id is null then raise exception 'payment_not_found'; end if;
  select * into b from public.bookings x where x.id = pay.booking_id for update;
  if pay.status not in ('created', 'failed') then return b.status; end if;
  if paid <> pay.amount then raise exception 'wrong_amount'; end if;

  update public.payments set status = 'paid', trx_id = trx, paid_at = now()
  where id = pay.id;

  if b.status in ('hold', 'expired') and b.artist_id is not null
     and public.slot_start(b.day, b.slot) > now() then
    begin
      -- An abandoned hold of someone else no longer counts.
      update public.bookings x set status = 'expired', hold_expires_at = null
      where x.studio_id = b.studio_id and x.day = b.day and x.slot = b.slot
        and x.id <> b.id and x.status = 'hold' and x.hold_expires_at <= now();
      update public.bookings
      set status = 'confirmed', hold_expires_at = null, confirmed_at = now()
      where id = b.id returning * into b;
      insert into public.booking_codes (booking_id, code)
      values (b.id, 'AUTH-' || public.random_code(6));
      select s.owner_id into owner from public.studios s where s.id = b.studio_id;
      perform public.notify_user(owner, 'booking_confirmed', 'New booking',
        b.artist_name || ' booked ' || b.room || ', '
          || public.slot_label(b.day, b.slot), b.id);
      return b.status;
    exception when unique_violation then
      null; -- The shift went to somebody else. Refund below.
    end;
  end if;

  update public.payments
  set status = 'refund_pending', refund_reason = 'shift_unavailable'
  where id = pay.id;
  return b.status;
end $$;

-- Whether to still take the money for a payment that was approved in bKash.
create function public.payment_wanted(payment_ref text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.payments p join public.bookings b on b.id = p.booking_id
    where p.provider_payment_id = payment_ref and p.status = 'created'
      and b.status in ('hold', 'expired')
      and public.slot_start(b.day, b.slot) > now()
      and not exists (
        select 1 from public.bookings x
        where x.studio_id = b.studio_id and x.day = b.day and x.slot = b.slot
          and x.id <> b.id
          and (x.status in ('confirmed', 'in_progress', 'completed')
               or (x.status = 'hold' and x.hold_expires_at > now()))))
$$;

-- Hands each waiting refund to one worker, and again after half an hour if it
-- did not go through.
create function public.claim_refunds() returns setof public.payments
language sql security definer set search_path = '' as $$
  update public.payments set refund_tried_at = now()
  where status = 'refund_pending'
    and (refund_tried_at is null or refund_tried_at < now() - interval '30 minutes')
  returning *
$$;

-- Hands out each notification once, with the phones that should show it. A
-- person can switch topics off in the app.
create function public.claim_pushes()
returns table (token text, title text, body text, kind text, booking_id uuid)
language sql security definer set search_path = '' as $$
  with claimed as (
    update public.notifications n set pushed_at = now()
    where n.pushed_at is null and n.created_at > now() - interval '1 hour'
    returning n.*)
  select d.token, c.title, c.body, c.kind, c.booking_id
  from claimed c
  join public.device_tokens d on d.user_id = c.user_id
  join public.profiles p on p.id = c.user_id
  where coalesce((p.notifications ->> c.kind)::boolean, true)
$$;

-- Artists get the advance back until 24 hours before the session. When the
-- studio cancels they always do. Returns whether a refund is on its way.
create function public.cancel_booking(booking uuid) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  b public.bookings;
  owner uuid;
  by_studio boolean;
  refund boolean;
begin
  select * into b from public.bookings x where x.id = booking for update;
  select s.owner_id into owner from public.studios s where s.id = b.studio_id;
  if b.id is null or auth.uid() is null
     or (b.artist_id is distinct from auth.uid() and owner is distinct from auth.uid()) then
    raise exception 'booking_not_found';
  end if;
  if b.status <> 'confirmed' or public.slot_start(b.day, b.slot) <= now() then
    raise exception 'cannot_cancel';
  end if;
  by_studio := owner is not distinct from auth.uid();
  refund := by_studio
    or public.slot_start(b.day, b.slot) - now() >= interval '24 hours';

  update public.bookings
  set status = 'cancelled', cancelled_at = now(),
      cancelled_by = case when by_studio then 'manager' else 'artist' end::public.user_role
  where id = b.id;
  if refund then
    update public.payments
    set status = 'refund_pending',
        refund_reason = case when by_studio then 'studio_cancelled'
                             else 'artist_cancelled' end
    where booking_id = b.id and status = 'paid';
  end if;
  if by_studio then
    perform public.notify_user(b.artist_id, 'booking_cancelled',
      'Your booking was cancelled',
      b.studio_name || ' cancelled ' || public.slot_label(b.day, b.slot)
        || '. Your advance will be refunded.', b.id);
  else
    perform public.notify_user(owner, 'booking_cancelled', 'Booking cancelled',
      b.artist_name || ' cancelled ' || public.slot_label(b.day, b.slot), b.id);
  end if;
  return refund;
end $$;

-- ---- At the studio ----

-- Finds the manager's booking for an AUTH code or a JC reference.
create function public.verify_code(input text) returns setof public.bookings
language sql stable security definer set search_path = '' as $$
  with cleaned as (
    select regexp_replace(upper(input), '[^A-Z0-9]', '', 'g') as code)
  select b.* from public.bookings b
  join public.studios s on s.id = b.studio_id and s.owner_id = auth.uid()
  join public.booking_codes c on c.booking_id = b.id
  cross join cleaned
  where b.status in ('confirmed', 'in_progress')
    and cleaned.code in (replace(c.code, '-', ''), replace(b.reference, '-', ''))
$$;

create function public.studio_booking(booking uuid) returns public.bookings
language plpgsql security definer set search_path = '' as $$
declare b public.bookings;
begin
  select x.* into b from public.bookings x
  join public.studios s on s.id = x.studio_id
  where x.id = booking and s.owner_id = auth.uid() for update of x;
  if b.id is null then raise exception 'booking_not_found'; end if;
  return b;
end $$;

-- Checks the artist in. The code is checked again here, so a session cannot
-- start without it.
create function public.start_session(booking uuid, input text) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings := public.studio_booking(booking);
begin
  if b.status <> 'confirmed'
     or not exists (select 1 from public.verify_code(input) v where v.id = b.id) then
    raise exception 'wrong_code';
  end if;
  if b.day <> (now() at time zone 'Asia/Dhaka')::date then
    raise exception 'not_today';
  end if;
  update public.bookings set status = 'in_progress' where id = b.id;
end $$;

create function public.mark_desk_paid(booking uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings := public.studio_booking(booking);
begin
  if b.status not in ('confirmed', 'in_progress', 'completed') then
    raise exception 'cannot_mark_paid';
  end if;
  update public.bookings set desk_paid_at = coalesce(desk_paid_at, now())
  where id = b.id;
end $$;

create function public.complete_session(booking uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare b public.bookings := public.studio_booking(booking);
begin
  if b.status <> 'in_progress' then raise exception 'not_in_progress'; end if;
  update public.bookings set status = 'completed' where id = b.id;
end $$;

-- ---- Money for the studio ----

-- What JamCon still owes a studio: the advances it may keep, without the
-- platform fee, less what was requested before. It may keep the advance of a
-- session that is over, attended or not, and of one cancelled too late.
create function public.payout_balance(studio uuid) returns integer
language sql stable security definer set search_path = '' as $$
  select case when public.owns_studio(studio) then greatest(0,
    coalesce((select sum(p.amount - b.platform_fee) from public.bookings b
      join public.payments p on p.booking_id = b.id and p.status = 'paid'
      where b.studio_id = studio
        and (b.status in ('completed', 'cancelled')
             or (b.status in ('confirmed', 'in_progress')
                 and public.slot_start(b.day, b.slot) + interval '3 hours' <= now()))), 0)
    - coalesce((select sum(r.amount) from public.payout_requests r
      where r.studio_id = studio), 0)) end::integer
$$;

create function public.request_payout(studio uuid) returns integer
language plpgsql security definer set search_path = '' as $$
declare balance integer;
begin
  if not public.owns_studio(studio) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if not exists (select 1 from public.payout_accounts a where a.manager_id = auth.uid()) then
    raise exception 'no_payout_account';
  end if;
  balance := public.payout_balance(studio);
  if balance <= 0 then raise exception 'nothing_to_pay'; end if;
  insert into public.payout_requests (studio_id, amount) values (studio, balance);
  return balance;
exception when unique_violation then
  raise exception 'payout_already_requested';
end $$;

-- ---- Timed jobs and accounts ----

-- Reminds artists two hours before a session, once.
create function public.send_reminders() returns integer
language plpgsql security definer set search_path = '' as $$
declare b public.bookings; sent integer := 0;
begin
  for b in
    update public.bookings x set reminded_at = now()
    where x.status = 'confirmed' and x.reminded_at is null
      and public.slot_start(x.day, x.slot) > now()
      and public.slot_start(x.day, x.slot) <= now() + interval '2 hours'
    returning x.*
  loop
    perform public.notify_user(b.artist_id, 'session_reminder',
      'Your session starts soon',
      b.studio_name || ', ' || public.slot_label(b.day, b.slot), b.id);
    sent := sent + 1;
  end loop;
  return sent;
end $$;

-- Bookings and payments stay for the records, without the person's name.
create function public.delete_my_account() returns void
language plpgsql security definer set search_path = '' as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  if exists (
    select 1 from public.bookings b join public.studios s on s.id = b.studio_id
    where (b.artist_id = me or s.owner_id = me)
      and b.status in ('confirmed', 'in_progress')
      and public.slot_start(b.day, b.slot) + interval '3 hours' > now()) then
    raise exception 'has_upcoming_bookings';
  end if;
  update public.bookings set status = 'expired', hold_expires_at = null
  where artist_id = me and status = 'hold';
  update public.bookings set artist_name = 'Deleted user', artist_photo = null
  where artist_id = me;
  update public.studios set online = false, phone = '' where owner_id = me;
  delete from auth.users where id = me;
end $$;
