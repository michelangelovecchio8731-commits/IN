-- Trips, concierge matching records, requests, conversations, options, bookings, ratings.

create table public.trips (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  city_id uuid not null references public.cities (id),
  -- Local dates in the city's timezone.
  starts_on date not null,
  ends_on date not null,
  purpose public.trip_purpose not null default 'leisure',
  travelling_with public.travelling_with not null default 'solo',
  party_size smallint not null default 1 check (party_size between 1 and 50),
  notes text,
  status public.trip_status not null default 'upcoming',
  city_concierge_id uuid references public.staff (profile_id) on delete set null,
  -- Read-only companion link: random token, stops working a week after the trip.
  share_token text unique check (share_token is null or length(share_token) >= 32),
  share_expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_on >= starts_on),
  check (ends_on - starts_on <= 180)
);
create index trips_member_idx on public.trips (member_id, starts_on);
create index trips_city_dates_idx on public.trips (city_id, starts_on, ends_on);
create index trips_concierge_idx on public.trips (city_concierge_id);
create trigger trips_touch before update on public.trips
  for each row execute function app.touch_updated_at();

-- Every matching decision, with every candidate's features and score, so managers
-- can see why, and ratings can later become training data.
create table public.concierge_assignments (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  staff_id uuid not null references public.staff (profile_id),
  status public.assignment_status not null default 'active',
  method public.assignment_method not null,
  score real,
  breakdown jsonb not null default '{}' check (jsonb_typeof(breakdown) = 'object'),
  candidates jsonb not null default '[]' check (jsonb_typeof(candidates) = 'array'),
  config_id uuid references public.algorithm_configs (id),
  assigned_by uuid references public.staff (profile_id) on delete set null,
  reason text,
  created_at timestamptz not null default now(),
  ended_at timestamptz
);
create unique index concierge_assignments_one_active on public.concierge_assignments (trip_id)
  where status = 'active';
create index concierge_assignments_staff_idx on public.concierge_assignments (staff_id);

-- A member asking for a different concierge. Hidden from the current concierge.
create table public.concierge_change_requests (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips (id) on delete cascade,
  member_id uuid not null references public.members (profile_id) on delete cascade,
  from_staff_id uuid references public.staff (profile_id) on delete set null,
  reason text,
  status public.change_request_status not null default 'open',
  resolved_by uuid references public.staff (profile_id) on delete set null,
  resolved_at timestamptz,
  new_assignment_id uuid references public.concierge_assignments (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index concierge_change_requests_trip_idx on public.concierge_change_requests (trip_id);
create trigger concierge_change_requests_touch before update on public.concierge_change_requests
  for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------
-- Requests. Every conversation is a request: the concierge card's Message button
-- opens the trip's standing conversation (is_conversation = true).
-- ---------------------------------------------------------------------------
create table public.requests (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  trip_id uuid references public.trips (id) on delete set null,
  city_id uuid references public.cities (id),
  venue_id uuid references public.venues (id) on delete set null,
  is_conversation boolean not null default false,
  type public.request_type,
  title text not null default '',
  body text check (body is null or length(body) <= 4000),
  desired_at timestamptz,
  desired_date date,
  timezone text not null default 'UTC' check (app.is_valid_timezone(timezone)),
  party_size smallint check (party_size between 1 and 50),
  budget_level smallint check (budget_level between 1 and 4),
  budget_note text,
  flexibility public.flexibility,
  status public.request_status not null default 'new',
  assignee_id uuid references public.staff (profile_id) on delete set null,
  first_response_due_at timestamptz,
  resolution_due_at timestamptz,
  first_response_at timestamptz,
  last_message_at timestamptz,
  closed_at timestamptz,
  unfulfilled_reason text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index requests_member_idx on public.requests (member_id, last_message_at desc);
create index requests_queue_idx on public.requests (city_id, status, created_at);
create index requests_assignee_idx on public.requests (assignee_id, status);
create index requests_trip_idx on public.requests (trip_id);
create unique index requests_one_open_conversation on public.requests (
  member_id, coalesce(trip_id, '00000000-0000-0000-0000-000000000000'::uuid)
) where is_conversation and status in ('new', 'in_progress', 'options_sent', 'confirmed');
create trigger requests_touch before update on public.requests
  for each row execute function app.touch_updated_at();

create table public.request_events (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  actor_id uuid references public.profiles (id) on delete set null,
  from_status public.request_status,
  to_status public.request_status not null,
  note text,
  created_at timestamptz not null default now()
);
create index request_events_request_idx on public.request_events (request_id, created_at);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  sender_id uuid references public.profiles (id) on delete set null,
  kind public.message_kind not null default 'text',
  body text check (body is null or length(body) <= 4000),
  booking_id uuid,
  -- Staff-only notes inside the conversation. Never visible to the member.
  internal boolean not null default false,
  created_at timestamptz not null default now(),
  check (kind <> 'text' or length(btrim(coalesce(body, ''))) > 0)
);
create index messages_request_idx on public.messages (request_id, created_at);

create table public.request_reads (
  request_id uuid not null references public.requests (id) on delete cascade,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  last_read_at timestamptz not null default now(),
  primary key (request_id, profile_id)
);

-- The 1–3 option cards a concierge sends for the member to tap.
create table public.request_options (
  id uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  message_id uuid references public.messages (id) on delete set null,
  position smallint not null check (position between 1 and 3),
  venue_id uuid references public.venues (id) on delete set null,
  title text not null,
  description text,
  starts_at timestamptz,
  timezone text not null default 'UTC' check (app.is_valid_timezone(timezone)),
  price_note text,
  image_path text,
  hold_until timestamptz,
  status public.option_status not null default 'offered',
  selected_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index request_options_request_idx on public.request_options (request_id, position);
create unique index request_options_message_position on public.request_options (message_id, position)
  where message_id is not null;
create trigger request_options_touch before update on public.request_options
  for each row execute function app.touch_updated_at();

-- Confirmed plans. Everything the member needs to just show up.
create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  request_id uuid references public.requests (id) on delete set null,
  trip_id uuid references public.trips (id) on delete set null,
  city_id uuid not null references public.cities (id),
  venue_id uuid references public.venues (id) on delete set null,
  option_id uuid references public.request_options (id) on delete set null,
  title text not null,
  starts_at timestamptz not null,
  ends_at timestamptz,
  timezone text not null check (app.is_valid_timezone(timezone)),
  address text,
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  name_on_list text,
  party_size smallint check (party_size between 1 and 50),
  onsite_contact_name text,
  onsite_contact_phone text,
  dress_code text,
  cancellation_terms text,
  note text,
  status public.booking_status not null default 'confirmed',
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at > starts_at)
);
create index bookings_member_idx on public.bookings (member_id, starts_at);
create index bookings_trip_idx on public.bookings (trip_id, starts_at);
create index bookings_venue_idx on public.bookings (venue_id, starts_at);
create trigger bookings_touch before update on public.bookings
  for each row execute function app.touch_updated_at();

alter table public.messages
  add constraint messages_booking_fk foreign key (booking_id)
  references public.bookings (id) on delete set null;

-- Staff-only side of a booking.
create table public.booking_internal (
  booking_id uuid primary key references public.bookings (id) on delete cascade,
  contact_id uuid references public.contacts (id) on delete set null,
  used_guarantee boolean not null default false,
  expected_commission numeric(10, 2) check (expected_commission >= 0),
  commission_currency text check (commission_currency ~ '^[A-Z]{3}$'),
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger booking_internal_touch before update on public.booking_internal
  for each row execute function app.touch_updated_at();

-- Ratings survive account deletion, anonymised (member_id and booking_id set null).
create table public.venue_ratings (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid unique references public.bookings (id) on delete set null,
  member_id uuid references public.members (profile_id) on delete set null,
  venue_id uuid not null references public.venues (id) on delete cascade,
  score smallint not null check (score between 1 and 5),
  note text check (note is null or length(note) <= 2000),
  created_at timestamptz not null default now()
);
create index venue_ratings_venue_idx on public.venue_ratings (venue_id);
create index venue_ratings_member_idx on public.venue_ratings (member_id);

create table public.concierge_ratings (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid unique references public.bookings (id) on delete set null,
  member_id uuid references public.members (profile_id) on delete set null,
  staff_id uuid not null references public.staff (profile_id) on delete cascade,
  score smallint not null check (score between 1 and 5),
  note text check (note is null or length(note) <= 2000),
  created_at timestamptz not null default now()
);
create index concierge_ratings_staff_idx on public.concierge_ratings (staff_id);
create index concierge_ratings_member_idx on public.concierge_ratings (member_id);

-- Deleting an account cascades through several paths at once: a message is removed
-- with its request while its sender is also being cleared, a rating keeps its row
-- while both its booking and member go. Checking these foreign keys at commit rather
-- than mid-cascade keeps one-statement deletes (including from the Auth admin API)
-- reliable.
do $$
declare
  r record;
begin
  for r in
    select c.conrelid::regclass as tbl, c.conname
    from pg_constraint c
    where c.contype = 'f'
      and c.conrelid in (
        'public.requests'::regclass, 'public.request_events'::regclass, 'public.messages'::regclass,
        'public.request_options'::regclass, 'public.request_reads'::regclass, 'public.bookings'::regclass,
        'public.booking_internal'::regclass, 'public.venue_ratings'::regclass,
        'public.concierge_ratings'::regclass, 'public.concierge_assignments'::regclass,
        'public.concierge_change_requests'::regclass)
  loop
    execute format('alter table %s alter constraint %I deferrable initially deferred', r.tbl, r.conname);
  end loop;
end
$$;
