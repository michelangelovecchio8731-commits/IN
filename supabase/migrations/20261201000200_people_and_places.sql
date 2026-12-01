-- Cities, the shared tag vocabulary, people (profiles, staff, members) and configuration.

create table public.cities (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name text not null,
  country_code text not null check (country_code ~ '^[A-Z]{2}$'),
  timezone text not null check (app.is_valid_timezone(timezone)),
  currency text not null check (currency ~ '^[A-Z]{3}$'),
  -- Months the city is "in season" (1–12). Saint-Tropez is mainly summer.
  active_months smallint[] not null default '{1,2,3,4,5,6,7,8,9,10,11,12}'
    check (app.valid_months(active_months)),
  launch_status public.city_launch_status not null default 'hidden',
  hero_image_path text,
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  sort_order smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on column public.cities.launch_status is
  'guides_only: Explore only, requests go to the Lifestyle Manager. full_concierge: City Concierges take requests.';
create trigger cities_touch before update on public.cities
  for each row execute function app.touch_updated_at();

-- One vocabulary for member taste, venue attributes and concierge specialties,
-- so all three can be compared (cosine similarity on tag weights).
create table public.tags (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z_]+\.[a-z0-9]+(-[a-z0-9]+)*$'),
  label text not null,
  dimension public.tag_dimension not null,
  sort_order smallint not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (split_part(slug, '.', 1) = dimension::text)
);
create trigger tags_touch before update on public.tags
  for each row execute function app.touch_updated_at();

-- ---------------------------------------------------------------------------
-- People
-- ---------------------------------------------------------------------------
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  kind public.profile_kind not null,
  full_name text not null check (length(btrim(full_name)) > 0),
  preferred_name text,
  email text not null unique check (email = lower(email) and email like '%@%'),
  phone text check (phone is null or phone ~ '^\+[1-9][0-9]{6,14}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on column public.profiles.phone is 'E.164, e.g. +393331234567';
create trigger profiles_touch before update on public.profiles
  for each row execute function app.touch_updated_at();

create table public.staff (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  roles public.staff_role[] not null check (cardinality(roles) > 0),
  title text,
  bio text,
  languages text[] not null default '{}' check (app.valid_language_codes(languages)),
  photo_path text,
  -- City Concierges: overlapping trips they can look after. Lifestyle Managers: members.
  capacity smallint not null default 8 check (capacity >= 0),
  rating_avg numeric(3, 2) check (rating_avg between 1 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
comment on column public.staff.bio is 'Member-facing. Short.';
create trigger staff_touch before update on public.staff
  for each row execute function app.touch_updated_at();

create table public.staff_cities (
  staff_id uuid not null references public.staff (profile_id) on delete cascade,
  city_id uuid not null references public.cities (id) on delete cascade,
  is_primary boolean not null default true,
  created_at timestamptz not null default now(),
  primary key (staff_id, city_id)
);
create index staff_cities_city_idx on public.staff_cities (city_id);

create table public.staff_specialties (
  staff_id uuid not null references public.staff (profile_id) on delete cascade,
  tag_id uuid not null references public.tags (id) on delete cascade,
  weight real not null default 1 check (weight between 0 and 1),
  primary key (staff_id, tag_id)
);

create table public.staff_time_off (
  id uuid primary key default gen_random_uuid(),
  staff_id uuid not null references public.staff (profile_id) on delete cascade,
  during daterange not null check (not isempty(during)),
  note text,
  created_at timestamptz not null default now()
);
create index staff_time_off_staff_idx on public.staff_time_off (staff_id);

create sequence public.member_number_seq start with 1;

create table public.members (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  member_number integer not null unique default nextval('public.member_number_seq'),
  lifestyle_manager_id uuid references public.staff (profile_id) on delete set null,
  home_city_id uuid references public.cities (id) on delete set null,
  home_city_other text,
  travel_frequency public.travel_frequency,
  frequent_city_ids uuid[] not null default '{}',
  languages text[] not null default '{}' check (app.valid_language_codes(languages)),
  -- Name used on guest lists and reservations, if not their own.
  booking_alias text,
  stripe_customer_id text unique,
  application_id uuid,
  onboarded_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter sequence public.member_number_seq owned by public.members.member_number;
create index members_lifestyle_manager_idx on public.members (lifestyle_manager_id);
create trigger members_touch before update on public.members
  for each row execute function app.touch_updated_at();

-- A profile is either a member or staff; keep the kind honest.
create function app.assert_profile_kind() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  expected public.profile_kind := tg_argv[0]::public.profile_kind;
  actual public.profile_kind;
begin
  select p.kind into actual from public.profiles p where p.id = new.profile_id;
  if actual is distinct from expected then
    raise exception 'Profile % is not a % profile', new.profile_id, expected
      using errcode = '23514';
  end if;
  return new;
end
$$;
create trigger members_kind before insert on public.members
  for each row execute function app.assert_profile_kind('member');
create trigger staff_kind before insert on public.staff
  for each row execute function app.assert_profile_kind('staff');

-- ---------------------------------------------------------------------------
-- Configuration
-- ---------------------------------------------------------------------------
-- Versioned weights for matching, ranking and learning. One active row per kind;
-- every assignment records the config it used, so decisions can be explained later.
create table public.algorithm_configs (
  id uuid primary key default gen_random_uuid(),
  kind public.algorithm_kind not null,
  version integer not null check (version > 0),
  weights jsonb not null check (jsonb_typeof(weights) = 'object'),
  active boolean not null default false,
  note text,
  created_by uuid references public.profiles (id) on delete set null,
  created_at timestamptz not null default now(),
  unique (kind, version)
);
create unique index algorithm_configs_one_active on public.algorithm_configs (kind) where active;

create table public.app_settings (
  key text primary key check (key ~ '^[a-z][a-z0-9_]*$'),
  value jsonb not null,
  updated_by uuid references public.profiles (id) on delete set null,
  updated_at timestamptz not null default now()
);
create trigger app_settings_touch before update on public.app_settings
  for each row execute function app.touch_updated_at();
