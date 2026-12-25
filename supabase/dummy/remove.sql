-- Removes every dummy studio and account, with all their bookings, before real
-- studios join. Real accounts stay, but lose what they booked at a dummy
-- studio. Run it once in the Supabase SQL editor.
begin;

create temporary table dummy_users on commit drop as
  select id from auth.users where raw_app_meta_data @> '{"dummy": true}';
create temporary table dummy_studios on commit drop as
  select id from public.studios where is_dummy;
create temporary table dummy_bookings on commit drop as
  select id from public.bookings
  where studio_id in (select id from dummy_studios)
     or artist_id in (select id from dummy_users);

delete from public.complaints
where booking_id in (select id from dummy_bookings)
   or studio_id in (select id from dummy_studios)
   or author_id in (select id from dummy_users);
delete from public.payments where booking_id in (select id from dummy_bookings);
delete from public.payout_requests where studio_id in (select id from dummy_studios);
delete from public.bookings where id in (select id from dummy_bookings);
delete from public.studios where id in (select id from dummy_studios);
delete from auth.users where id in (select id from dummy_users);

commit;
