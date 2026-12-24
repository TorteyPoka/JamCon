-- Nothing is reachable unless it is granted here.

revoke all on all tables in schema public from anon, authenticated;
revoke all on all functions in schema public from public, anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;
grant all on all tables in schema public to service_role;
grant execute on all functions in schema public to service_role;

alter table public.profiles enable row level security;
alter table public.studios enable row level security;
alter table public.studio_photos enable row level security;
alter table public.reviews enable row level security;
alter table public.shift_settings enable row level security;
alter table public.bookings enable row level security;
alter table public.booking_codes enable row level security;
alter table public.payments enable row level security;
alter table public.payout_accounts enable row level security;
alter table public.payout_requests enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.bookmarks enable row level security;
alter table public.studio_views enable row level security;
alter table public.jam_notes enable row level security;
alter table public.service_tokens enable row level security;

-- Used inside the policies below.
grant execute on function public.is_admin(), public.owns_studio(uuid) to authenticated;

-- Profiles: only your own. Role and admin rights are not editable.
grant select on public.profiles to authenticated;
grant update (full_name, phone, photo_path, notifications) on public.profiles to authenticated;
create policy "own profile" on public.profiles for select to authenticated
  using (id = (select auth.uid()));
create policy "edit own profile" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Studios: artists see approved ones that are online.
grant select on public.studios to authenticated;
grant insert (name, location, address, landmark, phone, description, room,
              rate_per_shift, shifts, facilities, owner_id)
  on public.studios to authenticated;
grant update (name, location, address, landmark, phone, description, room,
              rate_per_shift, shifts, facilities, online)
  on public.studios to authenticated;
create policy "see studios" on public.studios for select to authenticated using (
  (approval = 'approved' and online)
  or owner_id = (select auth.uid())
  or (select public.is_admin())
  or exists (select 1 from public.bookings b
             where b.studio_id = studios.id and b.artist_id = (select auth.uid())));
create policy "register own studio" on public.studios for insert to authenticated
  with check (owner_id = (select auth.uid()) and exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'manager'));
create policy "edit own studio" on public.studios for update to authenticated
  using (owner_id = (select auth.uid())) with check (owner_id = (select auth.uid()));

-- Photos and reviews follow the studio's visibility.
grant select, insert, delete on public.studio_photos to authenticated;
create policy "see photos" on public.studio_photos for select to authenticated
  using (exists (select 1 from public.studios s where s.id = studio_id));
create policy "add own photos" on public.studio_photos for insert to authenticated
  with check (public.owns_studio(studio_id));
create policy "remove own photos" on public.studio_photos for delete to authenticated
  using (public.owns_studio(studio_id));

grant select on public.reviews to authenticated;
create policy "see reviews" on public.reviews for select to authenticated
  using (exists (select 1 from public.studios s where s.id = studio_id));

grant select on public.shift_settings to authenticated;
create policy "own shift settings" on public.shift_settings for select to authenticated
  using (public.owns_studio(studio_id));

-- Bookings: read by the artist and, once paid, by the studio.
grant select on public.bookings, public.booking_codes, public.payments to authenticated;
create policy "own bookings" on public.bookings for select to authenticated using (
  artist_id = (select auth.uid())
  or (status not in ('hold', 'expired') and public.owns_studio(studio_id)));
create policy "own codes" on public.booking_codes for select to authenticated
  using (exists (select 1 from public.bookings b
                 where b.id = booking_id and b.artist_id = (select auth.uid())));
create policy "own payments" on public.payments for select to authenticated
  using (exists (select 1 from public.bookings b where b.id = booking_id));

grant select, insert, update on public.payout_accounts to authenticated;
create policy "own payout account" on public.payout_accounts for all to authenticated
  using (manager_id = (select auth.uid())) with check (manager_id = (select auth.uid()));

grant select on public.payout_requests to authenticated;
create policy "own payout requests" on public.payout_requests for select to authenticated
  using (public.owns_studio(studio_id));

grant select, update (read_at) on public.notifications to authenticated;
create policy "own notifications" on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy "read own notifications" on public.notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

grant select, insert, update, delete on public.bookmarks, public.studio_views,
  public.jam_notes to authenticated;
create policy "own bookmarks" on public.bookmarks for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own views" on public.studio_views for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own notes" on public.jam_notes for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- A phone changes hands when another person signs in on it, so tokens are
-- registered through a function and never read by the app.
create function public.register_device(device text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or char_length(device) not between 20 and 4096 then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  insert into public.device_tokens (token, user_id) values (device, auth.uid())
  on conflict (token) do update set user_id = excluded.user_id, updated_at = now();
end $$;
create function public.unregister_device(device text) returns void
language sql security definer set search_path = '' as $$
  delete from public.device_tokens where token = device and user_id = auth.uid()
$$;
revoke all on function public.register_device(text), public.unregister_device(text)
  from public, anon;

grant execute on function
  public.register_device(text),
  public.unregister_device(text),
  public.review_studio(uuid, boolean),
  public.become_manager(),
  public.day_shifts(uuid, date),
  public.open_shifts(uuid, date, integer),
  public.save_shifts(uuid, date, jsonb, boolean),
  public.hold_shift(uuid, date, public.shift_slot),
  public.release_hold(uuid),
  public.cancel_booking(uuid),
  public.verify_code(text),
  public.start_session(uuid, text),
  public.mark_desk_paid(uuid),
  public.complete_session(uuid),
  public.payout_balance(uuid),
  public.request_payout(uuid),
  public.delete_my_account()
to authenticated;
