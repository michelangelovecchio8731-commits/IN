-- Foundation: private helper schema, locked-down defaults, enums, small utilities.
--
-- Conventions used across all migrations
--   * Every table has RLS enabled and denies by default (policies live in 000900).
--   * Moments are timestamptz (UTC) stored next to the IANA timezone of the place
--     they happen; trip days are local `date`s. Apps always display city time.
--   * Staff-only data never sits in a table members can read: RLS works per row,
--     not per column, so private fields get their own tables.

create schema if not exists app;
comment on schema app is 'Private helpers for RLS policies and triggers. Not exposed by the Data API.';

-- The public website never reads tables directly (it goes through server routes),
-- so the anon role gets nothing by default. Functions are not executable by PUBLIC
-- unless granted explicitly.
alter default privileges in schema public revoke all on tables from anon;
alter default privileges in schema public revoke all on sequences from anon;
alter default privileges in schema public revoke execute on functions from anon;
alter default privileges revoke execute on functions from public;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.profile_kind as enum ('member', 'staff');
create type public.staff_role as enum ('city_concierge', 'lifestyle_manager', 'admin');
create type public.city_launch_status as enum ('hidden', 'guides_only', 'full_concierge');
create type public.tag_dimension as enum (
  'cuisine', 'dining_style', 'nightlife', 'music', 'spend', 'pace', 'interest', 'dietary', 'vibe'
);
create type public.venue_category as enum (
  'restaurant', 'bar', 'club', 'hotel', 'museum', 'guide', 'experience'
);
create type public.access_level as enum ('open', 'priority', 'guaranteed');
create type public.content_status as enum ('draft', 'published', 'archived');
create type public.partner_kind as enum ('venue', 'group', 'agency', 'individual');
create type public.agreement_status as enum ('draft', 'active', 'paused', 'ended');
create type public.contact_channel as enum ('phone', 'whatsapp', 'email', 'sms');
create type public.import_status as enum ('validated', 'applied', 'failed');
create type public.travel_frequency as enum ('weekly', 'monthly', 'quarterly', 'occasionally');
create type public.trip_purpose as enum ('leisure', 'business', 'celebration', 'mixed');
create type public.travelling_with as enum ('solo', 'partner', 'friends', 'family', 'colleagues');
create type public.trip_status as enum ('upcoming', 'in_progress', 'completed', 'cancelled');
create type public.assignment_status as enum ('active', 'replaced', 'ended');
create type public.assignment_method as enum ('algorithm', 'override', 'member_request');
create type public.change_request_status as enum ('open', 'resolved', 'declined');
create type public.algorithm_kind as enum ('matching', 'ranking', 'learning');
create type public.request_type as enum (
  'dining', 'nightlife', 'stay', 'culture', 'guide', 'experience', 'transport', 'wellness',
  'shopping', 'other'
);
create type public.request_status as enum (
  'new', 'in_progress', 'options_sent', 'confirmed', 'completed', 'unfulfilled', 'cancelled'
);
create type public.flexibility as enum ('exact', 'within_an_hour', 'same_day', 'any_day');
create type public.message_kind as enum ('text', 'options', 'confirmation', 'system');
create type public.option_status as enum ('offered', 'selected', 'declined', 'withdrawn', 'expired');
create type public.booking_status as enum ('confirmed', 'cancelled', 'completed', 'no_show');
create type public.application_status as enum ('submitted', 'approved', 'declined', 'joined', 'expired');
create type public.membership_source as enum ('stripe', 'complimentary');
create type public.membership_status as enum ('active', 'past_due', 'cancelling', 'lapsed', 'suspended');
create type public.notification_kind as enum ('message', 'options', 'confirmation', 'reminder', 'rating_prompt');

-- ---------------------------------------------------------------------------
-- Utilities
-- ---------------------------------------------------------------------------
create function app.touch_updated_at() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end
$$;

-- ISO 639-1 codes, lowercase ('it', 'fr', 'en').
create function app.valid_language_codes(codes text[]) returns boolean
language sql immutable
set search_path = ''
as $$
  select coalesce(bool_and(c ~ '^[a-z]{2}$'), true) from unnest(codes) as c
$$;

-- Null means "all year"; otherwise 1–12 distinct month numbers.
create function app.valid_months(months smallint[]) returns boolean
language sql immutable
set search_path = ''
as $$
  select months is null
      or (cardinality(months) between 1 and 12
          and not exists (select 1 from unnest(months) as m where m not between 1 and 12)
          and cardinality(months) = (select count(distinct m) from unnest(months) as m))
$$;

create function app.is_valid_timezone(tz text) returns boolean
language sql stable
set search_path = ''
as $$
  select exists (select 1 from pg_catalog.pg_timezone_names where name = tz)
$$;

-- URL-safe slug without needing the unaccent extension.
create function app.slugify(value text) returns text
language sql immutable
set search_path = ''
as $$
  select trim(both '-' from regexp_replace(
    lower(translate(value,
      'ÀÁÂÃÄÅàáâãäåÈÉÊËèéêëÌÍÎÏìíîïÒÓÔÕÖØòóôõöøÙÚÛÜùúûüÇçÑñÝýÿŒœÆæß''’',
      'AAAAAAaaaaaaEEEEeeeeIIIIiiiiOOOOOOooooooUUUUuuuuCcNnYyyOoAas')),
    '[^a-z0-9]+', '-', 'g'))
$$;

-- Casting user-supplied path segments must never raise.
create function app.try_uuid(value text) returns uuid
language plpgsql immutable
set search_path = ''
as $$
begin
  return value::uuid;
exception when others then
  return null;
end
$$;

-- True for trusted server-side callers (service role, migrations, SECURITY DEFINER
-- functions). Must stay SECURITY INVOKER so current_user is the real caller.
create function app.is_privileged() returns boolean
language sql stable
set search_path = ''
as $$
  select current_user not in ('authenticated', 'anon')
$$;
