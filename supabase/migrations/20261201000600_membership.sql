-- Applications, invite codes, tiers and prices, memberships, Stripe idempotency.
-- From Stripe we keep only IDs, plan, status and renewal date: no card, address,
-- invoice or amount-paid data.

create table public.membership_tiers (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name text not null,
  description text,
  active boolean not null default true,
  sort_order smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger membership_tiers_touch before update on public.membership_tiers
  for each row execute function app.touch_updated_at();

-- One Stripe Price per tier x interval x currency, referenced by lookup_key.
-- Adding EUR or GBP = new rows + the price sync script; no code changes.
create table public.tier_prices (
  id uuid primary key default gen_random_uuid(),
  tier_id uuid not null references public.membership_tiers (id) on delete cascade,
  lookup_key text not null unique check (lookup_key ~ '^[a-z0-9_]+$'),
  stripe_price_id text unique,
  currency text not null check (currency ~ '^[a-z]{3}$'),
  interval text not null check (interval in ('month', 'year')),
  interval_count smallint not null check (interval_count between 1 and 12),
  -- Minor units (cents).
  unit_amount integer not null check (unit_amount > 0),
  active boolean not null default true,
  sort_order smallint not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tier_id, currency, interval, interval_count)
);
create trigger tier_prices_touch before update on public.tier_prices
  for each row execute function app.touch_updated_at();

create table public.invite_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (code ~ '^[A-Z0-9-]{4,32}$'),
  note text,
  created_by uuid references public.profiles (id) on delete set null,
  -- For member referrals later.
  owner_member_id uuid references public.members (profile_id) on delete set null,
  max_uses integer check (max_uses > 0),
  used_count integer not null default 0 check (used_count >= 0),
  expires_at timestamptz,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger invite_codes_touch before update on public.invite_codes
  for each row execute function app.touch_updated_at();

create function app.invite_codes_normalise() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.code := upper(btrim(new.code));
  return new;
end
$$;
create trigger invite_codes_normalise before insert or update of code on public.invite_codes
  for each row execute function app.invite_codes_normalise();

create table public.applications (
  id uuid primary key default gen_random_uuid(),
  full_name text not null check (length(btrim(full_name)) > 0),
  email text not null check (email = lower(email) and email like '%@%'),
  phone text check (phone is null or phone ~ '^\+[1-9][0-9]{6,14}$'),
  home_city_id uuid references public.cities (id) on delete set null,
  home_city_other text,
  travel_frequency public.travel_frequency,
  cities_visited uuid[] not null default '{}',
  cities_other text,
  invite_code_id uuid references public.invite_codes (id) on delete set null,
  -- Exactly what was typed, even if it didn't match a code.
  code_entered text,
  status public.application_status not null default 'submitted',
  reviewed_by uuid references public.staff (profile_id) on delete set null,
  reviewed_at timestamptz,
  internal_note text,
  -- sha256 of the private /join/<token> link; the token itself is only ever emailed.
  join_token_hash text unique,
  join_expires_at timestamptz,
  member_id uuid references public.members (profile_id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index applications_status_idx on public.applications (status, created_at desc);
create index applications_email_idx on public.applications (email);
create trigger applications_touch before update on public.applications
  for each row execute function app.touch_updated_at();

alter table public.members
  add constraint members_application_fk foreign key (application_id)
  references public.applications (id) on delete set null;

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  tier_id uuid not null references public.membership_tiers (id),
  tier_price_id uuid references public.tier_prices (id) on delete set null,
  source public.membership_source not null,
  status public.membership_status not null,
  stripe_subscription_id text unique,
  current_period_end timestamptz,
  cancel_at_period_end boolean not null default false,
  started_at timestamptz not null default now(),
  ended_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (source <> 'stripe' or stripe_subscription_id is not null),
  check (source <> 'complimentary' or stripe_subscription_id is null)
);
create unique index memberships_one_current on public.memberships (member_id) where ended_at is null;
create trigger memberships_touch before update on public.memberships
  for each row execute function app.touch_updated_at();

-- Webhook idempotency only: payloads are not kept.
create table public.stripe_events (
  id text primary key check (id like 'evt_%'),
  type text not null,
  processed_at timestamptz not null default now()
);
