-- The venue and partner directory: insiders, venues, partners, agreements, contacts.
-- Local insiders and partners don't sign in for v1; they are records here.

create table public.insiders (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities (id),
  name text not null,
  -- What members see next to a recommendation, e.g. 'Giulia, gallery owner'.
  public_label text not null,
  role text not null,
  email text,
  phone text,
  relationship_owner_id uuid references public.staff (profile_id) on delete set null,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index insiders_city_idx on public.insiders (city_id);
create trigger insiders_touch before update on public.insiders
  for each row execute function app.touch_updated_at();

create table public.venues (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities (id),
  category public.venue_category not null,
  name text not null check (length(btrim(name)) > 0),
  slug text not null,
  summary text,
  insider_id uuid references public.insiders (id) on delete set null,
  -- Copied from insiders.public_label so members can see who recommends a venue
  -- without being able to read insider contact details.
  insider_label text,
  insider_note text,
  address text,
  neighbourhood text,
  lat double precision check (lat between -90 and 90),
  lng double precision check (lng between -180 and 180),
  timezone text not null check (app.is_valid_timezone(timezone)),
  price_level smallint check (price_level between 1 and 4),
  best_time text,
  dress_code text,
  access_level public.access_level not null default 'open',
  -- Months the venue operates (null = all year), e.g. beach clubs.
  season_months smallint[] check (app.valid_months(season_months)),
  website text,
  instagram text,
  status public.content_status not null default 'draft',
  rating_avg numeric(3, 2) check (rating_avg between 1 and 5),
  rating_count integer not null default 0 check (rating_count >= 0),
  quality_score real not null default 0.5 check (quality_score between 0 and 1),
  -- Stable key from the CSV import, so re-importing updates instead of duplicating.
  external_key text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (city_id, slug),
  unique (city_id, external_key)
);
create index venues_city_category_idx on public.venues (city_id, category) where status = 'published';
create index venues_insider_idx on public.venues (insider_id);
create trigger venues_touch before update on public.venues
  for each row execute function app.touch_updated_at();

create function app.venues_defaults() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.timezone is null or (tg_op = 'UPDATE' and new.city_id is distinct from old.city_id
                              and new.timezone is not distinct from old.timezone) then
    select c.timezone into new.timezone from public.cities c where c.id = new.city_id;
  end if;
  if new.slug is null or btrim(new.slug) = '' then
    new.slug := app.slugify(new.name);
  end if;
  if new.insider_id is null then
    new.insider_label := null;
  elsif tg_op = 'INSERT' or new.insider_id is distinct from old.insider_id or new.insider_label is null then
    select i.public_label into new.insider_label from public.insiders i where i.id = new.insider_id;
  end if;
  return new;
end
$$;
create trigger venues_defaults before insert or update on public.venues
  for each row execute function app.venues_defaults();

create function app.insiders_sync_label() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.venues set insider_label = new.public_label
  where insider_id = new.id and insider_label is distinct from new.public_label;
  return null;
end
$$;
create trigger insiders_sync_label after update of public_label on public.insiders
  for each row execute function app.insiders_sync_label();

create table public.venue_tags (
  venue_id uuid not null references public.venues (id) on delete cascade,
  tag_id uuid not null references public.tags (id) on delete cascade,
  weight real not null default 1 check (weight between 0 and 1),
  primary key (venue_id, tag_id)
);
create index venue_tags_tag_idx on public.venue_tags (tag_id);

create table public.venue_photos (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid not null references public.venues (id) on delete cascade,
  storage_path text not null,
  width integer check (width > 0),
  height integer check (height > 0),
  credit text,
  alt text,
  sort_order smallint not null default 0,
  created_at timestamptz not null default now()
);
create index venue_photos_venue_idx on public.venue_photos (venue_id, sort_order);

create table public.partners (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  kind public.partner_kind not null default 'venue',
  relationship_owner_id uuid references public.staff (profile_id) on delete set null,
  notes text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger partners_touch before update on public.partners
  for each row execute function app.touch_updated_at();

create table public.partner_agreements (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners (id) on delete cascade,
  venue_id uuid references public.venues (id) on delete set null,
  status public.agreement_status not null default 'draft',
  starts_on date,
  ends_on date,
  guaranteed_tables_per_night smallint check (guaranteed_tables_per_night >= 0),
  max_party_size smallint check (max_party_size > 0),
  lead_time_hours smallint check (lead_time_hours >= 0),
  commission_pct numeric(5, 2) check (commission_pct between 0 and 100),
  terms text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_on is null or starts_on is null or ends_on >= starts_on)
);
create index partner_agreements_partner_idx on public.partner_agreements (partner_id);
create index partner_agreements_venue_idx on public.partner_agreements (venue_id);
create trigger partner_agreements_touch before update on public.partner_agreements
  for each row execute function app.touch_updated_at();

create table public.agreement_blackouts (
  id uuid primary key default gen_random_uuid(),
  agreement_id uuid not null references public.partner_agreements (id) on delete cascade,
  during daterange not null check (not isempty(during)),
  note text,
  created_at timestamptz not null default now()
);
create index agreement_blackouts_agreement_idx on public.agreement_blackouts (agreement_id);

create table public.contacts (
  id uuid primary key default gen_random_uuid(),
  venue_id uuid references public.venues (id) on delete cascade,
  partner_id uuid references public.partners (id) on delete cascade,
  name text not null,
  role text,
  phone text,
  whatsapp text,
  email text,
  preferred_channel public.contact_channel,
  is_primary boolean not null default false,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (venue_id is not null or partner_id is not null)
);
create index contacts_venue_idx on public.contacts (venue_id);
create index contacts_partner_idx on public.contacts (partner_id);
create trigger contacts_touch before update on public.contacts
  for each row execute function app.touch_updated_at();

create table public.venue_imports (
  id uuid primary key default gen_random_uuid(),
  city_id uuid not null references public.cities (id),
  uploaded_by uuid references public.profiles (id) on delete set null,
  filename text not null,
  status public.import_status not null,
  row_count integer not null default 0,
  created_count integer not null default 0,
  updated_count integer not null default 0,
  error_count integer not null default 0,
  errors jsonb not null default '[]' check (jsonb_typeof(errors) = 'array'),
  created_at timestamptz not null default now()
);
