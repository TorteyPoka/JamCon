-- Studio locations, ratings, complaints, session notes and the admin panel.

alter table public.studios
  add column latitude double precision check (latitude between -90 and 90),
  add column longitude double precision check (longitude between -180 and 180),
  add column popularity numeric(5, 2) not null default 35,
  -- What the admin wrote when the studio was turned down.
  add column review_note text not null default '',
  -- Made up for testing. Bookings there are paid without bKash.
  add column is_dummy boolean not null default false,
  add check (num_nulls(latitude, longitude) in (0, 2));
grant update (latitude, longitude) on public.studios to authenticated;

alter table public.notifications drop constraint notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check check (
  kind in ('booking_confirmed', 'booking_cancelled', 'session_reminder',
           'studio_approved', 'studio_rejected', 'studio_submitted',
           'studio_reviewed', 'complaint_filed', 'complaint_answered'));

-- ---- Ratings ----

alter table public.reviews
  add column author_id uuid references public.profiles on delete set null,
  -- One rating for each session.
  add column booking_id uuid unique references public.bookings on delete cascade;
create index on public.reviews (author_id);
-- Everybody reads the ratings, nobody the account behind them.
revoke select on public.reviews from authenticated;
grant select (id, studio_id, booking_id, author, rating, body, created_at)
  on public.reviews to authenticated;

-- Rating and popularity follow from the reviews and bookings. Popularity goes
-- to 100: half from the rating, half from the bookings. Five average ratings
-- are mixed in, so that a single one does not decide, and each further booking
-- counts a little less, up to 100 of them.
create function public.refresh_standing(studio uuid) returns void
language sql security definer set search_path = '' as $$
  update public.studios s set
    rating = coalesce(round(r.total::numeric / nullif(r.count, 0), 1), 0),
    review_count = r.count,
    popularity = round(
      (r.total + 5 * 3.5) / (r.count + 5) * 10
      + 50 * least(1, ln(1.0 + b.count) / ln(101.0)), 2)
  from
    (select count(*) as count, coalesce(sum(x.rating), 0) as total
     from public.reviews x where x.studio_id = studio) r,
    (select count(*) as count from public.bookings x
     where x.studio_id = studio
       and x.status in ('confirmed', 'in_progress', 'completed')) b
  where s.id = studio
$$;

create function public.on_standing_change() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  perform public.refresh_standing(coalesce(new.studio_id, old.studio_id));
  return null;
end $$;
create trigger review_changed after insert or delete or update of rating
  on public.reviews for each row execute function public.on_standing_change();
create trigger booking_counted after insert or delete or update of status
  on public.bookings for each row execute function public.on_standing_change();

-- An artist rates a session that took place, and can change it later.
create function public.rate_studio(booking uuid, stars integer, comment text)
returns void language plpgsql security definer set search_path = '' as $$
declare
  b public.bookings;
  known boolean;
begin
  select * into b from public.bookings x
  where x.id = booking and x.artist_id = auth.uid();
  if b.id is null then raise exception 'booking_not_found'; end if;
  if b.status <> 'completed' then raise exception 'not_completed'; end if;
  if stars is null or stars not between 1 and 5
     or char_length(coalesce(comment, '')) > 1000 then
    raise exception 'invalid_input';
  end if;
  known := exists (select 1 from public.reviews r where r.booking_id = b.id);
  insert into public.reviews (studio_id, booking_id, author_id, author, rating, body)
  values (b.studio_id, b.id, b.artist_id, b.artist_name, stars,
          trim(coalesce(comment, '')))
  on conflict (booking_id) do update
    set rating = excluded.rating, body = excluded.body, created_at = now();
  if not known then
    perform public.notify_user(s.owner_id, 'studio_reviewed', 'New rating',
      b.artist_name || ' gave ' || b.studio_name || ' ' || stars || ' of 5 stars.',
      b.id)
    from public.studios s where s.id = b.studio_id;
  end if;
end $$;

-- ---- Complaints ----

-- Between the person and JamCon. The studio does not see them.
create table public.complaints (
  id uuid primary key default gen_random_uuid(),
  author_id uuid references public.profiles on delete set null,
  author text not null,
  studio_id uuid references public.studios on delete set null,
  booking_id uuid references public.bookings on delete set null,
  topic text not null check (topic in ('studio', 'booking', 'payment', 'app', 'other')),
  body text not null check (char_length(body) between 1 and 2000),
  reply text not null default '' check (char_length(reply) <= 2000),
  resolved_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.complaints (author_id, created_at desc);
create index on public.complaints (studio_id);
create index on public.complaints (booking_id);
alter table public.complaints enable row level security;
revoke all on public.complaints from anon, authenticated;
grant select on public.complaints to authenticated;
grant all on public.complaints to service_role;
create policy "own complaints" on public.complaints for select to authenticated
  using (author_id = (select auth.uid()) or (select public.is_admin()));

create function public.file_complaint(
  topic text, body text, studio uuid default null, booking uuid default null
) returns void language plpgsql security definer set search_path = '' as $$
declare
  me public.profiles;
  about uuid := studio;
begin
  select * into me from public.profiles p where p.id = auth.uid() for update;
  if me.id is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  if booking is not null then
    select b.studio_id into about from public.bookings b
    where b.id = booking and b.artist_id = me.id;
    if about is null then raise exception 'booking_not_found'; end if;
  end if;
  if (select count(*) from public.complaints c
      where c.author_id = me.id and c.created_at > now() - interval '1 day') >= 10 then
    raise exception 'too_many_complaints';
  end if;
  insert into public.complaints (author_id, author, studio_id, booking_id, topic, body)
  values (me.id, me.full_name, about, booking, topic, trim(body));
  perform public.notify_user(p.id, 'complaint_filed', 'New complaint', left(trim(body), 120))
  from public.profiles p where p.is_admin;
end $$;

create function public.answer_complaint(complaint uuid, answer text) returns void
language plpgsql security definer set search_path = '' as $$
declare author uuid;
begin
  if not public.is_admin() then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  update public.complaints c set reply = trim(coalesce(answer, '')), resolved_at = now()
  where c.id = complaint returning c.author_id into author;
  if not found then raise exception 'complaint_not_found'; end if;
  perform public.notify_user(author, 'complaint_answered', 'JamCon looked at your complaint',
    coalesce(nullif(left(trim(answer), 200), ''), 'It is resolved.'));
end $$;

-- ---- Notes of a jamming session ----

create table public.session_notes (
  booking_id uuid primary key references public.bookings on delete cascade,
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  body text not null default '' check (char_length(body) <= 20000),
  updated_at timestamptz not null default now()
);
create index on public.session_notes (user_id);
alter table public.session_notes enable row level security;
revoke all on public.session_notes from anon, authenticated;
grant select, insert, update, delete on public.session_notes to authenticated;
grant all on public.session_notes to service_role;
create policy "own session notes" on public.session_notes for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and exists (
    select 1 from public.bookings b
    where b.id = booking_id and b.artist_id = (select auth.uid())));

-- The notes that belong to no session have the same limit now.
alter table public.jam_notes drop constraint jam_notes_lines_check,
  add constraint jam_notes_lines_check
    check (char_length(array_to_string(lines, ' ')) <= 20000);

-- ---- The home page ----

-- The shifts that can still be booked on a day, at every studio.
create function public.open_studios(on_day date)
returns table (studio uuid, slot public.shift_slot)
language sql stable security definer set search_path = '' as $$
  select s.id, d.slot from public.studios s
  cross join lateral public.day_shifts(s.id, on_day) d
  where s.approval = 'approved' and s.online and d.open
$$;

-- ---- The admin panel ----

create policy "admins see profiles" on public.profiles for select to authenticated
  using ((select public.is_admin()));

drop function public.review_studio(uuid, boolean);
create function public.review_studio(studio uuid, approve boolean, note text default '')
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  update public.studios s
  set approval = case when approve then 'approved' else 'rejected' end::public.studio_approval,
      review_note = case when approve then '' else left(trim(coalesce(note, '')), 500) end
  where s.id = studio;
  if not found then raise exception 'studio_not_found'; end if;
end $$;

-- A studio that was turned down asks again after changing its details.
create function public.resubmit_studio(studio uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.owns_studio(studio) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  update public.studios s set approval = 'pending'
  where s.id = studio and s.approval = 'rejected';
end $$;

create or replace function public.on_studio_change() returns trigger
  language plpgsql security definer set search_path = '' as $$
begin
  if new.approval = 'pending' and (tg_op = 'INSERT' or old.approval <> 'pending') then
    perform public.notify_user(p.id, 'studio_submitted', 'New studio to review',
                               new.name || ', ' || new.location)
    from public.profiles p where p.is_admin;
  elsif tg_op = 'INSERT' then
    return new;
  elsif new.approval <> old.approval and new.approval = 'approved' then
    perform public.notify_user(new.owner_id, 'studio_approved',
      'Your studio is live', 'Artists can now find and book ' || new.name || '.');
  elsif new.approval <> old.approval and new.approval = 'rejected' then
    perform public.notify_user(new.owner_id, 'studio_rejected',
      'Your studio was not approved',
      coalesce(nullif(new.review_note, ''), 'Update the details of ' || new.name || '.'));
  end if;
  return new;
end $$;

-- ---- Payments at dummy studios ----

-- No money was taken, so a refund is done at once.
create function public.on_test_refund() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.status := 'refunded';
  new.refund_trx_id := 'TEST-' || new.id;
  new.refunded_at := now();
  return new;
end $$;
create trigger test_refund before update of status on public.payments
  for each row when (new.provider = 'test' and new.status = 'refund_pending')
  execute function public.on_test_refund();

-- ---- Deleting an account ----

create or replace function public.delete_my_account() returns void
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
  update public.reviews set author = 'Deleted user' where author_id = me;
  update public.complaints set author = 'Deleted user' where author_id = me;
  update public.studios set online = false, phone = '' where owner_id = me;
  delete from auth.users where id = me;
end $$;

revoke all on function
  public.refresh_standing(uuid),
  public.on_standing_change(),
  public.on_test_refund(),
  public.rate_studio(uuid, integer, text),
  public.file_complaint(text, text, uuid, uuid),
  public.answer_complaint(uuid, text),
  public.open_studios(date),
  public.review_studio(uuid, boolean, text),
  public.resubmit_studio(uuid)
from public, anon, authenticated;
grant execute on function
  public.rate_studio(uuid, integer, text),
  public.file_complaint(text, text, uuid, uuid),
  public.answer_complaint(uuid, text),
  public.open_studios(date),
  public.review_studio(uuid, boolean, text),
  public.resubmit_studio(uuid)
to authenticated;
