-- Booking rules and access rules. Every check raises an error when it fails.
\set ON_ERROR_STOP on
begin;

create schema t;
grant usage on schema t to public;
create function t.ok(pass boolean, what text) returns void language plpgsql as $$
begin
  if pass is not true then raise exception 'FAILED: %', what; end if;
  raise notice 'ok: %', what;
end $$;
-- Runs a statement that has to fail with this message or error code.
create function t.fails(statement text, expected text, what text) returns void
language plpgsql as $$
begin
  begin
    execute statement;
  exception when others then
    perform t.ok(sqlerrm = expected or sqlstate = expected, what || ' (' || sqlerrm || ')');
    return;
  end;
  raise exception 'FAILED, no error: %', what;
end $$;
create function t.login(who uuid) returns void language sql as
  $$ select set_config('request.jwt.claim.sub', coalesce(who::text, ''), true) $$;

\set alex   '''00000000-0000-0000-0000-00000000000a'''
\set bela   '''00000000-0000-0000-0000-00000000000b'''
\set habib  '''00000000-0000-0000-0000-00000000000c'''
\set other  '''00000000-0000-0000-0000-00000000000d'''
\set boss   '''00000000-0000-0000-0000-00000000000e'''
insert into auth.users (id, email, raw_user_meta_data) values
  (:alex, 'alex@example.com', '{"full_name": "Alex", "role": "artist"}'),
  (:bela, 'bela@example.com', '{"name": "Bela", "is_admin": true}'),
  (:habib, 'habib@example.com', '{"full_name": "Habib", "role": "manager"}'),
  (:other, 'other@example.com', '{"full_name": "Other", "role": "manager"}'),
  (:boss, 'boss@example.com', '{"full_name": "Boss"}');
update public.profiles set is_admin = true where id = :boss;
select t.ok((select role = 'artist' and not is_admin and full_name = 'Bela'
             from public.profiles where id = :bela),
            'sign-up cannot grant admin rights');

set local role authenticated;

-- ---- Studio approval ----
select t.login(:alex);
select t.fails($$insert into public.studios (owner_id, name, location, rate_per_shift)
  values (auth.uid(), 'Fake', 'Dhaka', 100)$$, '42501', 'an artist cannot register a studio');
select t.login(:habib);
insert into public.studios (owner_id, name, location, rate_per_shift)
  values (:habib, 'Audio Temple', 'Dhanmondi, Dhaka', 2400);
select id as studio from public.studios \gset
select t.ok((select approval = 'pending' from public.studios), 'a new studio waits for approval');
select t.fails($$update public.studios set approval = 'approved'$$, '42501', 'a manager cannot approve');
select t.fails(format('select public.review_studio(%L, true)', :'studio'), 'not_allowed',
  'a manager cannot use the admin function');
select t.login(:alex);
select t.ok(not exists (select 1 from public.studios), 'artists do not see it yet');
select t.fails(format($$select public.hold_shift(%L, current_date + 5, 'evening')$$, :'studio'),
  'studio_not_found', 'and cannot book it');
select t.login(:boss);
select t.ok(exists (select 1 from public.notifications where kind = 'studio_submitted'),
  'the admin is told about it');
select public.review_studio(:'studio', true);
select t.login(:habib);
select t.ok(exists (select 1 from public.notifications where kind = 'studio_approved'),
  'the manager hears about the approval');

-- ---- Holding a shift ----
select t.login(:alex);
select t.ok((select count(*) = 4 from public.day_shifts(:'studio', current_date + 5) where open),
  'all shifts are open');
select (public.hold_shift(:'studio', current_date + 5, 'evening')).id as first \gset
select t.ok((select status = 'hold' and total = 2500 and advance = 750
  and hold_expires_at between now() + interval '9 min' and now() + interval '11 min'
  from public.bookings where id = :'first'), 'the server sets price, advance and hold time');
select t.ok((public.hold_shift(:'studio', current_date + 5, 'evening')).id = :'first',
  'asking again returns the same hold');
select t.fails(format($$select public.hold_shift(%L, current_date - 1, 'evening')$$, :'studio'),
  'shift_taken', 'a past shift cannot be held');
select t.fails(format($$select public.hold_shift(%L, current_date + 200, 'evening')$$, :'studio'),
  'too_far_ahead', 'nor one far ahead');
select public.hold_shift(:'studio', current_date + 6, 'morning');
select public.hold_shift(:'studio', current_date + 6, 'evening');
select t.fails(format($$select public.hold_shift(%L, current_date + 6, 'night')$$, :'studio'),
  'too_many_holds', 'at most three unpaid holds');
select t.login(:bela);
select t.fails(format($$select public.hold_shift(%L, current_date + 5, 'evening')$$, :'studio'),
  'shift_taken', 'another artist cannot take a held shift');
select t.ok(not (select open from public.day_shifts(:'studio', current_date + 5) where slot = 'evening'),
  'and sees it as closed');
select t.ok(not exists (select 1 from public.bookings), 'but not who holds it');
select t.login(:habib);
select t.ok(not exists (select 1 from public.bookings), 'the studio does not see unpaid holds');
select t.fails(format($$select public.hold_shift(%L, current_date + 7, 'evening')$$, :'studio'),
  '42501', 'managers cannot book');

-- ---- Writing directly ----
select t.login(:alex);
select t.fails($$update public.bookings set status = 'confirmed'$$, '42501', 'bookings are read-only');
select t.fails($$insert into public.payments (booking_id, provider_payment_id, amount)
  values (gen_random_uuid(), 'x', 1)$$, '42501', 'payments are read-only');
select t.fails($$select public.confirm_payment('x', 'x', 1)$$, '42501', 'the app cannot confirm a payment');
select t.fails($$select public.notify_user(auth.uid(), 'booking_confirmed', 'x', 'x')$$, '42501',
  'or send notifications');
select t.fails($$update public.profiles set is_admin = true$$, '42501', 'or become admin');
select t.fails($$update public.profiles set role = 'manager'$$, '42501', 'or change role');

-- ---- Paying ----
set local role service_role;
insert into public.payments (booking_id, provider_payment_id, amount) values (:'first', 'PAY1', 750);
select t.fails($$select public.confirm_payment('PAY1', 'TRX1', 1)$$, 'wrong_amount', 'the amount has to match');
select t.ok(public.confirm_payment('PAY1', 'TRX1', 750) = 'confirmed', 'a payment confirms at once');
select t.ok(public.confirm_payment('PAY1', 'TRX1', 750) = 'confirmed', 'twice is harmless');
set local role authenticated;
select t.login(:habib);
select t.ok((select count(*) = 1 from public.notifications where kind = 'booking_confirmed'),
  'the manager is notified once');
select t.ok((select count(*) = 1 from public.bookings), 'and sees the booking');
select t.ok(not exists (select 1 from public.booking_codes), 'but not its code');
select t.login(:other);
select t.ok(not exists (select 1 from public.bookings), 'other managers see nothing');
select t.ok(not exists (select 1 from public.payments), 'nor its payment');

-- ---- A studio that goes offline ----
select t.login(:habib);
update public.studios set online = false;
select t.login(:alex);
select t.ok(exists (select 1 from public.studios), 'artists still see an offline studio they booked');
select t.login(:bela);
select t.ok(not exists (select 1 from public.studios), 'others do not');
select t.login(:habib);
update public.studios set online = true;

-- ---- A payment that arrives late ----
set local role postgres;
select id as late from public.bookings where day = current_date + 6 and slot = 'morning' \gset
select id as lost from public.bookings where day = current_date + 6 and slot = 'evening' \gset
update public.bookings set hold_expires_at = now() - interval '1 min' where id in (:'late', :'lost');
insert into public.payments (booking_id, provider_payment_id, amount)
  values (:'late', 'PAY2', 750), (:'lost', 'PAY3', 750);
set local role authenticated;
select t.login(:bela);
select t.ok((public.hold_shift(:'studio', current_date + 6, 'evening')).status = 'hold',
  'an expired hold is free for others');
set local role service_role;
select public.expire_holds();
select t.ok(public.payment_wanted('PAY2') and not public.payment_wanted('PAY3'),
  'money is only taken while the shift is free');
select t.ok(public.confirm_payment('PAY2', 'TRX2', 750) = 'confirmed',
  'a late payment still counts while the shift is free');
select t.ok(public.confirm_payment('PAY3', 'TRX3', 750) = 'expired', 'but not once it is gone');
select t.ok((select status = 'refund_pending' and trx_id = 'TRX3' from public.payments
  where provider_payment_id = 'PAY3'), 'then the money goes back');

-- ---- Cancelling ----
set local role authenticated;
select t.login(:bela);
select t.fails(format('select public.cancel_booking(%L)', :'first'), 'booking_not_found',
  'strangers cannot cancel');
select t.login(:alex);
select t.ok(public.cancel_booking(:'late'), 'cancelling early refunds');
select t.ok((select status = 'refund_pending' from public.payments where booking_id = :'late'),
  'the refund is queued');
select t.ok((public.hold_shift(:'studio', current_date + 6, 'morning')).status = 'hold',
  'the shift can be booked again');
select t.login(:habib);
select t.ok(exists (select 1 from public.notifications where kind = 'booking_cancelled'),
  'the manager is told');
-- Make "now" fall within 24 hours by moving a booking to a shift that soon starts.
set local role postgres;
create temp table soon as
  select d::date as day, s.slot from generate_series(current_date, current_date + 2, '1 day') d
  cross join unnest(enum_range(null::public.shift_slot)) s (slot)
  where public.slot_start(d::date, s.slot) between now() + interval '1 min' and now() + interval '23 h'
  order by public.slot_start(d::date, s.slot) limit 1;
insert into public.bookings (id, reference, studio_id, artist_id, artist_name, studio_name, room,
  day, slot, status, session_fee, platform_fee, advance)
select '00000000-0000-0000-0000-0000000000f1', 'JC-SOON', :'studio', :alex, 'Alex', 'Audio Temple',
  'Room A', day, slot, 'confirmed', 2400, 100, 750 from soon;
insert into public.payments (booking_id, provider_payment_id, amount, status)
  values ('00000000-0000-0000-0000-0000000000f1', 'PAY4', 750, 'paid');
savepoint before_cancel;
set local role authenticated;
select t.login(:alex);
select t.ok(not public.cancel_booking('00000000-0000-0000-0000-0000000000f1'), 'no refund within 24 hours');
select t.ok((select status = 'paid' from public.payments
  where booking_id = '00000000-0000-0000-0000-0000000000f1'), 'the studio keeps the advance');
rollback to before_cancel;
set local role authenticated;
select t.login(:habib);
select t.ok(public.cancel_booking('00000000-0000-0000-0000-0000000000f1'), 'a studio cancelling always refunds');
select t.login(:alex);
select t.ok(exists (select 1 from public.notifications where kind = 'booking_cancelled'), 'and the artist is told');

-- ---- At the desk ----
select code as code from public.booking_codes where booking_id = :'first' \gset
select t.ok(:'code' ~ '^AUTH-[A-Z2-9]{6}$', 'the artist sees the code');
select t.login(:other);
select t.ok(not exists (select 1 from public.verify_code(:'code')), 'another studio cannot use it');
select t.login(:habib);
select t.ok((select id = :'first' from public.verify_code(lower(:'code'))), 'the studio can check it');
select t.fails(format('select public.start_session(%L, %L)', :'first', 'AUTH-000000'), 'wrong_code',
  'no session without the code');
select t.fails(format('select public.complete_session(%L)', :'first'), 'not_in_progress', 'nor an early finish');
select t.fails(format('select public.start_session(%L, %L)', :'first', :'code'), 'not_today', 'nor on another day');
set local role postgres;
update public.bookings set day = (now() at time zone 'Asia/Dhaka')::date where id = :'first';
set local role authenticated;
select public.start_session(:'first', :'code');
select public.mark_desk_paid(:'first');
select t.ok((select status = 'in_progress' and desk_paid_at is not null from public.bookings
  where id = :'first'), 'checked in and paid');
select public.complete_session(:'first');

-- ---- Payout ----
select t.ok(public.payout_balance(:'studio') = 650, 'the studio is owed the advance without the fee');
select t.fails(format('select public.request_payout(%L)', :'studio'), 'no_payout_account', 'needs an account');
insert into public.payout_accounts values (:habib, 'Habib', '01700000000');
select t.ok(public.request_payout(:'studio') = 650, 'requests it');
select t.fails(format('select public.request_payout(%L)', :'studio'), 'nothing_to_pay', 'only once');
select t.login(:other);
select t.ok(public.payout_balance(:'studio') is null, 'others cannot see the balance');
select t.ok(not exists (select 1 from public.payout_accounts), 'nor the account');

-- ---- Shift settings ----
select t.fails(format($$select public.save_shifts(%L, current_date + 8, '{"night": "unavailable"}', false)$$,
  :'studio'), 'not_allowed', 'only the owner sets shifts');
select t.login(:habib);
select public.save_shifts(:'studio', current_date + 8, '{"night": "unavailable"}', true);
select public.save_shifts(:'studio', current_date + 15, '{"night": "active"}', false);
select t.login(:alex);
select t.ok(not (select open from public.day_shifts(:'studio', current_date + 8) where slot = 'night'), 'closed weekly');
select t.ok(not (select open from public.day_shifts(:'studio', current_date + 22) where slot = 'night'), 'also later');
select t.ok((select open from public.day_shifts(:'studio', current_date + 15) where slot = 'night'), 'a single day wins');

select t.ok((select count(*) = 1 from public.open_shifts(:'studio', current_date + 8, 14) where slot = 'night'
  and day = current_date + 15) and not exists (select 1 from public.open_shifts(:'studio', current_date + 8, 14)
  where slot = 'night' and day = current_date + 8), 'the same over several days');
select t.fails('select public.become_manager()', 'not_allowed', 'an artist with bookings stays an artist');
select t.login(:bela);

-- ---- Reminders ----
set local role postgres;
-- Depending on the hour, the first booking has the same shift by now.
update public.bookings set day = day - 7 where id = :'first';
update public.bookings set status = 'confirmed', cancelled_at = null where reference = 'JC-SOON';
select (public.slot_start(day, slot) - now() <= interval '2 hours')::int as due
  from public.bookings where reference = 'JC-SOON' \gset
select t.ok(public.send_reminders() = :due, 'reminds only within two hours');
select t.ok(public.send_reminders() = 0, 'and once');

-- ---- Refunds and pushes are handed out once ----
select t.ok((select count(*) > 0 from public.claim_refunds()), 'waiting refunds are handed out');
select t.ok((select count(*) = 0 from public.claim_refunds()), 'but not twice');
insert into public.device_tokens (token, user_id) values ('habib-phone', :habib);
select t.ok((select count(*) > 0 and bool_and(token = 'habib-phone') from public.claim_pushes()),
  'pushes go to the manager''s phone');
select t.ok((select count(*) = 0 from public.claim_pushes()), 'once');
delete from public.device_tokens;

-- ---- Devices ----
set local role authenticated;
select t.login(:alex);
select public.register_device('a-token-that-is-long-enough');
select t.login(:bela);
select public.register_device('a-token-that-is-long-enough');
set local role postgres;
select t.ok((select user_id = :bela from public.device_tokens), 'a phone belongs to the last person signed in');

-- ---- Ratings and popularity ----
set local role authenticated;
select t.login(:bela);
select t.fails(format('select public.rate_studio(%L, 5, null)', :'first'), 'booking_not_found', 'only the artist of a session rates it');
select t.login(:alex);
select t.fails($$select public.rate_studio('00000000-0000-0000-0000-0000000000f1', 5, '')$$, 'not_completed', 'and only afterwards');
select t.fails(format($$select public.rate_studio(%L, 6, '')$$, :'first'), 'invalid_input', 'with one to five stars');
select t.fails($$insert into public.reviews (studio_id, author, rating) select id, 'x', 5 from public.studios$$, '42501', 'never directly');
select popularity as before from public.studios where id = :'studio' \gset
select public.rate_studio(:'first', 5, ' Great room ');
select t.ok((select rating = 5 and review_count = 1 and popularity > :before from public.studios where id = :'studio'), 'a good rating lifts the studio');
select public.rate_studio(:'first', 2, 'Changed my mind');
select t.ok((select rating = 2 and review_count = 1 and popularity < :before from public.studios where id = :'studio'), 'it can be changed, and counts once');
select t.fails('select author_id from public.reviews', '42501', 'the account behind a rating stays hidden');
select t.login(:habib);
select t.ok((select count(*) = 1 from public.notifications where kind = 'studio_reviewed'), 'the manager hears about it once');
select t.fails($$update public.studios set popularity = 100$$, '42501', 'but cannot change the popularity');
select t.fails($$update public.studios set is_dummy = true$$, '42501', 'nor make it a dummy');
update public.studios set latitude = 23.8, longitude = 90.4;
select t.fails($$update public.studios set latitude = null$$, '23514', 'a location is complete or empty');
set local role postgres;
select popularity as before from public.studios where id = :'studio' \gset
insert into public.bookings (reference, studio_id, artist_name, studio_name, room, day, slot, status, session_fee, platform_fee, advance)
  values ('JC-POPULAR', :'studio', 'X', 'Y', 'Z', current_date - 40, 'morning', 'completed', 100, 100, 60);
select t.ok((select popularity > :before from public.studios where id = :'studio'), 'more bookings make it more popular');
delete from public.bookings where reference = 'JC-POPULAR';
select t.ok((select popularity = :before from public.studios where id = :'studio'), 'fewer bookings less');

-- ---- Missed sessions ----
set local role authenticated;
select t.login(:habib);
select public.payout_balance(:'studio') as before \gset
set local role postgres;
insert into public.bookings (id, reference, studio_id, artist_name, studio_name, room, day, slot, status, session_fee, platform_fee, advance, confirmed_at)
  values ('00000000-0000-0000-0000-0000000000e1', 'JC-MISSED', :'studio', 'X', 'Y', 'Z', current_date - 41, 'morning', 'confirmed', 2400, 100, 750, now()),
         ('00000000-0000-0000-0000-0000000000e2', 'JC-PLAYING', :'studio', 'X', 'Y', 'Z', current_date - 41, 'evening', 'in_progress', 2400, 100, 750, now()),
         ('00000000-0000-0000-0000-0000000000e3', 'JC-AHEAD', :'studio', 'X', 'Y', 'Z', current_date + 41, 'evening', 'confirmed', 2400, 100, 750, now()),
         ('00000000-0000-0000-0000-0000000000e4', 'JC-UNPAID', :'studio', 'X', 'Y', 'Z', current_date + 42, 'evening', 'expired', 2400, 100, 750, null);
insert into public.payments (booking_id, provider_payment_id, amount, status)
  values ('00000000-0000-0000-0000-0000000000e1', 'MISSED', 750, 'paid');
select t.ok(public.expire_holds() = 1, 'a session that nobody started expires');
select t.ok((select array_agg(reference order by reference) = '{JC-MISSED,JC-UNPAID}' from public.bookings
  where status = 'expired' and reference in ('JC-MISSED', 'JC-PLAYING', 'JC-AHEAD', 'JC-UNPAID')), 'not one that runs or is ahead');
set local role authenticated;
select t.login(:habib);
select t.ok((select count(*) = 1 from public.bookings where reference in ('JC-MISSED', 'JC-UNPAID')), 'the studio sees the missed one, not an unpaid hold');
select t.ok(public.payout_balance(:'studio') = :before + 650, 'and keeps its advance');
set local role postgres;
delete from public.payments where provider_payment_id = 'MISSED';
delete from public.bookings where reference in ('JC-MISSED', 'JC-PLAYING', 'JC-AHEAD', 'JC-UNPAID');

-- ---- Session notes ----
set local role authenticated;
select t.login(:alex);
insert into public.session_notes (booking_id, body) values (:'first', 'Slower intro');
insert into public.session_notes (booking_id, body) values (:'first', 'Faster intro')
  on conflict (booking_id) do update set body = excluded.body;
select t.ok((select body = 'Faster intro' from public.session_notes), 'an artist keeps notes of a session');
select t.login(:bela);
select t.fails(format('insert into public.session_notes (booking_id) values (%L)', :'first'), '42501', 'not of one of somebody else');
select t.login(:habib);
select t.ok(not exists (select 1 from public.session_notes), 'the studio does not see them');

-- ---- Complaints ----
select t.login(:alex);
select public.file_complaint('booking', 'The amp was broken', null, :'first');
select t.ok((select studio_id = :'studio' and author = 'Alex' and resolved_at is null from public.complaints), 'a complaint names the studio of the booking');
select t.fails($$select public.answer_complaint((select id from public.complaints), 'x')$$, 'not_allowed', 'only an admin answers');
select t.login(:bela);
select t.ok(not exists (select 1 from public.complaints), 'others do not see it');
select t.fails(format($$select public.file_complaint('booking', 'x', null, %L)$$, :'first'), 'booking_not_found', 'nor complain about the booking');
select public.file_complaint('app', 'It is slow') from generate_series(1, 10);
select t.fails($$select public.file_complaint('app', 'Again')$$, 'too_many_complaints', 'ten a day are enough');
select t.login(:habib);
select t.ok(not exists (select 1 from public.complaints), 'the studio does not see it');
select t.login(:boss);
select t.ok(exists (select 1 from public.notifications where kind = 'complaint_filed'), 'the admin is told');
select t.ok((select count(*) = 11 from public.complaints), 'and sees all');
select public.answer_complaint((select id from public.complaints where topic = 'booking'), 'The studio fixed it.');
select t.login(:alex);
select t.ok((select reply = 'The studio fixed it.' and resolved_at is not null from public.complaints), 'the artist reads the answer');
select t.ok(exists (select 1 from public.notifications where kind = 'complaint_answered'), 'and is told about it');

-- ---- Admin panel ----
select t.ok((select count(*) = 1 from public.profiles), 'people see only their own profile');
select t.login(:boss);
select t.ok((select count(*) = 5 from public.profiles), 'an admin sees who owns a studio');
select public.review_studio(:'studio', false, 'Add a photo');
select t.login(:habib);
select t.ok((select body = 'Add a photo' from public.notifications where kind = 'studio_rejected'), 'the manager reads the reason');
select t.ok((select review_note = 'Add a photo' from public.studios), 'also on the studio');
select t.login(:bela);
select t.ok(not exists (select 1 from public.open_studios(current_date + 6)), 'nobody books a studio that was turned down');
select t.fails(format('select public.resubmit_studio(%L)', :'studio'), 'not_allowed', 'only the owner asks again');
select t.login(:habib);
select public.resubmit_studio(:'studio');
select t.ok((select approval = 'pending' from public.studios), 'the studio waits again');
select t.login(:boss);
select t.ok((select count(*) = 2 from public.notifications where kind = 'studio_submitted' and body like 'Audio Temple%'), 'the admin is told again');
select public.review_studio(:'studio', true);
select t.login(:bela);
select t.ok((select count(*) = 4 from public.open_studios(current_date + 10) where studio = :'studio'), 'open shifts of all studios on a day');

-- ---- Test payments ----
set local role postgres;
insert into public.payments (booking_id, provider, provider_payment_id, amount, status)
  values (:'first', 'test', 'TEST-1', 60, 'paid');
update public.payments set status = 'refund_pending' where provider_payment_id = 'TEST-1';
select t.ok((select status = 'refunded' and refunded_at is not null from public.payments where provider_payment_id = 'TEST-1'), 'a test payment is refunded at once');
delete from public.payments where provider_payment_id = 'TEST-1';

-- ---- Deleting an account ----
set local role authenticated;
select t.login(:alex);
select t.fails('select public.delete_my_account()', 'has_upcoming_bookings', 'not with a booking ahead');
select t.ok(public.cancel_booking('00000000-0000-0000-0000-0000000000f1') is not null, 'after cancelling');
select public.delete_my_account();
set local role postgres;
select t.ok(not exists (select 1 from public.profiles where id = :alex), 'the profile is gone');
select t.ok((select artist_name = 'Deleted user' and artist_id is null from public.bookings
  where id = :'first'), 'the booking stays without the name');
select t.ok(exists (select 1 from public.payments where booking_id = :'first'), 'and so does the payment');
select t.ok((select author = 'Deleted user' from public.reviews where booking_id = :'first'), 'and the rating, without the name');

-- ---- Signed out ----
set local role anon;
select t.login(null);
select t.fails('select * from public.studios', '42501', 'signed-out visitors read nothing');
select t.fails('select public.delete_my_account()', '42501', 'and call nothing');
rollback;
