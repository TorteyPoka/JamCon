-- JamCon tables. Money is whole taka. Session times are Asia/Dhaka.

create type public.user_role as enum ('artist', 'manager');
create type public.shift_slot as enum ('morning', 'afternoon', 'evening', 'night');
create type public.studio_approval as enum ('pending', 'approved', 'rejected');
create type public.shift_status as enum ('available', 'active', 'unavailable');
create type public.booking_status as enum (
  'hold', 'confirmed', 'in_progress', 'completed', 'cancelled', 'expired'
);
create type public.payment_status as enum (
  'created', 'paid', 'failed', 'refund_pending', 'refunded'
);

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  role public.user_role not null default 'artist',
  is_admin boolean not null default false,
  full_name text not null default '' check (char_length(full_name) <= 80),
  phone text not null default '' check (char_length(phone) <= 30),
  photo_path text,
  notifications jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create table public.studios (
  id uuid primary key default gen_random_uuid(),
  -- Null once the owner has deleted their account.
  owner_id uuid unique references public.profiles on delete set null,
  approval public.studio_approval not null default 'pending',
  online boolean not null default true,
  name text not null check (char_length(name) between 1 and 80),
  location text not null check (char_length(location) between 1 and 120),
  address text not null default '',
  landmark text not null default '',
  phone text not null default '',
  description text not null default '' check (char_length(description) <= 2000),
  room text not null default 'Room A',
  rate_per_shift integer not null check (rate_per_shift between 1 and 1000000),
  shifts public.shift_slot[] not null
    default array['morning', 'afternoon', 'evening', 'night']::public.shift_slot[],
  facilities jsonb not null default '{}',
  rating numeric(2, 1) not null default 0 check (rating between 0 and 5),
  review_count integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.studio_photos (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios on delete cascade,
  path text not null,
  position integer not null default 0,
  created_at timestamptz not null default now()
);
create index on public.studio_photos (studio_id, position);

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios on delete cascade,
  author text not null,
  rating integer not null check (rating between 1 and 5),
  body text not null default '',
  created_at timestamptz not null default now()
);
create index on public.reviews (studio_id, created_at desc);

-- A manager's setting for one date, or for every such weekday (1 = Monday).
-- The date wins over the weekday.
create table public.shift_settings (
  id bigint generated always as identity primary key,
  studio_id uuid not null references public.studios on delete cascade,
  day date,
  weekday smallint check (weekday between 1 and 7),
  slot public.shift_slot not null,
  status public.shift_status not null,
  check (num_nonnulls(day, weekday) = 1)
);
create unique index on public.shift_settings (studio_id, day, slot)
  where day is not null;
create unique index on public.shift_settings (studio_id, weekday, slot)
  where weekday is not null;

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  reference text not null unique,
  studio_id uuid not null references public.studios on delete restrict,
  -- Null once the artist has deleted their account.
  artist_id uuid references public.profiles on delete set null,
  artist_name text not null,
  artist_photo text,
  studio_name text not null,
  room text not null,
  day date not null,
  slot public.shift_slot not null,
  status public.booking_status not null default 'hold',
  session_fee integer not null check (session_fee > 0),
  platform_fee integer not null check (platform_fee >= 0),
  total integer generated always as (session_fee + platform_fee) stored,
  advance integer not null check (advance > 0),
  hold_expires_at timestamptz,
  confirmed_at timestamptz,
  cancelled_at timestamptz,
  cancelled_by public.user_role,
  desk_paid_at timestamptz,
  reminded_at timestamptz,
  created_at timestamptz not null default now(),
  check ((status = 'hold') = (hold_expires_at is not null))
);
-- Two artists can never hold the same shift, whatever the app does.
create unique index bookings_one_per_shift
  on public.bookings (studio_id, day, slot)
  where status in ('hold', 'confirmed', 'in_progress', 'completed');
create index on public.bookings (artist_id, day);

-- Kept apart so that a studio cannot read a code, only check one.
create table public.booking_codes (
  booking_id uuid primary key references public.bookings on delete cascade,
  code text not null unique
);

create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings on delete restrict,
  provider text not null default 'bkash',
  provider_payment_id text not null unique,
  trx_id text unique,
  amount integer not null check (amount > 0),
  status public.payment_status not null default 'created',
  refund_trx_id text,
  refund_reason text,
  refund_tried_at timestamptz,
  created_at timestamptz not null default now(),
  paid_at timestamptz,
  refunded_at timestamptz
);
create index on public.payments (booking_id);
create index on public.payments (created_at) where status = 'refund_pending';

create table public.payout_accounts (
  manager_id uuid primary key references public.profiles on delete cascade,
  holder text not null,
  number text not null
);

create table public.payout_requests (
  id uuid primary key default gen_random_uuid(),
  studio_id uuid not null references public.studios on delete restrict,
  amount integer not null check (amount > 0),
  requested_at timestamptz not null default now(),
  paid_at timestamptz
);
create unique index payout_requests_one_open
  on public.payout_requests (studio_id) where paid_at is null;

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles on delete cascade,
  kind text not null check (
    kind in ('booking_confirmed', 'booking_cancelled', 'session_reminder',
             'studio_approved', 'studio_rejected', 'studio_submitted')
  ),
  booking_id uuid references public.bookings on delete cascade,
  title text not null,
  body text not null,
  created_at timestamptz not null default now(),
  read_at timestamptz,
  pushed_at timestamptz
);
create index on public.notifications (user_id, created_at desc);
create index on public.notifications (created_at) where pushed_at is null;

create table public.device_tokens (
  token text primary key,
  user_id uuid not null references public.profiles on delete cascade,
  updated_at timestamptz not null default now()
);
create index on public.device_tokens (user_id);

create table public.bookmarks (
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  studio_id uuid not null references public.studios on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, studio_id)
);

create table public.studio_views (
  user_id uuid not null default auth.uid() references public.profiles on delete cascade,
  studio_id uuid not null references public.studios on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (user_id, studio_id)
);

create table public.jam_notes (
  user_id uuid primary key default auth.uid() references public.profiles on delete cascade,
  lines text[] not null default '{}' check (cardinality(lines) <= 200),
  updated_at timestamptz not null default now()
);

-- Access tokens of outside services, shared between the edge functions.
create table public.service_tokens (
  name text primary key,
  token text not null,
  expires_at timestamptz not null
);
