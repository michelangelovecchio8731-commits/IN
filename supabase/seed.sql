-- Demo data for local development and the hosted dev project. Never run in production.
-- Everyone and everything here is fictional. Dates are relative to the day you seed,
-- so "tonight" is always tonight. Reference data (cities, tags, the tier and its
-- prices, algorithm weights) comes from migrations, not from here.
--
-- Sign-in (local): any account below, code arrives in Mailpit at http://127.0.0.1:54324
--   admin@in.example                 Admin
--   eleanor@team.in.example          Lifestyle Manager (portfolio: Max, James, Celeste, Alex)
--   matteo@team.in.example           Lifestyle Manager (portfolio: Hélène, Leila)
--   camille@team.in.example          City Concierge, Paris (and the others: see below)
--   max@members.in.example           Techno night owl, in London tonight
--   helene@members.in.example        Gallery-going architect, Venice next week
--   james@members.in.example         Family who dine early, Rome in twelve days
--   leila@members.in.example         Wellness-first founder, in Paris now
--   celeste@members.in.example       Fashion-week regular, Milan in two days
--   review@in.example                App Review account (in Paris now, not yet onboarded)

set client_min_messages = warning;

-- Local development only: staff can use the dashboard without an authenticator app.
update public.app_settings set value = 'false'::jsonb where key = 'staff_mfa_required';

create schema seed;

-- ---------------------------------------------------------------------------
-- Helpers (dropped at the end)
-- ---------------------------------------------------------------------------
create function seed.city(p_slug text) returns uuid language sql stable as $$
  select id from public.cities where slug = p_slug
$$;

create function seed.tag(p_slug text) returns uuid language plpgsql stable as $$
declare v uuid;
begin
  select id into v from public.tags where slug = p_slug;
  if v is null then raise exception 'Unknown tag %', p_slug; end if;
  return v;
end $$;

create function seed.venue_id(p_name text) returns uuid language plpgsql stable as $$
declare v uuid;
begin
  select id into v from public.venues where name = p_name;
  if v is null then raise exception 'Unknown venue %', p_name; end if;
  return v;
end $$;

-- A moment in a city's local time, p_days from today's local date there.
create function seed.at(p_city text, p_days int, p_time time) returns timestamptz language sql stable as $$
  select (((now() at time zone c.timezone)::date + p_days) + p_time) at time zone c.timezone
  from public.cities c where c.slug = p_city
$$;

create function seed.user(
  p_id uuid, p_email text, p_full_name text, p_kind public.profile_kind,
  p_preferred text default null, p_phone text default null
) returns uuid language plpgsql as $$
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', p_id, 'authenticated', 'authenticated', p_email, '',
    now(), '{"provider":"email","providers":["email"]}', jsonb_build_object('full_name', p_full_name),
    now(), now(), '', '', '', '');
  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (p_id::text, p_id, jsonb_build_object('sub', p_id::text, 'email', p_email, 'email_verified', true),
          'email', now(), now(), now());
  insert into public.profiles (id, kind, full_name, preferred_name, email, phone)
  values (p_id, p_kind, p_full_name, p_preferred, p_email, p_phone);
  return p_id;
end $$;

-- p_weights: array of 'tag.slug:weight'
create function seed.weights(p_weights text[]) returns table (tag_id uuid, weight real) language sql stable as $$
  select seed.tag(split_part(w, ':', 1)), split_part(w, ':', 2)::real from unnest(p_weights) as w
$$;

create function seed.staff(
  p_id uuid, p_email text, p_full_name text, p_roles public.staff_role[], p_title text, p_bio text,
  p_languages text[], p_cities text[], p_capacity int, p_specialties text[], p_phone text
) returns uuid language plpgsql as $$
begin
  perform seed.user(p_id, p_email, p_full_name, 'staff', split_part(p_full_name, ' ', 1), p_phone);
  insert into public.staff (profile_id, roles, title, bio, languages, capacity)
  values (p_id, p_roles, p_title, p_bio, p_languages, p_capacity);
  insert into public.staff_cities (staff_id, city_id)
  select p_id, seed.city(c) from unnest(p_cities) as c;
  insert into public.staff_specialties (staff_id, tag_id, weight)
  select p_id, w.tag_id, w.weight from seed.weights(p_specialties) w;
  return p_id;
end $$;

create function seed.insider(
  p_city text, p_name text, p_label text, p_role text, p_owner uuid
) returns uuid language sql as $$
  insert into public.insiders (city_id, name, public_label, role, email, relationship_owner_id)
  values (seed.city(p_city), p_name, p_label, p_role,
          lower(split_part(p_name, ' ', 1)) || '@insiders.in.example', p_owner)
  returning id
$$;

create function seed.venue(
  p_city text, p_category public.venue_category, p_name text, p_summary text,
  p_insider text, p_note text, p_neighbourhood text, p_address text, p_lat float8, p_lng float8,
  p_price int, p_best_time text, p_dress text, p_access public.access_level, p_tags text[],
  p_season smallint[] default null
) returns uuid language plpgsql as $$
declare v uuid;
begin
  insert into public.venues (city_id, category, name, summary, insider_id, insider_note, neighbourhood,
    address, lat, lng, price_level, best_time, dress_code, access_level, season_months, status, external_key)
  values (seed.city(p_city), p_category, p_name, p_summary,
    (select id from public.insiders where name = p_insider), p_note, p_neighbourhood, p_address,
    p_lat, p_lng, p_price, p_best_time, p_dress, p_access, p_season, 'published',
    p_city || '/' || app.slugify(p_name))
  returning id into v;
  insert into public.venue_tags (venue_id, tag_id, weight)
  select v, w.tag_id, w.weight from seed.weights(p_tags) w;
  return v;
end $$;

-- A partner (single venue or group) with an active agreement and a primary contact.
create function seed.partnership(
  p_partner text, p_kind public.partner_kind, p_venue text, p_owner uuid, p_tables int,
  p_lead_hours int, p_commission numeric, p_terms text, p_contact text, p_contact_role text,
  p_contact_phone text
) returns uuid language plpgsql as $$
declare v_partner uuid; v_agreement uuid;
begin
  select id into v_partner from public.partners where name = p_partner;
  if v_partner is null then
    insert into public.partners (name, kind, relationship_owner_id)
    values (p_partner, p_kind, p_owner) returning id into v_partner;
  end if;
  insert into public.partner_agreements (partner_id, venue_id, status, starts_on, ends_on,
    guaranteed_tables_per_night, max_party_size, lead_time_hours, commission_pct, terms)
  values (v_partner, seed.venue_id(p_venue), 'active', current_date - 200, current_date + 165,
    p_tables, 6, p_lead_hours, p_commission, p_terms)
  returning id into v_agreement;
  insert into public.contacts (venue_id, partner_id, name, role, phone, whatsapp, preferred_channel, is_primary)
  values (seed.venue_id(p_venue), v_partner, p_contact, p_contact_role, p_contact_phone, p_contact_phone,
          'whatsapp', true);
  return v_agreement;
end $$;

create function seed.member(
  p_id uuid, p_email text, p_full_name text, p_preferred text, p_phone text, p_manager uuid,
  p_home_city text, p_home_other text, p_frequency public.travel_frequency, p_frequent text[],
  p_languages text[], p_alias text, p_taste text[], p_status public.membership_status,
  p_source public.membership_source, p_price_key text, p_period_days int, p_cancelling boolean,
  p_onboarded boolean default true
) returns uuid language plpgsql as $$
begin
  perform seed.user(p_id, p_email, p_full_name, 'member', p_preferred, p_phone);
  insert into public.members (profile_id, lifestyle_manager_id, home_city_id, home_city_other,
    travel_frequency, frequent_city_ids, languages, booking_alias, onboarded_at)
  values (p_id, p_manager, seed.city(p_home_city), p_home_other, p_frequency,
    array(select seed.city(c) from unnest(p_frequent) c), p_languages, p_alias,
    case when p_onboarded then now() - interval '200 days' end);
  insert into public.memberships (member_id, tier_id, tier_price_id, source, status,
    stripe_subscription_id, current_period_end, cancel_at_period_end, started_at)
  values (p_id, (select id from public.membership_tiers where slug = 'core'),
    (select id from public.tier_prices where lookup_key = p_price_key), p_source, p_status,
    case when p_source = 'stripe' then 'sub_demo_' || replace(left(p_id::text, 8) || right(p_id::text, 4), '-', '') end,
    case when p_period_days is not null then now() + make_interval(days => p_period_days) end,
    p_cancelling, now() - interval '200 days');
  insert into public.member_taste (member_id, tag_id, stated_weight)
  select p_id, w.tag_id, w.weight from seed.weights(p_taste) w;
  insert into public.notification_prefs (profile_id) values (p_id);
  return p_id;
end $$;

create function seed.trip(
  p_member uuid, p_city text, p_from int, p_to int, p_purpose public.trip_purpose,
  p_with public.travelling_with, p_party int, p_concierge uuid, p_score real, p_notes text default null
) returns uuid language plpgsql as $$
declare v uuid;
begin
  insert into public.trips (member_id, city_id, starts_on, ends_on, purpose, travelling_with, party_size, notes, status)
  values (p_member, seed.city(p_city), current_date + p_from, current_date + p_to, p_purpose, p_with,
    p_party, p_notes,
    case when p_to < 0 then 'completed' when p_from <= 0 then 'in_progress' else 'upcoming' end::public.trip_status)
  returning id into v;
  insert into public.concierge_assignments (trip_id, staff_id, status, method, score, breakdown, candidates, config_id)
  values (v, p_concierge, case when p_to < 0 then 'ended' else 'active' end::public.assignment_status,
    'algorithm', p_score,
    jsonb_build_object('specialty', round((p_score + 0.04)::numeric, 2), 'language', 1, 'load', 0.88,
                       'availability', 1, 'rating', 0.9, 'history', 0),
    jsonb_build_array(jsonb_build_object('staff_id', p_concierge, 'score', p_score)),
    (select id from public.algorithm_configs where kind = 'matching' and active));
  -- Ended assignments don't fire the "becomes the trip's concierge" trigger.
  update public.trips set city_concierge_id = p_concierge where id = v;
  return v;
end $$;

create function seed.request(
  p_member uuid, p_trip uuid, p_type public.request_type, p_title text, p_body text,
  p_status public.request_status, p_ago interval, p_desired_at timestamptz default null,
  p_party int default null, p_budget int default null, p_flexibility public.flexibility default null,
  p_conversation boolean default false, p_venue uuid default null, p_desired_date date default null,
  p_unfulfilled_reason text default null
) returns uuid language plpgsql as $$
declare v uuid; v_created timestamptz := now() - p_ago;
begin
  insert into public.requests (member_id, trip_id, type, title, body, status, created_at, desired_at,
    desired_date, party_size, budget_level, flexibility, is_conversation, venue_id,
    first_response_due_at, resolution_due_at, first_response_at, last_message_at, closed_at,
    unfulfilled_reason)
  values (p_member, p_trip, p_type, p_title, p_body, p_status, v_created, p_desired_at,
    p_desired_date, p_party, p_budget, p_flexibility, p_conversation, p_venue,
    v_created + interval '10 minutes', v_created + interval '2 hours',
    case when p_status <> 'new' then v_created + interval '4 minutes' end,
    v_created,
    case when p_status in ('completed', 'cancelled', 'unfulfilled') then v_created + interval '1 day' end,
    p_unfulfilled_reason)
  returning id into v;
  return v;
end $$;

create function seed.msg(
  p_request uuid, p_sender uuid, p_ago interval, p_body text,
  p_kind public.message_kind default 'text', p_internal boolean default false
) returns uuid language sql as $$
  insert into public.messages (request_id, sender_id, kind, body, internal, created_at)
  values (p_request, p_sender, p_kind, p_body, p_internal, now() - p_ago)
  returning id
$$;

create function seed.option(
  p_request uuid, p_message uuid, p_position int, p_venue uuid, p_title text, p_description text,
  p_starts_at timestamptz, p_city text, p_price_note text, p_hold_until timestamptz default null
) returns uuid language sql as $$
  insert into public.request_options (request_id, message_id, position, venue_id, title, description,
    starts_at, timezone, price_note, hold_until)
  values (p_request, p_message, p_position, p_venue, p_title, p_description, p_starts_at,
    (select timezone from public.cities where slug = p_city), p_price_note, p_hold_until)
  returning id
$$;

create function seed.booking(
  p_request uuid, p_venue text, p_starts_at timestamptz, p_minutes int, p_name_on_list text,
  p_party int, p_contact text, p_contact_phone text, p_cancellation text, p_note text,
  p_status public.booking_status, p_created_by uuid, p_used_guarantee boolean default false
) returns uuid language plpgsql as $$
declare v uuid; v_venue public.venues;
begin
  select * into v_venue from public.venues where id = seed.venue_id(p_venue);
  insert into public.bookings (member_id, request_id, venue_id, title, starts_at, ends_at, address,
    lat, lng, name_on_list, party_size, onsite_contact_name, onsite_contact_phone, dress_code,
    cancellation_terms, note, status, created_by)
  select r.member_id, p_request, v_venue.id, v_venue.name, p_starts_at,
    p_starts_at + make_interval(mins => p_minutes), v_venue.address, v_venue.lat, v_venue.lng,
    p_name_on_list, p_party, p_contact, p_contact_phone, v_venue.dress_code, p_cancellation, p_note,
    p_status, p_created_by
  from public.requests r where r.id = p_request
  returning id into v;
  insert into public.booking_internal (booking_id, used_guarantee, contact_id)
  values (v, p_used_guarantee,
    (select c.id from public.contacts c where c.venue_id = v_venue.id and c.is_primary limit 1));
  return v;
end $$;

-- ---------------------------------------------------------------------------
-- The team
-- ---------------------------------------------------------------------------
select seed.user('00000000-0000-4000-a000-000000000001', 'admin@in.example', 'Sofia Marchetti', 'staff', 'Sofia', '+447700900001');
insert into public.staff (profile_id, roles, title, languages, capacity)
values ('00000000-0000-4000-a000-000000000001', '{admin}', 'Founder', '{en,it}', 0);

select seed.staff('00000000-0000-4000-a000-000000000011', 'eleanor@team.in.example', 'Eleanor Hart',
  '{lifestyle_manager}', 'Lifestyle Manager',
  'Twelve years looking after people who travel a great deal. Based in London, rarely there.',
  '{en,fr,it}', '{london}', 40, '{interest.art:0.6,interest.fashion:0.5}', '+447700900011');
select seed.staff('00000000-0000-4000-a000-000000000012', 'matteo@team.in.example', 'Matteo Ricci',
  '{lifestyle_manager}', 'Lifestyle Manager',
  'Formerly at the front desk of grand hotels in Milan and Geneva. Patient, precise, discreet.',
  '{it,en,fr,es}', '{milan}', 40, '{interest.design:0.6,interest.wellness:0.5}', '+447700900012');

select seed.staff('00000000-0000-4000-a000-000000000101', 'giulia@team.in.example', 'Giulia Romano',
  '{city_concierge}', 'City Concierge, Milan',
  'Grew up in Brera. Knows the design studios, the tailors and the tables worth waiting for.',
  '{it,en,fr}', '{milan}', 8,
  '{interest.design:1,interest.art:0.9,interest.architecture:0.8,cuisine.italian:0.8,dining_style.quiet:0.7,vibe.discreet:0.7,interest.fashion:0.6}',
  '+447700900101');
select seed.staff('00000000-0000-4000-a000-000000000102', 'luca@team.in.example', 'Luca Bernardi',
  '{city_concierge}', 'City Concierge, Milan',
  'Fashion weeks, late dinners and the parties after. Ten years in Milan''s best hotels.',
  '{it,en}', '{milan}', 8,
  '{interest.fashion:1,dining_style.scene:0.9,nightlife.cocktail-bar:0.8,nightlife.club:0.7,vibe.glamorous:0.9,music.house:0.6,interest.shopping:0.8}',
  '+447700900102');
select seed.staff('00000000-0000-4000-a000-000000000103', 'chiara@team.in.example', 'Chiara Esposito',
  '{city_concierge}', 'City Concierge, Rome',
  'A historian by training. Opens doors in Rome that usually stay closed.',
  '{it,en,es}', '{rome}', 8,
  '{interest.history:1,interest.art:0.8,vibe.family:0.9,cuisine.italian:0.9,dining_style.local-favourite:0.8,pace.balanced:0.6}',
  '+447700900103');
select seed.staff('00000000-0000-4000-a000-000000000104', 'nicolo@team.in.example', 'Nicolò Zanetti',
  '{city_concierge}', 'City Concierge, Venice',
  'Venetian for six generations. Moves around the lagoon faster than anyone.',
  '{it,en,de}', '{venice}', 8,
  '{interest.art:0.9,interest.history:0.9,vibe.waterside:1,vibe.romantic:0.8,cuisine.seafood:0.8,interest.design:0.6}',
  '+447700900104');
select seed.staff('00000000-0000-4000-a000-000000000105', 'camille@team.in.example', 'Camille Laurent',
  '{city_concierge}', 'City Concierge, Paris',
  'Former maître d''hôtel. Knows every good table in Paris, and who to call for it.',
  '{fr,en,it}', '{paris}', 8,
  '{cuisine.french:1,dining_style.tasting-menu:0.9,interest.art:0.8,interest.fashion:0.8,vibe.discreet:0.8,interest.wellness:0.6,nightlife.wine-bar:0.6}',
  '+447700900105');
select seed.staff('00000000-0000-4000-a000-000000000106', 'julien@team.in.example', 'Julien Morel',
  '{city_concierge}', 'City Concierge, Paris',
  'Paris after dark: the clubs, the late kitchens and the doors that matter.',
  '{fr,en}', '{paris}', 8,
  '{nightlife.club:1,nightlife.techno:0.9,music.techno:0.9,music.house:0.8,dining_style.late-night:0.9,dining_style.scene:0.7,nightlife.cocktail-bar:0.7}',
  '+447700900106');
select seed.staff('00000000-0000-4000-a000-000000000107', 'ines@team.in.example', 'Inès Garnier',
  '{city_concierge}', 'City Concierge, Saint-Tropez',
  'Fifteen summers on the coast. Boats, beaches, and the best seat at lunch.',
  '{fr,en,it}', '{saint-tropez}', 8,
  '{vibe.waterside:1,vibe.glamorous:0.9,dining_style.al-fresco:0.9,interest.wine:0.8,nightlife.club:0.6,interest.wellness:0.5,vibe.family:0.5}',
  '+447700900107');
select seed.staff('00000000-0000-4000-a000-000000000108', 'oliver@team.in.example', 'Oliver Bennett',
  '{city_concierge}', 'City Concierge, London',
  'Twenty years in Mayfair hotels. Calm in a crisis, good with tailors.',
  '{en,fr}', '{london}', 8,
  '{cuisine.modern-european:0.8,dining_style.classic:0.9,interest.history:0.8,interest.sport:0.9,vibe.discreet:0.8,interest.fashion:0.5}',
  '+447700900108');
select seed.staff('00000000-0000-4000-a000-000000000109', 'priya@team.in.example', 'Priya Shah',
  '{city_concierge}', 'City Concierge, London',
  'London''s nightlife, and the kitchens that stay open for it.',
  '{en,hi}', '{london}', 8,
  '{nightlife.techno:1,nightlife.club:0.9,music.house:0.9,music.techno:0.9,dining_style.late-night:0.8,cuisine.japanese:0.7,interest.art:0.5}',
  '+447700900109');
select seed.staff('00000000-0000-4000-a000-000000000110', 'lucia@team.in.example', 'Lucía Navarro',
  '{city_concierge}', 'City Concierge, Madrid',
  'Madrid starts dinner at ten and so does Lucía. Flamenco, art and the late night.',
  '{es,en,fr}', '{madrid}', 8,
  '{cuisine.spanish:1,nightlife.live-music:0.9,music.latin:0.9,interest.art:0.8,dining_style.late-night:0.8,interest.wellness:0.6}',
  '+447700900110');
select seed.staff('00000000-0000-4000-a000-000000000111', 'daniel@team.in.example', 'Daniel Okafor',
  '{city_concierge}', 'City Concierge, New York',
  'Courtside seats, family weekends, and New York''s classic rooms.',
  '{en,fr}', '{new-york}', 8,
  '{interest.sport:0.9,vibe.family:0.8,cuisine.american:0.8,dining_style.classic:0.8,interest.art:0.6,vibe.waterside:0.5}',
  '+447700900111');
select seed.staff('00000000-0000-4000-a000-000000000112', 'sophie@team.in.example', 'Sophie Klein',
  '{city_concierge}', 'City Concierge, New York',
  'Galleries, openings and the downtown tables everyone wants.',
  '{en,de}', '{new-york}', 8,
  '{interest.art:1,interest.fashion:0.9,nightlife.cocktail-bar:0.8,dining_style.scene:0.8,vibe.glamorous:0.7,interest.design:0.7}',
  '+447700900112');

insert into public.staff_time_off (staff_id, during, note) values
  ('00000000-0000-4000-a000-000000000106', daterange(current_date + 14, current_date + 21), 'Holiday'),
  ('00000000-0000-4000-a000-000000000102', daterange(current_date + 40, current_date + 46), 'Holiday');

-- ---------------------------------------------------------------------------
-- Insiders
-- ---------------------------------------------------------------------------
select seed.insider('milan', 'Davide Colombo', 'Davide, chef in Isola', 'Chef', '00000000-0000-4000-a000-000000000101');
select seed.insider('milan', 'Benedetta Sala', 'Benedetta, gallery owner', 'Gallery owner', '00000000-0000-4000-a000-000000000101');
select seed.insider('rome', 'Tommaso Greco', 'Tommaso, nightlife promoter', 'Nightlife promoter', '00000000-0000-4000-a000-000000000103');
select seed.insider('rome', 'Francesca Lombardi', 'Francesca, art historian', 'Art historian', '00000000-0000-4000-a000-000000000103');
select seed.insider('venice', 'Elena Foscolo', 'Elena, hotelier on the Giudecca', 'Hotelier', '00000000-0000-4000-a000-000000000104');
select seed.insider('venice', 'Pietro Dal Molin', 'Pietro, boatman', 'Boatman', '00000000-0000-4000-a000-000000000104');
select seed.insider('paris', 'Margaux Delacroix', 'Margaux, gallery owner in the Marais', 'Gallery owner', '00000000-0000-4000-a000-000000000105');
select seed.insider('paris', 'Antoine Brun', 'Antoine, sommelier', 'Sommelier', '00000000-0000-4000-a000-000000000106');
select seed.insider('saint-tropez', 'Raphaël Vidal', 'Raphaël, beach club host', 'Host', '00000000-0000-4000-a000-000000000107');
select seed.insider('saint-tropez', 'Clémence Arnaud', 'Clémence, chef', 'Chef', '00000000-0000-4000-a000-000000000107');
select seed.insider('london', 'Hugo Ashworth', 'Hugo, nightlife promoter', 'Nightlife promoter', '00000000-0000-4000-a000-000000000109');
select seed.insider('london', 'Imogen Clarke', 'Imogen, curator', 'Curator', '00000000-0000-4000-a000-000000000108');
select seed.insider('madrid', 'Álvaro Ruiz', 'Álvaro, chef', 'Chef', '00000000-0000-4000-a000-000000000110');
select seed.insider('madrid', 'Carmen Ortega', 'Carmen, flamenco teacher', 'Flamenco teacher', '00000000-0000-4000-a000-000000000110');
select seed.insider('new-york', 'Marcus Reed', 'Marcus, promoter downtown', 'Nightlife promoter', '00000000-0000-4000-a000-000000000111');
select seed.insider('new-york', 'Naomi Feld', 'Naomi, gallerist in Chelsea', 'Gallerist', '00000000-0000-4000-a000-000000000112');

-- ---------------------------------------------------------------------------
-- Venues: eight per city (all fictional)
-- ---------------------------------------------------------------------------
-- Milan
select seed.venue('milan', 'restaurant', 'Trattoria Ombra',
  'White tablecloths and slow-cooked Milanese classics in a small Brera room.',
  'Davide Colombo', 'Order the ossobuco and let them choose the wine. Ask for the back table by the bookcase.',
  'Brera', 'Via Fiori Oscuri 9, Milan', 45.4719, 9.1874, 3, 'Weeknights from 8.30', 'Smart casual', 'priority',
  '{cuisine.italian:1,dining_style.local-favourite:0.9,dining_style.quiet:0.7,dining_style.classic:0.6,vibe.historic:0.6}');
select seed.venue('milan', 'restaurant', 'Sottovoce',
  'Twelve seats at a counter facing the open kitchen; a tasting menu that changes weekly.',
  'Davide Colombo', 'Where chefs eat on their night off. Sit at the far end to watch the pass.',
  'Isola', 'Via Pastrengo 21, Milan', 45.4870, 9.1890, 4, 'Second seating, 9.30', 'Smart', 'guaranteed',
  '{cuisine.modern-european:1,dining_style.chefs-counter:1,dining_style.tasting-menu:0.9,vibe.contemporary:0.8,vibe.discreet:0.6}');
select seed.venue('milan', 'bar', 'Bar Vetro',
  'Cocktails built around amari in a mirrored 1950s room.',
  'Benedetta Sala', 'Go after an opening, around eleven, when the art crowd drifts in.',
  'Porta Venezia', 'Via Lazzaro Palazzi 4, Milan', 45.4780, 9.2060, 3, 'After 10.30pm', 'Smart casual', 'priority',
  '{nightlife.cocktail-bar:1,vibe.glamorous:0.6,vibe.historic:0.5,music.jazz:0.4}');
select seed.venue('milan', 'club', 'Magazzino 9',
  'A former tram depot that runs techno from midnight until long after sunrise.',
  'Benedetta Sala', 'Thursdays are the night. There''s a quieter mezzanine if you ask.',
  'Lambrate', 'Via Ventura 9, Milan', 45.4840, 9.2410, 2, 'Thursday to Saturday, after 1am', 'Black, relaxed', 'guaranteed',
  '{nightlife.club:1,nightlife.techno:1,music.techno:1,music.house:0.6,vibe.lively:0.9}');
select seed.venue('milan', 'hotel', 'Palazzo Serbelli',
  'Thirty-four rooms in an eighteenth-century palazzo, with a garden courtyard and a bar fashion people actually use.',
  'Benedetta Sala', 'Ask for the courtyard suites; the street side hears the trams.',
  'Quadrilatero', 'Via Bigli 12, Milan', 45.4692, 9.1949, 4, 'Book early for fashion and design weeks', null, 'priority',
  '{vibe.historic:0.9,vibe.glamorous:0.7,interest.fashion:0.8,vibe.discreet:0.7,dining_style.al-fresco:0.5}');
select seed.venue('milan', 'museum', 'Fondazione Ardesia',
  'A private foundation showing contemporary sculpture in a converted foundry.',
  'Benedetta Sala', 'Go on a weekday morning and ask about the rooftop installation; it isn''t always open.',
  'Tortona', 'Via Savona 41, Milan', 45.4520, 9.1640, 1, 'Weekday mornings', null, 'priority',
  '{interest.art:1,interest.design:0.8,interest.architecture:0.8,vibe.contemporary:0.9,vibe.discreet:0.5}');
select seed.venue('milan', 'guide', 'Design studios with Federica',
  'A morning inside working design studios most visitors never see.',
  'Benedetta Sala', 'Federica was a curator for years; her list of studios changes every season.',
  'Citywide', 'Meeting point shared on booking', 45.4654, 9.1859, 3, 'Mornings, outside Design Week', null, 'guaranteed',
  '{interest.design:1,interest.architecture:0.8,interest.art:0.6,pace.balanced:0.5}');
select seed.venue('milan', 'experience', 'Lake Como by vintage runabout',
  'A day on the lake in a 1960s wooden boat, with lunch in a villa garden.',
  'Davide Colombo', 'Leave Milan by eight. Lunch is the reason to go.',
  'Lake Como', 'Departs from Cernobbio', 45.8410, 9.0750, 4, 'April to October', 'Linen and flat shoes', 'guaranteed',
  '{vibe.waterside:1,interest.nature:0.9,vibe.romantic:0.7,dining_style.al-fresco:0.7,pace.relaxed:0.6}',
  '{4,5,6,7,8,9,10}');

-- Rome
select seed.venue('rome', 'restaurant', 'Osteria Sette Archi',
  'Roman pastas done properly, in a room that hasn''t changed since the seventies.',
  'Francesca Lombardi', 'The carbonara is the one. Skip dessert and walk to the gelateria on the corner.',
  'Monti', 'Via dei Serpenti 88, Rome', 41.8955, 12.4930, 2, 'Late lunch', 'Casual', 'priority',
  '{cuisine.italian:1,dining_style.local-favourite:1,vibe.historic:0.6,vibe.family:0.5}');
select seed.venue('rome', 'restaurant', 'Terrazza Aurelia',
  'Seafood on a rooftop terrace, with the city''s domes laid out below.',
  'Tommaso Greco', 'Book the corner table at sunset, and ask for the raw fish even if it isn''t on the menu.',
  'Aventino', 'Via di Santa Sabina 30, Rome', 41.8840, 12.4790, 4, 'Sunset, May to October', 'Smart', 'guaranteed',
  '{cuisine.seafood:1,cuisine.mediterranean:0.8,vibe.rooftop:1,vibe.romantic:0.9,dining_style.al-fresco:0.9,dining_style.scene:0.5}');
select seed.venue('rome', 'bar', 'Il Cardinale',
  'A bar hidden behind an antiquarian bookshop: negronis and low lamps.',
  'Tommaso Greco', 'Knock twice. If it''s full, mention us and a stool appears.',
  'Piazza Navona', 'Via dei Coronari 117, Rome', 41.9005, 12.4710, 3, 'After 10pm', 'Smart casual', 'priority',
  '{nightlife.cocktail-bar:1,vibe.hidden:1,vibe.discreet:0.7,vibe.historic:0.6}');
select seed.venue('rome', 'club', 'Notturno',
  'House and disco until five, under the arcades of an old slaughterhouse.',
  'Tommaso Greco', 'Sundays are the best-kept secret in Rome.',
  'Testaccio', 'Lungotevere Testaccio 2, Rome', 41.8770, 12.4740, 3, 'Fridays and Sundays after midnight', 'Smart, no sportswear', 'guaranteed',
  '{nightlife.club:1,music.house:0.9,music.disco:0.8,vibe.lively:0.9,nightlife.supper-club:0.3}');
select seed.venue('rome', 'hotel', 'Residenza Vetralla',
  'Twelve suites around a hidden garden, a few steps from the Pantheon.',
  'Francesca Lombardi', 'Ask for a garden suite. The owner hosts an aperitivo on Thursdays.',
  'Centro Storico', 'Via della Palombella 6, Rome', 41.8985, 12.4770, 4, 'All year', null, 'priority',
  '{vibe.discreet:0.9,vibe.historic:0.9,vibe.romantic:0.7,dining_style.al-fresco:0.4}');
select seed.venue('rome', 'museum', 'Palazzo Corvi collection',
  'A princely collection of Baroque painting, shown by appointment.',
  'Francesca Lombardi', 'The family still lives upstairs. Private visits after closing with a week''s notice.',
  'Via del Corso', 'Via del Corso 305, Rome', 41.8990, 12.4810, 2, 'After closing, by appointment', null, 'guaranteed',
  '{interest.art:1,interest.history:1,vibe.historic:1,vibe.discreet:0.6}');
select seed.venue('rome', 'guide', 'Underground Rome with Lorenzo',
  'Early-morning access to the excavations beneath the city''s churches.',
  'Francesca Lombardi', 'Lorenzo trained as an archaeologist. He has keys to doors that are usually closed.',
  'Citywide', 'Meeting point shared on booking', 41.8902, 12.4922, 3, '8am, before the crowds', 'Comfortable shoes', 'guaranteed',
  '{interest.history:1,interest.architecture:0.7,vibe.hidden:0.8,pace.balanced:0.4}');
select seed.venue('rome', 'experience', 'Scooter at dawn',
  'The city on a vintage scooter at six in the morning, ending with espresso at a baker''s back door.',
  'Tommaso Greco', 'The only time Rome is empty. Worth the alarm.',
  'Citywide', 'Pick-up from your hotel', 41.9028, 12.4964, 2, 'Sunrise', null, 'open',
  '{interest.history:0.6,interest.architecture:0.5,pace.packed:0.5,vibe.lively:0.4}');

-- Venice
select seed.venue('venice', 'restaurant', 'Osteria ai Do Remi',
  'Cicchetti and lagoon fish on the quiet side of Cannaregio.',
  'Pietro Dal Molin', 'Sit outside on the fondamenta. The fritto misto comes straight off the morning boats.',
  'Cannaregio', 'Fondamenta della Misericordia 2560, Venice', 45.4452, 12.3330, 2, 'Lunch', 'Casual', 'priority',
  '{cuisine.seafood:1,cuisine.italian:0.8,dining_style.local-favourite:1,vibe.waterside:0.9,dining_style.al-fresco:0.7}');
select seed.venue('venice', 'restaurant', 'Ca'' Lunetta',
  'A tasting menu of lagoon ingredients in a former boathouse on the Giudecca.',
  'Elena Foscolo', 'Take the boat they send. Arriving from the water is half the evening.',
  'Giudecca', 'Fondamenta San Biagio 802, Venice', 45.4275, 12.3220, 4, 'Dinner at eight', 'Smart', 'guaranteed',
  '{dining_style.tasting-menu:1,vibe.waterside:1,cuisine.seafood:0.8,cuisine.modern-european:0.8,vibe.romantic:0.8,vibe.discreet:0.6}');
select seed.venue('venice', 'bar', 'Bàcaro Sottoportego',
  'A standing-room wine bar under a covered passage: natural wine and tiny sandwiches.',
  'Pietro Dal Molin', 'Go at seven with the gondoliers and point at what you want.',
  'San Polo', 'Sottoportego dei Do Mori 429, Venice', 45.4385, 12.3355, 1, 'Early evening', 'Casual', 'open',
  '{nightlife.wine-bar:1,dining_style.local-favourite:0.8,vibe.hidden:0.7,interest.wine:0.7}');
select seed.venue('venice', 'club', 'Squero Nero',
  'Late nights in a former boatyard near the Arsenale, mostly during the Biennale.',
  'Elena Foscolo', 'It only really comes alive in Biennale season, but then it is the place.',
  'Castello', 'Fondamenta dell''Arsenale 2177, Venice', 45.4350, 12.3500, 3, 'Biennale weekends after midnight', 'Relaxed', 'priority',
  '{nightlife.club:0.8,nightlife.live-music:0.6,music.house:0.6,vibe.lively:0.7,interest.art:0.4}',
  '{4,5,6,7,8,9,10,11}');
select seed.venue('venice', 'hotel', 'Locanda Giudecca Sette',
  'Nine rooms in a garden house on the Giudecca, with a private launch to San Marco.',
  'Pietro Dal Molin', 'The quietest beds in Venice. The launch runs until one in the morning.',
  'Giudecca', 'Calle del Forno 7, Venice', 45.4270, 12.3290, 4, 'All year', null, 'priority',
  '{vibe.discreet:1,vibe.waterside:0.9,vibe.romantic:0.8,dining_style.al-fresco:0.5}');
select seed.venue('venice', 'museum', 'Casa dei Vetri',
  'A private glass collection in a Gothic palazzo, shown by its owner.',
  'Elena Foscolo', 'Ask for the evening visit; she lights the rooms with candles.',
  'Dorsoduro', 'Rio Terà dei Catecumeni 130, Venice', 45.4300, 12.3330, 2, 'Evenings, by appointment', null, 'guaranteed',
  '{interest.art:0.9,interest.design:0.9,interest.history:0.8,vibe.historic:1,vibe.discreet:0.7}');
select seed.venue('venice', 'guide', 'The outer lagoon with Pietro',
  'A day among the islands the vaporetti don''t reach.',
  'Elena Foscolo', 'Pietro knows the lagoon better than anyone. Bring a jumper, even in June.',
  'The lagoon', 'Departs from the Fondamenta Nove', 45.4430, 12.3410, 3, 'Spring and autumn mornings', null, 'priority',
  '{interest.nature:0.9,vibe.waterside:1,interest.history:0.6,pace.relaxed:0.7}');
select seed.venue('venice', 'experience', 'Rowing at dusk',
  'Learn to row standing up, the Venetian way, with a rowing club that has trained gondoliers for a century.',
  'Pietro Dal Molin', 'Harder than it looks. Finish with a spritz on the boat.',
  'Cannaregio', 'Fondamenta dei Ormesini 1, Venice', 45.4460, 12.3270, 2, 'An hour before sunset', 'Flat shoes', 'open',
  '{interest.sport:0.8,vibe.waterside:1,interest.history:0.5,vibe.romantic:0.5}');

-- Paris
select seed.venue('paris', 'restaurant', 'Bistrot Clément',
  'A zinc bar, twelve tables, and the best roast chicken on the Left Bank.',
  'Antoine Brun', 'Lunch on a weekday, and ask for whatever Burgundy they''re pouring by the glass.',
  'Saint-Germain', 'Rue de l''Abbaye 11, Paris', 48.8545, 2.3355, 2, 'Weekday lunch', 'Casual', 'priority',
  '{cuisine.french:1,dining_style.local-favourite:1,dining_style.classic:0.6,interest.wine:0.6}');
select seed.venue('paris', 'restaurant', 'Maison Ferrand',
  'Eight courses at a single long table in a seventeenth-century hôtel particulier.',
  'Margaux Delacroix', 'Thursday''s guest-chef nights are the most interesting cooking in Paris right now.',
  'Le Marais', 'Rue des Francs-Bourgeois 44, Paris', 48.8580, 2.3600, 4, 'Thursday evenings', 'Smart', 'guaranteed',
  '{dining_style.tasting-menu:1,cuisine.french:0.9,cuisine.modern-european:0.8,vibe.historic:0.8,vibe.discreet:0.7}');
select seed.venue('paris', 'bar', 'Le Salon Bleu',
  'Cocktails and a jazz trio in a velvet room above a former cabaret.',
  'Antoine Brun', 'After midnight the musicians from the clubs downstairs come up to play.',
  'Pigalle', 'Rue Frochot 6, Paris', 48.8820, 2.3370, 3, 'After 11pm', 'Smart', 'priority',
  '{nightlife.cocktail-bar:1,music.jazz:1,nightlife.live-music:0.8,nightlife.supper-club:0.6,vibe.glamorous:0.6,vibe.hidden:0.5}');
select seed.venue('paris', 'club', 'Sous-Sol',
  'A low-ceilinged basement with a serious sound system and no photographs.',
  'Margaux Delacroix', 'The no-phone rule is why the fashion crowd comes. Saturdays, after two.',
  'Oberkampf', 'Rue Saint-Maur 102, Paris', 48.8660, 2.3800, 2, 'Saturday after 2am', 'Dark, relaxed', 'guaranteed',
  '{nightlife.club:1,nightlife.techno:0.9,music.techno:0.9,music.house:0.7,vibe.discreet:0.8,vibe.lively:0.8}');
select seed.venue('paris', 'hotel', 'Hôtel de Vauclair',
  'Twenty-two rooms with a library bar, a courtyard garden and staff who remember your name.',
  'Margaux Delacroix', 'The top-floor rooms have terraces over the rooftops. Ask early.',
  'Le Marais', 'Rue Charlot 31, Paris', 48.8625, 2.3630, 4, 'All year', null, 'priority',
  '{vibe.discreet:0.9,vibe.historic:0.7,vibe.romantic:0.7,interest.art:0.4}');
select seed.venue('paris', 'museum', 'Fondation Delorme',
  'Post-war abstraction in a modernist villa at the edge of the Bois de Boulogne.',
  'Margaux Delacroix', 'The garden pavilion holds the best room, and it closes at four.',
  'Auteuil', 'Rue du Docteur Blanche 16, Paris', 48.8500, 2.2650, 1, 'Weekday afternoons', null, 'priority',
  '{interest.art:1,interest.architecture:0.9,vibe.contemporary:0.7,vibe.discreet:0.6}');
select seed.venue('paris', 'guide', 'Behind the Louvre with Isabelle',
  'Two hours with the collection, led by a former conservator, starting before the doors open.',
  'Margaux Delacroix', 'Isabelle spent twenty years in the conservation studios. She knows where to stand.',
  'Louvre', 'Meeting point shared on booking', 48.8606, 2.3376, 3, 'Before opening', 'Comfortable shoes', 'guaranteed',
  '{interest.art:1,interest.history:0.9,pace.balanced:0.5}');
select seed.venue('paris', 'experience', 'An afternoon in a couture atelier',
  'Inside a working couture atelier in the 8th, with a fitting if you''d like one.',
  'Margaux Delacroix', 'Book it outside Fashion Week, when they actually have time for you.',
  'Golden Triangle', 'Avenue Montaigne, address shared on booking', 48.8660, 2.3050, 4, 'Weekday afternoons', null, 'priority',
  '{interest.fashion:1,interest.design:0.7,interest.shopping:0.6,vibe.glamorous:0.6}');

-- Saint-Tropez
select seed.venue('saint-tropez', 'restaurant', 'Sous la Treille',
  'Provençal cooking under a vine-covered trellis in the old village.',
  'Clémence Arnaud', 'Order the tian and the lamb. Come at nine, when the square empties.',
  'Old village', 'Place de l''Ormeau 3, Saint-Tropez', 43.2705, 6.6400, 3, 'Late dinner', 'Smart casual', 'priority',
  '{cuisine.mediterranean:1,cuisine.french:0.9,dining_style.al-fresco:1,dining_style.local-favourite:0.8,vibe.romantic:0.7}',
  '{4,5,6,7,8,9,10}');
select seed.venue('saint-tropez', 'restaurant', 'Le Ponton Rose',
  'Grilled fish on a pink-painted pontoon at the end of the harbour.',
  'Raphaël Vidal', 'Lunch, not dinner. Arrive by boat if you can; they''ll tie you up.',
  'The port', 'Môle Jean Réveille, Saint-Tropez', 43.2735, 6.6395, 4, 'Long lunches', 'Resort', 'guaranteed',
  '{cuisine.seafood:1,vibe.waterside:1,cuisine.mediterranean:0.8,dining_style.scene:0.8,vibe.glamorous:0.7}',
  '{5,6,7,8,9}');
select seed.venue('saint-tropez', 'bar', 'Le Belvédère des Pêcheurs',
  'Rosé and the last of the sun on a terrace above the fishermen''s beach.',
  'Clémence Arnaud', 'The locals'' sunset spot. Go at eight, leave at ten.',
  'La Ponche', 'Rue des Remparts 12, Saint-Tropez', 43.2722, 6.6420, 2, 'Sunset', 'Relaxed', 'open',
  '{nightlife.wine-bar:0.8,vibe.waterside:0.8,dining_style.al-fresco:0.7,vibe.romantic:0.6}',
  '{5,6,7,8,9}');
select seed.venue('saint-tropez', 'club', 'Minuit Plage',
  'The night ends here: dancing on the sand until the sun comes up.',
  'Raphaël Vidal', 'Midnight is too early. Tables go to people we call ahead for.',
  'Pampelonne', 'Route de Tahiti, Ramatuelle', 43.2400, 6.6600, 4, 'After 1am in July and August', 'Glamorous', 'guaranteed',
  '{nightlife.club:1,vibe.glamorous:1,vibe.lively:1,music.house:0.9,music.disco:0.6,dining_style.scene:0.5}',
  '{6,7,8}');
select seed.venue('saint-tropez', 'hotel', 'La Bastide Silencieuse',
  'A farmhouse hotel among the vines, ten minutes and a world away from the port.',
  'Clémence Arnaud', 'Ask for the rooms by the pool house. Breakfast is figs from the garden.',
  'Gassin', 'Chemin des Vignes, Gassin', 43.2550, 6.5850, 4, 'April to October', null, 'priority',
  '{vibe.discreet:1,vibe.romantic:0.8,pace.relaxed:0.7,interest.wellness:0.6,dining_style.al-fresco:0.6}',
  '{4,5,6,7,8,9,10}');
select seed.venue('saint-tropez', 'museum', 'Musée de la Lumière',
  'A small museum of Provençal painters in a former chapel above the port.',
  'Clémence Arnaud', 'Twenty minutes is enough, and it''s empty at lunchtime.',
  'Old village', 'Rue de la Citadelle 2, Saint-Tropez', 43.2715, 6.6430, 1, 'Lunchtime', null, 'open',
  '{interest.art:0.9,vibe.historic:0.7,interest.history:0.6}');
select seed.venue('saint-tropez', 'guide', 'The vineyards with Arnaud',
  'A sommelier''s day through the hillside estates behind Ramatuelle.',
  'Raphaël Vidal', 'Arnaud knows which estates still let you taste in the cellar.',
  'Ramatuelle', 'Pick-up from your hotel', 43.2160, 6.6110, 3, 'Late spring and early autumn', null, 'priority',
  '{interest.wine:1,interest.nature:0.6,pace.relaxed:0.6}',
  '{4,5,6,7,8,9,10}');
select seed.venue('saint-tropez', 'experience', 'A day on the water',
  'A crewed day boat to the hidden coves beyond Cap Camarat.',
  'Raphaël Vidal', 'Leave at ten, swim at noon, lunch on a beach you can only reach by sea.',
  'The port', 'Departs from the harbour', 43.2730, 6.6380, 4, 'June to September', 'Swimwear and linen', 'guaranteed',
  '{vibe.waterside:1,interest.nature:0.8,pace.relaxed:0.7,vibe.glamorous:0.6}',
  '{5,6,7,8,9}');

-- London
select seed.venue('london', 'restaurant', 'The Larder Room',
  'Seasonal British cooking in a townhouse dining room, with a fire in winter.',
  'Imogen Clarke', 'Sunday lunch is the thing. The room upstairs seats eight and can be taken privately.',
  'Marylebone', 'Devonshire Place 18, London', 51.5220, -0.1510, 3, 'Sunday lunch', 'Smart casual', 'priority',
  '{cuisine.modern-european:1,dining_style.quiet:0.8,dining_style.classic:0.6,vibe.discreet:0.6,vibe.family:0.4}');
select seed.venue('london', 'restaurant', 'Kiyomi',
  'Ten seats around a cypress counter: omakase from a chef who trained in Kanazawa.',
  'Hugo Ashworth', 'Book the 9pm sitting. The sake pairing is worth it.',
  'Mayfair', 'Shepherd Market 5, London', 51.5065, -0.1475, 4, 'The 9pm sitting', 'Smart', 'guaranteed',
  '{cuisine.japanese:1,dining_style.chefs-counter:1,dining_style.tasting-menu:0.8,vibe.discreet:0.8}');
select seed.venue('london', 'bar', 'The Lamplighter''s',
  'A cocktail bar behind an unmarked door, with booths and a pianist after ten.',
  'Hugo Ashworth', 'Ask for the back booth. The pianist takes requests until one.',
  'Soho', 'Meard Street 3, London', 51.5130, -0.1335, 3, 'After 10pm', 'Smart casual', 'priority',
  '{nightlife.cocktail-bar:1,vibe.hidden:0.8,music.jazz:0.7,nightlife.live-music:0.6,vibe.glamorous:0.5}');
select seed.venue('london', 'club', 'Arch 42',
  'Techno under the railway arches, on a sound system the owners built themselves.',
  'Hugo Ashworth', 'Saturday is for regulars. We''ll put you on the list; arrive before two.',
  'Shoreditch', 'Arch 42, Rivington Street, London', 51.5270, -0.0800, 2, 'Saturday, before 2am', 'Relaxed', 'guaranteed',
  '{nightlife.club:1,nightlife.techno:1,music.techno:1,vibe.lively:0.9}');
select seed.venue('london', 'hotel', 'Eversley House',
  'A discreet townhouse hotel with twenty rooms and a members'' bar in the basement.',
  'Imogen Clarke', 'The garden suites have their own entrance. Very useful.',
  'Belgravia', 'Chester Row 22, London', 51.4935, -0.1530, 4, 'All year', null, 'priority',
  '{vibe.discreet:1,vibe.historic:0.7,vibe.glamorous:0.5}');
select seed.venue('london', 'museum', 'The Hollins Collection',
  'A collector''s house of drawings and decorative arts, kept as he left it.',
  'Imogen Clarke', 'Thursday evenings are candlelit and almost empty.',
  'Bloomsbury', 'Great James Street 9, London', 51.5210, -0.1170, 1, 'Thursday evenings', null, 'priority',
  '{interest.art:0.9,vibe.historic:0.9,interest.design:0.8,interest.history:0.8}');
select seed.venue('london', 'guide', 'Savile Row with Edward',
  'A morning with a retired cutter: three tailors, two shirtmakers and a hatter.',
  'Imogen Clarke', 'Edward cut suits for forty years. The tailors open their workrooms for him.',
  'Mayfair', 'Meeting point shared on booking', 51.5105, -0.1405, 3, 'Weekday mornings', 'Smart', 'priority',
  '{interest.fashion:1,interest.shopping:0.8,interest.history:0.5}');
select seed.venue('london', 'experience', 'Polo on Sunday',
  'A box at a Sunday polo match in Berkshire, with lunch.',
  'Hugo Ashworth', 'June and July are best. Bring a hat, and flat shoes for treading in the divots.',
  'Berkshire', 'Directions shared on booking', 51.4300, -0.6300, 4, 'Summer Sundays', 'Summer smart', 'priority',
  '{interest.sport:1,vibe.glamorous:0.7,dining_style.al-fresco:0.6,vibe.family:0.4}',
  '{5,6,7,8}');

-- Madrid
select seed.venue('madrid', 'restaurant', 'Taberna Doce Vientos',
  'Tiled walls, marble tables and the city''s most serious croquetas.',
  'Álvaro Ruiz', 'Stand at the bar at one; it fills at two. The jamón is carved to order.',
  'La Latina', 'Calle de la Cava Baja 21, Madrid', 40.4115, -3.7085, 2, 'Lunch at the bar', 'Casual', 'priority',
  '{cuisine.spanish:1,dining_style.local-favourite:1,vibe.historic:0.7,vibe.lively:0.7}');
select seed.venue('madrid', 'restaurant', 'Brasa',
  'Live-fire cooking in a former printworks, with a cellar of old Riojas.',
  'Álvaro Ruiz', 'Ask for the chef''s table by the grill. Dinner in Madrid starts at ten.',
  'Salamanca', 'Calle de Lagasca 66, Madrid', 40.4290, -3.6855, 4, 'From 10pm', 'Smart', 'priority',
  '{cuisine.grill:1,cuisine.spanish:0.8,dining_style.late-night:0.9,dining_style.scene:0.7,interest.wine:0.6}');
select seed.venue('madrid', 'bar', 'Azotea Sol',
  'Rooftop cocktails over the old city, looking out to the Royal Palace.',
  'Carmen Ortega', 'Sunset in spring and autumn. In summer, after eleven, when the heat breaks.',
  'Sol', 'Calle del Arenal 15, Madrid', 40.4175, -3.7065, 3, 'Sunset', 'Smart casual', 'open',
  '{vibe.rooftop:1,nightlife.cocktail-bar:0.9,dining_style.scene:0.6,vibe.lively:0.6}');
select seed.venue('madrid', 'club', 'Sala Ultramar',
  'A grand old ballroom turned club: Latin and house until dawn.',
  'Carmen Ortega', 'Nobody arrives before two. Wear something you can dance in.',
  'Malasaña', 'Calle de San Vicente Ferrer 40, Madrid', 40.4255, -3.7055, 3, 'Friday and Saturday after 2am', 'Dress to dance', 'priority',
  '{nightlife.club:1,vibe.lively:1,music.latin:0.9,music.house:0.8,vibe.glamorous:0.5}');
select seed.venue('madrid', 'hotel', 'Palacio de las Letras',
  'A restored palace in the literary quarter, with a spa in the old cisterns.',
  'Álvaro Ruiz', 'The cistern spa is worth booking even if you stay elsewhere.',
  'Barrio de las Letras', 'Calle del Prado 18, Madrid', 40.4145, -3.6985, 4, 'All year', null, 'priority',
  '{vibe.historic:0.9,interest.wellness:0.8,vibe.discreet:0.6}');
select seed.venue('madrid', 'museum', 'Colección Ibarra',
  'Spanish masters in a Salamanca mansion, by appointment.',
  'Carmen Ortega', 'Ask for the Goya room. It''s usually closed.',
  'Salamanca', 'Calle de Serrano 92, Madrid', 40.4330, -3.6870, 2, 'By appointment', null, 'guaranteed',
  '{interest.art:1,interest.history:0.9,vibe.historic:0.9,vibe.discreet:0.6}');
select seed.venue('madrid', 'guide', 'The Prado with Inés',
  'An art historian''s two hours with the Velázquez and Goya rooms, ahead of the crowds.',
  'Carmen Ortega', 'She''ll show you the three paintings that explain all the others.',
  'Paseo del Prado', 'Meeting point shared on booking', 40.4138, -3.6921, 3, 'Opening time', null, 'priority',
  '{interest.art:1,interest.history:0.9,pace.balanced:0.4}');
select seed.venue('madrid', 'experience', 'Flamenco in a private patio',
  'An intimate flamenco performance in a courtyard house, for twelve guests.',
  'Carmen Ortega', 'Not a show for tourists. The family that hosts it has danced for four generations.',
  'Lavapiés', 'Address shared on booking', 40.4085, -3.7010, 3, 'Late evening', null, 'guaranteed',
  '{nightlife.live-music:0.8,music.latin:0.7,vibe.discreet:0.6,vibe.romantic:0.6,interest.history:0.4}');

-- New York
select seed.venue('new-york', 'restaurant', 'Ferrante''s',
  'Red sauce and martinis in a corner room that''s been here since 1958.',
  'Marcus Reed', 'Walk in at 5.30 for the bar, or let us find you a table later. The veal parm is non-negotiable.',
  'West Village', 'Bedford Street 112, New York', 40.7320, -74.0045, 3, 'Early or very late', 'Smart casual', 'priority',
  '{cuisine.italian:1,dining_style.classic:0.9,dining_style.scene:0.7,vibe.historic:0.7,cuisine.american:0.6,vibe.family:0.5}');
select seed.venue('new-york', 'restaurant', 'Saltwater',
  'Raw bar and wood-grilled fish in a former shipping office.',
  'Naomi Feld', 'Sit at the oyster bar. There''s a late seating after eleven for the industry.',
  'Tribeca', 'Duane Street 155, New York', 40.7170, -74.0090, 4, 'The late seating', 'Smart', 'priority',
  '{cuisine.seafood:1,dining_style.scene:0.8,cuisine.american:0.7,dining_style.late-night:0.7,vibe.glamorous:0.6}');
select seed.venue('new-york', 'bar', 'The Ledger Room',
  'A speakeasy in an old bank vault in the Financial District. Reservations only.',
  'Marcus Reed', 'The vault door is real. Tell us an hour ahead and we''ll hold a booth.',
  'Financial District', 'William Street 40, New York', 40.7060, -74.0090, 3, 'After 9pm', 'Smart', 'guaranteed',
  '{nightlife.cocktail-bar:1,vibe.hidden:1,vibe.discreet:0.8,vibe.glamorous:0.6}');
select seed.venue('new-york', 'club', 'Underpass',
  'A Brooklyn warehouse with a twelve-hour licence and a garden for the morning after.',
  'Marcus Reed', 'Sunday mornings in the garden are the reward for staying up.',
  'Bushwick', 'Johnson Avenue 290, Brooklyn', 40.7070, -73.9330, 2, 'Saturday night into Sunday', 'Relaxed', 'priority',
  '{nightlife.club:1,nightlife.techno:1,music.techno:1,vibe.lively:0.9,music.house:0.7}');
select seed.venue('new-york', 'hotel', 'Hotel Bancroft',
  'A converted printworks in SoHo with a library bar and a rooftop pool.',
  'Naomi Feld', 'The library bar is where deals get done. The rooftop opens in May.',
  'SoHo', 'Greene Street 77, New York', 40.7235, -74.0010, 4, 'All year', null, 'priority',
  '{vibe.contemporary:0.8,vibe.discreet:0.7,vibe.rooftop:0.6,interest.design:0.6}');
select seed.venue('new-york', 'museum', 'The Aldridge Foundation',
  'American modernism in an Upper East Side townhouse.',
  'Naomi Feld', 'Tuesday afternoons are by invitation, and we can put you on the list.',
  'Upper East Side', 'East 70th Street 11, New York', 40.7700, -73.9660, 1, 'Tuesday afternoons', null, 'priority',
  '{interest.art:1,interest.architecture:0.6,vibe.discreet:0.6,vibe.historic:0.6}');
select seed.venue('new-york', 'guide', 'Chelsea galleries with Theo',
  'A gallerist''s walk through the week''s openings, with introductions.',
  'Naomi Feld', 'Theo knows every director in Chelsea. Thursdays, when the shows open.',
  'Chelsea', 'Meeting point shared on booking', 40.7480, -74.0040, 3, 'Thursday evenings', null, 'priority',
  '{interest.art:1,interest.design:0.6,interest.shopping:0.4}');
select seed.venue('new-york', 'experience', 'Sunset sail on the Hudson',
  'A classic schooner around the harbour at sunset, chartered privately.',
  'Marcus Reed', 'Bring a sweater. The light on the skyline at eight is the whole point.',
  'Hudson River', 'Departs from North Cove', 40.7140, -74.0170, 4, 'May to October', null, 'guaranteed',
  '{vibe.waterside:1,vibe.romantic:0.8,interest.nature:0.5,vibe.glamorous:0.5}',
  '{5,6,7,8,9,10}');

-- ---------------------------------------------------------------------------
-- Partners, agreements and contacts (for every venue with guaranteed access)
-- ---------------------------------------------------------------------------
select seed.partnership('Ombra Hospitality', 'group', 'Sottovoce', '00000000-0000-4000-a000-000000000101', 2, 24, 8, 'Two counter seats held nightly until 6pm.', 'Marta Galli', 'Maître d''', '+447700900201');
select seed.partnership('Ombra Hospitality', 'group', 'Trattoria Ombra', '00000000-0000-4000-a000-000000000101', 1, 12, 5, 'Back table held on request; release by 5pm.', 'Paolo Neri', 'Owner', '+447700900202');
select seed.partnership('Magazzino 9', 'venue', 'Magazzino 9', '00000000-0000-4000-a000-000000000102', 3, 4, 0, 'Guest list and mezzanine table, Thursday to Saturday.', 'Sergio Villa', 'Door', '+447700900203');
select seed.partnership('Federica Longhi', 'individual', 'Design studios with Federica', '00000000-0000-4000-a000-000000000101', 1, 48, 10, 'Private mornings, two days'' notice.', 'Federica Longhi', 'Guide', '+447700900204');
select seed.partnership('Lago Classic Boats', 'agency', 'Lake Como by vintage runabout', '00000000-0000-4000-a000-000000000101', 1, 72, 12, 'One boat held per day in season.', 'Andrea Riva', 'Captain', '+447700900205');
select seed.partnership('Terrazza Aurelia', 'venue', 'Terrazza Aurelia', '00000000-0000-4000-a000-000000000103', 2, 24, 8, 'Two terrace tables held until 4pm.', 'Valerio Conti', 'Maître d''', '+447700900206');
select seed.partnership('Notturno', 'venue', 'Notturno', '00000000-0000-4000-a000-000000000103', 2, 6, 0, 'Table and list, Friday and Sunday.', 'Tommaso Greco', 'Promoter', '+447700900207');
select seed.partnership('Famiglia Corvi', 'individual', 'Palazzo Corvi collection', '00000000-0000-4000-a000-000000000103', 1, 168, 0, 'After-hours visits, one week''s notice.', 'Ludovica Corvi', 'Owner', '+447700900208');
select seed.partnership('Lorenzo Bassi', 'individual', 'Underground Rome with Lorenzo', '00000000-0000-4000-a000-000000000103', 1, 48, 10, 'Early access tours.', 'Lorenzo Bassi', 'Guide', '+447700900209');
select seed.partnership('Ca'' Lunetta', 'venue', 'Ca'' Lunetta', '00000000-0000-4000-a000-000000000104', 1, 24, 8, 'One table nightly, boat pick-up included.', 'Giorgio Pavan', 'Maître d''', '+447700900210');
select seed.partnership('Casa dei Vetri', 'individual', 'Casa dei Vetri', '00000000-0000-4000-a000-000000000104', 1, 72, 0, 'Evening visits by appointment.', 'Margherita Barovier', 'Owner', '+447700900211');
select seed.partnership('Maison Ferrand', 'venue', 'Maison Ferrand', '00000000-0000-4000-a000-000000000105', 2, 24, 10, 'Two seats at the long table nightly until noon.', 'Hélène Roux', 'Maîtresse d''hôtel', '+447700900212');
select seed.partnership('Sous-Sol', 'venue', 'Sous-Sol', '00000000-0000-4000-a000-000000000106', 3, 4, 0, 'List and booth, Friday and Saturday.', 'Karim Benali', 'Door', '+447700900213');
select seed.partnership('Isabelle Marchal', 'individual', 'Behind the Louvre with Isabelle', '00000000-0000-4000-a000-000000000105', 1, 48, 10, 'Before-opening tours, Tuesday to Saturday.', 'Isabelle Marchal', 'Guide', '+447700900214');
select seed.partnership('Le Ponton Rose', 'venue', 'Le Ponton Rose', '00000000-0000-4000-a000-000000000107', 2, 24, 8, 'Pontoon tables held for lunch.', 'Bastien Roux', 'Host', '+447700900215');
select seed.partnership('Minuit Plage', 'venue', 'Minuit Plage', '00000000-0000-4000-a000-000000000107', 2, 12, 5, 'Two tables in July and August.', 'Raphaël Vidal', 'Host', '+447700900216');
select seed.partnership('Riviera Day Boats', 'agency', 'A day on the water', '00000000-0000-4000-a000-000000000107', 1, 48, 12, 'One crewed boat held daily in season.', 'Yann Le Goff', 'Captain', '+447700900217');
select seed.partnership('Kiyomi', 'venue', 'Kiyomi', '00000000-0000-4000-a000-000000000109', 2, 24, 0, 'Two seats at the 9pm sitting until 3pm.', 'Kenji Mori', 'Chef', '+447700900218');
select seed.partnership('Arch 42', 'venue', 'Arch 42', '00000000-0000-4000-a000-000000000109', 3, 4, 0, 'List, Friday and Saturday.', 'Hugo Ashworth', 'Promoter', '+447700900219');
select seed.partnership('Colección Ibarra', 'individual', 'Colección Ibarra', '00000000-0000-4000-a000-000000000110', 1, 72, 0, 'Visits by appointment, including the Goya room.', 'Beatriz Ibarra', 'Curator', '+447700900220');
select seed.partnership('Casa Ortega', 'individual', 'Flamenco in a private patio', '00000000-0000-4000-a000-000000000110', 1, 48, 10, 'Four seats held for each performance.', 'Carmen Ortega', 'Host', '+447700900221');
select seed.partnership('The Ledger Room', 'venue', 'The Ledger Room', '00000000-0000-4000-a000-000000000111', 2, 2, 0, 'Booth held with an hour''s notice.', 'Ray Delgado', 'Manager', '+12125550161');
select seed.partnership('Hudson Classic Sail', 'agency', 'Sunset sail on the Hudson', '00000000-0000-4000-a000-000000000111', 1, 48, 12, 'One private charter per evening in season.', 'Jo Whitaker', 'Captain', '+12125550162');

-- Fashion weeks: no guarantees at the Milan partners.
insert into public.agreement_blackouts (agreement_id, during, note)
select a.id, daterange(current_date + 60, current_date + 67), 'Fashion week: no guaranteed tables'
from public.partner_agreements a join public.venues v on v.id = a.venue_id
join public.cities c on c.id = v.city_id where c.slug = 'milan';
-- Maison Ferrand is closed for a private event this coming Friday.
insert into public.agreement_blackouts (agreement_id, during, note)
select a.id,
  daterange(current_date + ((5 - extract(isodow from current_date)::int + 7) % 7),
            current_date + ((5 - extract(isodow from current_date)::int + 7) % 7) + 1),
  'Private event'
from public.partner_agreements a where a.venue_id = seed.venue_id('Maison Ferrand');

-- ---------------------------------------------------------------------------
-- Members: five with clearly different tastes, plus the App Review account
-- ---------------------------------------------------------------------------
select seed.member('00000000-0000-4000-b000-000000000001', 'max@members.in.example', 'Max Lindqvist', 'Max',
  '+447700900301', '00000000-0000-4000-a000-000000000011', null, 'Stockholm', 'monthly',
  '{london,paris,new-york}', '{en,sv}', 'M. Lind',
  '{nightlife.techno:1,music.techno:1,nightlife.club:0.9,dining_style.late-night:0.9,music.house:0.8,vibe.lively:0.8,cuisine.japanese:0.7,dining_style.scene:0.6,cuisine.grill:0.5,interest.design:0.5,interest.art:0.4,pace.packed:1,spend.3:1,dining_style.tasting-menu:-0.4,dining_style.classic:-0.5,nightlife.none:-1}',
  'active', 'stripe', 'core_1m_usd', 18, false);
select seed.member('00000000-0000-4000-b000-000000000002', 'helene@members.in.example', 'Hélène Vasseur', 'Hélène',
  '+447700900302', '00000000-0000-4000-a000-000000000012', 'london', null, 'monthly',
  '{milan,venice,paris}', '{fr,en,it}', null,
  '{interest.art:1,interest.architecture:1,interest.design:0.9,dining_style.quiet:0.9,vibe.discreet:0.9,dining_style.chefs-counter:0.8,cuisine.japanese:0.8,nightlife.wine-bar:0.8,music.classical:0.8,vibe.contemporary:0.8,pace.relaxed:0.8,cuisine.plant-led:0.6,cuisine.modern-european:0.6,music.jazz:0.6,spend.3:1,dietary.vegetarian:1,nightlife.club:-0.8,dining_style.scene:-0.7}',
  'active', 'stripe', 'core_6m_usd', 95, false);
select seed.member('00000000-0000-4000-b000-000000000003', 'james@members.in.example', 'James Whitmore', 'James',
  '+12125550103', '00000000-0000-4000-a000-000000000011', 'new-york', null, 'quarterly',
  '{rome,saint-tropez,london}', '{en}', null,
  '{vibe.family:1,nightlife.none:1,cuisine.italian:0.9,dining_style.classic:0.8,dining_style.al-fresco:0.8,cuisine.seafood:0.8,pace.balanced:0.8,interest.history:0.8,interest.nature:0.7,dining_style.local-favourite:0.6,cuisine.mediterranean:0.6,interest.sport:0.6,vibe.waterside:0.6,spend.4:1,dietary.nut-allergy:1,nightlife.club:-1,dining_style.late-night:-0.8}',
  'active', 'stripe', 'core_6m_usd', 40, false);
select seed.member('00000000-0000-4000-b000-000000000004', 'leila@members.in.example', 'Leila Haddad', 'Leila',
  '+447700900304', '00000000-0000-4000-a000-000000000012', null, 'Dubai', 'monthly',
  '{paris,madrid,london}', '{ar,fr,en}', null,
  '{interest.wellness:1,pace.relaxed:1,cuisine.plant-led:0.9,cuisine.mediterranean:0.8,dining_style.quiet:0.8,interest.nature:0.8,vibe.discreet:0.8,nightlife.none:0.7,cuisine.middle-eastern:0.6,dining_style.al-fresco:0.6,interest.design:0.5,nightlife.lounge:0.3,spend.4:1,dietary.gluten-free:1,dietary.no-alcohol:1,nightlife.techno:-0.9,nightlife.club:-0.6}',
  'cancelling', 'stripe', 'core_1m_usd', 9, true);
select seed.member('00000000-0000-4000-b000-000000000005', 'celeste@members.in.example', 'Celeste Ward', 'Celeste',
  '+12125550105', '00000000-0000-4000-a000-000000000011', 'new-york', null, 'weekly',
  '{milan,paris,london,new-york}', '{en,it}', null,
  '{interest.fashion:1,dining_style.scene:1,vibe.glamorous:1,nightlife.cocktail-bar:0.9,nightlife.supper-club:0.9,pace.packed:0.9,interest.shopping:0.8,cuisine.japanese:0.8,cuisine.italian:0.7,nightlife.lounge:0.7,music.disco:0.7,interest.art:0.6,vibe.rooftop:0.6,spend.4:1,dietary.pescatarian:1,dining_style.quiet:-0.5}',
  'past_due', 'stripe', 'core_1m_usd', -2, false);
-- App Review: complimentary, data in place, onboarding not yet done (reviewers see it).
select seed.member('00000000-0000-4000-b000-000000000099', 'review@in.example', 'Alex Morgan', 'Alex',
  '+447700900399', '00000000-0000-4000-a000-000000000011', 'london', null, 'monthly',
  '{paris,milan}', '{en}', 'Morgan', '{}', 'active', 'complimentary', null, null, false, false);

insert into public.member_exclusions (member_id, tag_id, venue_id, note) values
  ('00000000-0000-4000-b000-000000000001', null, null, 'Nothing with a strict dress code.'),
  ('00000000-0000-4000-b000-000000000002', seed.tag('nightlife.club'), null, null),
  ('00000000-0000-4000-b000-000000000002', null, null, 'Nothing loud or scene-y.'),
  ('00000000-0000-4000-b000-000000000003', seed.tag('nightlife.club'), null, null),
  ('00000000-0000-4000-b000-000000000003', null, null, 'Dinner no later than 7.30 when the girls are with us.'),
  ('00000000-0000-4000-b000-000000000004', null, null, 'No smoking terraces.'),
  ('00000000-0000-4000-b000-000000000005', null, seed.venue_id('Ferrante''s'), null),
  ('00000000-0000-4000-b000-000000000005', null, null, 'Never seat me near the kitchen.');

insert into public.saved_venues (member_id, venue_id) values
  ('00000000-0000-4000-b000-000000000001', seed.venue_id('Arch 42')),
  ('00000000-0000-4000-b000-000000000001', seed.venue_id('Underpass')),
  ('00000000-0000-4000-b000-000000000002', seed.venue_id('Casa dei Vetri')),
  ('00000000-0000-4000-b000-000000000002', seed.venue_id('Fondazione Ardesia')),
  ('00000000-0000-4000-b000-000000000003', seed.venue_id('Underground Rome with Lorenzo')),
  ('00000000-0000-4000-b000-000000000004', seed.venue_id('Palacio de las Letras')),
  ('00000000-0000-4000-b000-000000000005', seed.venue_id('Palazzo Serbelli'));

insert into public.member_notes (member_id, author_id, body, pinned) values
  ('00000000-0000-4000-b000-000000000001', '00000000-0000-4000-a000-000000000011',
   'Often travels with a friend who handles security. Ask for a second table nearby when he does.', true),
  ('00000000-0000-4000-b000-000000000002', '00000000-0000-4000-a000-000000000012',
   'Likes to be introduced to owners and curators, not just given tickets.', false),
  ('00000000-0000-4000-b000-000000000003', '00000000-0000-4000-a000-000000000011',
   'The nut allergy is the youngest daughter''s and it is serious. Always confirm with the kitchen in writing.', true),
  ('00000000-0000-4000-b000-000000000004', '00000000-0000-4000-a000-000000000012',
   'Does not drink. Never offer a wine pairing, not even as an option.', true),
  ('00000000-0000-4000-b000-000000000005', '00000000-0000-4000-a000-000000000102',
   'Likes to be recognised at the door, not fussed over at the table.', false);

-- ---------------------------------------------------------------------------
-- Trips (with the concierge each was matched to)
-- ---------------------------------------------------------------------------
create table seed.t (key text primary key, id uuid);
insert into seed.t values
  ('max_london',    seed.trip('00000000-0000-4000-b000-000000000001', 'london', -1, 3, 'mixed', 'friends', 3, '00000000-0000-4000-a000-000000000109', 0.86)),
  ('max_paris',     seed.trip('00000000-0000-4000-b000-000000000001', 'paris', -60, -56, 'leisure', 'friends', 2, '00000000-0000-4000-a000-000000000106', 0.88)),
  ('max_ny',        seed.trip('00000000-0000-4000-b000-000000000001', 'new-york', 20, 24, 'business', 'solo', 1, '00000000-0000-4000-a000-000000000112', 0.71)),
  ('helene_venice', seed.trip('00000000-0000-4000-b000-000000000002', 'venice', 6, 10, 'leisure', 'partner', 2, '00000000-0000-4000-a000-000000000104', 0.84, 'Biennale research; two private visits please.')),
  ('helene_milan',  seed.trip('00000000-0000-4000-b000-000000000002', 'milan', -40, -37, 'business', 'solo', 1, '00000000-0000-4000-a000-000000000101', 0.91)),
  ('james_rome',    seed.trip('00000000-0000-4000-b000-000000000003', 'rome', 12, 19, 'leisure', 'family', 4, '00000000-0000-4000-a000-000000000103', 0.89, 'With Caroline and the girls (9 and 12).')),
  ('james_st',      seed.trip('00000000-0000-4000-b000-000000000003', 'saint-tropez', -120, -113, 'leisure', 'family', 4, '00000000-0000-4000-a000-000000000107', 0.83)),
  ('leila_paris',   seed.trip('00000000-0000-4000-b000-000000000004', 'paris', 0, 4, 'business', 'solo', 1, '00000000-0000-4000-a000-000000000105', 0.79)),
  ('leila_madrid',  seed.trip('00000000-0000-4000-b000-000000000004', 'madrid', 30, 33, 'leisure', 'solo', 1, '00000000-0000-4000-a000-000000000110', 0.77)),
  ('celeste_milan', seed.trip('00000000-0000-4000-b000-000000000005', 'milan', 2, 6, 'business', 'colleagues', 2, '00000000-0000-4000-a000-000000000102', 0.93, 'Fashion week. Shows by day, dinners by night.')),
  ('celeste_paris', seed.trip('00000000-0000-4000-b000-000000000005', 'paris', -60, -55, 'business', 'colleagues', 2, '00000000-0000-4000-a000-000000000105', 0.85)),
  ('celeste_london',seed.trip('00000000-0000-4000-b000-000000000005', 'london', -90, -86, 'business', 'solo', 1, '00000000-0000-4000-a000-000000000108', 0.74)),
  ('review_paris',  seed.trip('00000000-0000-4000-b000-000000000099', 'paris', -1, 3, 'leisure', 'partner', 2, '00000000-0000-4000-a000-000000000106', 0.80)),
  ('review_milan',  seed.trip('00000000-0000-4000-b000-000000000099', 'milan', 25, 28, 'business', 'solo', 1, '00000000-0000-4000-a000-000000000101', 0.82));

create function seed.trip_id(p_key text) returns uuid language sql stable as $$
  select id from seed.t where key = p_key
$$;

-- A member asked for a different concierge in Paris (only their manager sees this).
insert into public.concierge_change_requests (trip_id, member_id, from_staff_id, reason)
values (seed.trip_id('leila_paris'), '00000000-0000-4000-b000-000000000004',
        '00000000-0000-4000-a000-000000000105',
        'Would like someone who knows the wellness side of Paris a little better.');

-- ---------------------------------------------------------------------------
-- Requests at every status, with conversations, options, bookings and ratings
-- ---------------------------------------------------------------------------
do $$
declare
  mx uuid := '00000000-0000-4000-b000-000000000001';
  helene uuid := '00000000-0000-4000-b000-000000000002';
  james uuid := '00000000-0000-4000-b000-000000000003';
  leila uuid := '00000000-0000-4000-b000-000000000004';
  celeste uuid := '00000000-0000-4000-b000-000000000005';
  alex uuid := '00000000-0000-4000-b000-000000000099';
  giulia uuid := '00000000-0000-4000-a000-000000000101';
  luca uuid := '00000000-0000-4000-a000-000000000102';
  chiara uuid := '00000000-0000-4000-a000-000000000103';
  nicolo uuid := '00000000-0000-4000-a000-000000000104';
  camille uuid := '00000000-0000-4000-a000-000000000105';
  julien uuid := '00000000-0000-4000-a000-000000000106';
  ines uuid := '00000000-0000-4000-a000-000000000107';
  priya uuid := '00000000-0000-4000-a000-000000000109';
  r uuid; m uuid; b uuid;
begin
  -- Max, London, tonight: options sent for techno.
  r := seed.request(mx, seed.trip_id('max_london'), 'nightlife', 'Techno tonight',
    'Somewhere serious for techno tonight. Three of us.', 'options_sent', interval '3 hours',
    seed.at('london', 0, '23:30'), 3, 2, 'same_day');
  perform seed.msg(r, mx, interval '3 hours', 'Somewhere serious for techno tonight. Three of us.');
  perform seed.msg(r, priya, interval '2 hours 56 minutes', 'Leave it with me, Max.');
  m := seed.msg(r, priya, interval '2 hours 10 minutes', 'Two I''d stand behind tonight. Tap the one you like.', 'options');
  perform seed.option(r, m, 1, seed.venue_id('Arch 42'), 'Arch 42',
    'On our list before 2am. The best sound system in London.', seed.at('london', 0, '23:30'), 'london',
    'Entry about £30', seed.at('london', 0, '22:00'));
  perform seed.option(r, m, 2, null, 'A warehouse party in Hackney',
    'Invitation only; the address arrives an hour before.', seed.at('london', 0, '23:59'), 'london',
    'Guest list', seed.at('london', 0, '21:30'));

  -- Max, London, tonight: dinner confirmed.
  r := seed.request(mx, seed.trip_id('max_london'), 'dining', 'Dinner tonight',
    'Dinner tonight, Japanese if possible, somewhere with a bit of life.', 'confirmed', interval '9 hours',
    seed.at('london', 0, '21:00'), 3, 4, 'within_an_hour');
  perform seed.msg(r, mx, interval '9 hours', 'Dinner tonight, Japanese if possible, somewhere with a bit of life.');
  perform seed.msg(r, priya, interval '8 hours 55 minutes', 'On it. I have an idea.');
  b := seed.booking(r, 'Kiyomi', seed.at('london', 0, '21:00'), 150, 'M. Lind', 3, 'Kenji Mori',
    '+447700900218', 'Free cancellation until 3pm today; after that £150 per guest.',
    'The chef will come out to say hello. The sake pairing is arranged.', 'confirmed', priya, true);
  perform seed.msg(r, priya, interval '8 hours 20 minutes', 'All arranged. Everything is on the card below. Just arrive.', 'confirmation');
  update public.messages set booking_id = b where request_id = r and kind = 'confirmation';

  -- Max, London: new, nobody has answered yet (shows the response timer).
  r := seed.request(mx, seed.trip_id('max_london'), 'transport', 'Car to Heathrow on Saturday',
    'A car to Heathrow on Saturday morning. Flight at 11.40 from Terminal 5.', 'new', interval '4 minutes',
    seed.at('london', 3, '08:30'), 1, null, 'within_an_hour');
  perform seed.msg(r, mx, interval '4 minutes', 'A car to Heathrow on Saturday morning. Flight at 11.40 from Terminal 5.');

  -- Max, Paris trip (past): completed and rated.
  r := seed.request(mx, seed.trip_id('max_paris'), 'nightlife', 'Sous-Sol on Saturday',
    'Can you get us into Sous-Sol on Saturday?', 'completed', interval '58 days',
    seed.at('paris', -57, '02:00'), 2, 2, 'same_day');
  perform seed.msg(r, mx, interval '58 days', 'Can you get us into Sous-Sol on Saturday?');
  perform seed.msg(r, julien, interval '58 days' - interval '6 minutes', 'Done. You''re on the list with a booth. Arrive after two.');
  b := seed.booking(r, 'Sous-Sol', seed.at('paris', -57, '02:00'), 240, 'M. Lind', 2, 'Karim Benali',
    '+447700900213', 'No charge if plans change.', 'Ask for Karim at the door.', 'completed', julien, true);
  insert into public.venue_ratings (booking_id, member_id, venue_id, score, note)
  values (b, mx, seed.venue_id('Sous-Sol'), 5, 'Exactly right.');
  insert into public.concierge_ratings (booking_id, member_id, staff_id, score) values (b, mx, julien, 5);

  -- Hélène, Venice next week: in progress.
  r := seed.request(helene, seed.trip_id('helene_venice'), 'culture', 'A private visit to a glass collection',
    'I''d love to see a private glass collection while I''m in Venice. Ideally with the owner.',
    'in_progress', interval '1 day', null, 2, 3, 'any_day');
  perform seed.msg(r, helene, interval '1 day', 'I''d love to see a private glass collection while I''m in Venice. Ideally with the owner.');
  perform seed.msg(r, nicolo, interval '23 hours 52 minutes', 'I know exactly the one. Let me speak to her about an evening visit.');
  perform seed.msg(r, nicolo, interval '23 hours', 'Margherita prefers Tuesday or Wednesday evenings. Waiting to hear which.', 'text', true);

  -- Hélène, Milan (past): completed and rated.
  r := seed.request(helene, seed.trip_id('helene_milan'), 'guide', 'Design studios',
    'A morning seeing design studios, not showrooms.', 'completed', interval '45 days',
    seed.at('milan', -39, '10:00'), 1, 3, 'same_day');
  perform seed.msg(r, helene, interval '45 days', 'A morning seeing design studios, not showrooms.');
  perform seed.msg(r, giulia, interval '45 days' - interval '5 minutes', 'Federica will take you. Three studios and lunch.');
  b := seed.booking(r, 'Design studios with Federica', seed.at('milan', -39, '10:00'), 180, 'Vasseur', 1,
    'Federica Longhi', '+447700900204', 'Free cancellation until the day before.', null, 'completed', giulia, true);
  insert into public.venue_ratings (booking_id, member_id, venue_id, score, note)
  values (b, helene, seed.venue_id('Design studios with Federica'), 4, 'The second studio was the highlight.');
  insert into public.concierge_ratings (booking_id, member_id, staff_id, score) values (b, helene, giulia, 5);

  -- James, Rome in twelve days: new request and the trip conversation.
  r := seed.request(james, seed.trip_id('james_rome'), 'guide', 'The Colosseum before it opens',
    'Could the girls see the Colosseum before it opens? They''re 9 and 12.', 'new', interval '2 minutes',
    null, 4, 4, 'any_day');
  perform seed.msg(r, james, interval '2 minutes', 'Could the girls see the Colosseum before it opens? They''re 9 and 12.');
  r := seed.request(james, seed.trip_id('james_rome'), null, 'Conversation', null, 'in_progress',
    interval '2 days', null, null, null, null, true);
  perform seed.msg(r, chiara, interval '2 days', 'Good morning, James. I''m Chiara, and I''ll look after you in Rome. Anything you''d like me to start on?');
  perform seed.msg(r, james, interval '1 day 20 hours', 'Thank you, Chiara. Early dinners, please. And somewhere the girls can run around after lunch.');
  perform seed.msg(r, chiara, interval '1 day 19 hours 50 minutes', 'Of course. I''ll put a few ideas together this week.');

  -- James, Saint-Tropez (past): completed and rated.
  r := seed.request(james, seed.trip_id('james_st'), 'dining', 'Lunch on the water',
    'Lunch on the water for four, Thursday.', 'completed', interval '118 days',
    seed.at('saint-tropez', -116, '13:00'), 4, 4, 'same_day', false, seed.venue_id('Le Ponton Rose'));
  perform seed.msg(r, james, interval '118 days', 'Lunch on the water for four, Thursday.');
  perform seed.msg(r, ines, interval '118 days' - interval '3 minutes', 'Le Ponton Rose, one o''clock. They''ll have crayons for the girls.');
  b := seed.booking(r, 'Le Ponton Rose', seed.at('saint-tropez', -116, '13:00'), 150, 'Whitmore', 4,
    'Bastien Roux', '+447700900215', 'Free cancellation until 10am on the day.', 'Nut allergy confirmed with the kitchen in writing.', 'completed', ines, true);
  insert into public.venue_ratings (booking_id, member_id, venue_id, score, note)
  values (b, james, seed.venue_id('Le Ponton Rose'), 5, 'The girls still talk about it.');
  insert into public.concierge_ratings (booking_id, member_id, staff_id, score) values (b, james, ines, 5);

  -- Leila, Paris now: wellness in progress, the trip conversation, and one we couldn't do.
  r := seed.request(leila, seed.trip_id('leila_paris'), 'wellness', 'Hammam and massage on Thursday',
    'A hammam and a long massage on Thursday afternoon. Somewhere very quiet.', 'in_progress', interval '5 hours',
    seed.at('paris', 2, '15:00'), 1, 4, 'same_day');
  perform seed.msg(r, leila, interval '5 hours', 'A hammam and a long massage on Thursday afternoon. Somewhere very quiet.');
  perform seed.msg(r, camille, interval '4 hours 54 minutes', 'Of course. I''m checking two places that keep their afternoons calm.');
  r := seed.request(leila, seed.trip_id('leila_paris'), null, 'Conversation', null, 'in_progress',
    interval '1 day', null, null, null, null, true);
  perform seed.msg(r, camille, interval '1 day', 'Welcome to Paris, Leila. I''m Camille. Just tell me what you need.');
  r := seed.request(leila, seed.trip_id('leila_paris'), 'dining', 'Maison Ferrand on Friday',
    'Could I have dinner at Maison Ferrand on Friday? Gluten-free, and no wine pairing.', 'unfulfilled', interval '20 hours',
    null, 1, 4, 'exact', false, seed.venue_id('Maison Ferrand'),
    current_date + ((5 - extract(isodow from current_date)::int + 7) % 7),
    'Closed for a private event on Friday. Thursday offered instead.');
  perform seed.msg(r, leila, interval '20 hours', 'Could I have dinner at Maison Ferrand on Friday? Gluten-free, and no wine pairing.');
  perform seed.msg(r, camille, interval '19 hours 30 minutes', 'I''m sorry, Leila. Maison Ferrand is closed for a private event on Friday. They can seat you on Thursday instead, if that works.');

  -- Celeste, Milan in two days: in progress; one she cancelled.
  r := seed.request(celeste, seed.trip_id('celeste_milan'), 'dining', 'Dinners for fashion week',
    'Dinners every night of fashion week. Somewhere to be seen on Wednesday, somewhere private on Friday.',
    'in_progress', interval '1 day 4 hours', null, 2, 4, 'same_day', false, null, current_date + 3);
  perform seed.msg(r, celeste, interval '1 day 4 hours', 'Dinners every night of fashion week. Somewhere to be seen on Wednesday, somewhere private on Friday.');
  perform seed.msg(r, luca, interval '1 day 3 hours 57 minutes', 'Leave it with me, Celeste. I''ll come back with a plan for the week tomorrow.');
  r := seed.request(celeste, seed.trip_id('celeste_milan'), 'dining', 'Sottovoce on Friday',
    'Two at Sottovoce on Friday?', 'cancelled', interval '2 days', seed.at('milan', 4, '21:30'), 2, 4,
    'exact', false, seed.venue_id('Sottovoce'));
  perform seed.msg(r, celeste, interval '2 days', 'Two at Sottovoce on Friday?');
  perform seed.msg(r, celeste, interval '1 day 23 hours', 'Request cancelled', 'system');

  -- Celeste, Paris (past): completed and rated.
  r := seed.request(celeste, seed.trip_id('celeste_paris'), 'nightlife', 'Supper club on Thursday',
    'A supper club on Thursday after the shows. Somewhere with music.', 'completed', interval '58 days',
    seed.at('paris', -57, '23:00'), 4, 4, 'same_day');
  perform seed.msg(r, celeste, interval '58 days', 'A supper club on Thursday after the shows. Somewhere with music.');
  perform seed.msg(r, camille, interval '58 days' - interval '8 minutes', 'Le Salon Bleu, eleven o''clock, the booth by the piano.');
  b := seed.booking(r, 'Le Salon Bleu', seed.at('paris', -57, '23:00'), 180, 'Ward', 4, 'Jean-Marc Faure',
    '+447700900222', 'No charge if plans change.', null, 'completed', camille);
  insert into public.venue_ratings (booking_id, member_id, venue_id, score) values (b, celeste, seed.venue_id('Le Salon Bleu'), 5);
  insert into public.concierge_ratings (booking_id, member_id, staff_id, score, note)
  values (b, celeste, camille, 4, 'Perfect booth. Car was late.');

  -- Alex (App Review), Paris now.
  r := seed.request(alex, seed.trip_id('review_paris'), 'dining', 'Dinner tonight for two',
    'Dinner tonight for two. Somewhere memorable.', 'confirmed', interval '6 hours',
    seed.at('paris', 0, '20:30'), 2, 4, 'within_an_hour');
  perform seed.msg(r, alex, interval '6 hours', 'Dinner tonight for two. Somewhere memorable.');
  perform seed.msg(r, julien, interval '5 hours 55 minutes', 'Leave it with me.');
  b := seed.booking(r, 'Maison Ferrand', seed.at('paris', 0, '20:30'), 180, 'Morgan', 2, 'Hélène Roux',
    '+447700900212', 'Free cancellation until noon today; after that €120 per guest.',
    'Two seats at the long table, near the fireplace.', 'confirmed', julien, true);
  perform seed.msg(r, julien, interval '5 hours 20 minutes', 'All arranged. Everything is on the card below. Just arrive.', 'confirmation');
  update public.messages set booking_id = b where request_id = r and kind = 'confirmation';

  r := seed.request(alex, seed.trip_id('review_paris'), 'guide', 'A private guide for the Louvre',
    'A private guide for the Louvre tomorrow. Not the usual tour.', 'options_sent', interval '2 hours',
    null, 2, 3, 'any_day', false, null, current_date + 1);
  perform seed.msg(r, alex, interval '2 hours', 'A private guide for the Louvre tomorrow. Not the usual tour.');
  m := seed.msg(r, julien, interval '1 hour 30 minutes', 'Three I''d recommend. Tap the one you like and I''ll take care of the rest.', 'options');
  perform seed.option(r, m, 1, seed.venue_id('Behind the Louvre with Isabelle'), 'Behind the Louvre with Isabelle',
    'Before the doors open, with a former conservator.', seed.at('paris', 1, '08:00'), 'paris', '€450 for two',
    seed.at('paris', 0, '22:00'));
  perform seed.option(r, m, 2, null, 'An evening with a curator',
    'The Italian paintings after closing, with one of the museum''s curators.', seed.at('paris', 1, '19:00'), 'paris',
    '€600 for two', seed.at('paris', 0, '22:00'));
  perform seed.option(r, m, 3, null, 'Decorative arts, privately',
    'The decorative arts wing with a specialist, on Thursday morning.', seed.at('paris', 2, '10:00'), 'paris',
    '€400 for two', seed.at('paris', 1, '18:00'));

  r := seed.request(alex, seed.trip_id('review_paris'), 'culture', 'Gallery openings this week',
    'Any gallery openings this week worth going to?', 'new', interval '6 minutes');
  perform seed.msg(r, alex, interval '6 minutes', 'Any gallery openings this week worth going to?');

  r := seed.request(alex, seed.trip_id('review_paris'), 'dining', 'Lunch near the Marais',
    'Lunch near the Marais, nothing fussy.', 'completed', interval '1 day 2 hours',
    seed.at('paris', -1, '13:00'), 2, 2, 'within_an_hour');
  perform seed.msg(r, alex, interval '1 day 2 hours', 'Lunch near the Marais, nothing fussy.');
  perform seed.msg(r, julien, interval '1 day 1 hour 56 minutes', 'Bistrot Clément at one. Ask for the Burgundy by the glass.');
  b := seed.booking(r, 'Bistrot Clément', seed.at('paris', -1, '13:00'), 90, 'Morgan', 2, null, null,
    'No charge if plans change.', null, 'completed', julien);

  r := seed.request(alex, seed.trip_id('review_paris'), null, 'Conversation', null, 'in_progress',
    interval '1 day 4 hours', null, null, null, null, true);
  perform seed.msg(r, julien, interval '1 day 4 hours', 'Welcome to Paris, Alex. I''m Julien, your concierge while you''re here. Message me any time.');
end
$$;

-- ---------------------------------------------------------------------------
-- Applications and invite codes
-- ---------------------------------------------------------------------------
insert into public.invite_codes (code, note, created_by, max_uses, used_count, expires_at) values
  ('FOUNDERS', 'First hundred members', '00000000-0000-4000-a000-000000000001', 100, 3, null),
  ('DESIGNWEEK', 'Milan Design Week dinners', '00000000-0000-4000-a000-000000000001', 20, 1, now() + interval '30 days');

insert into public.applications (full_name, email, phone, home_city_id, home_city_other, travel_frequency,
  cities_visited, invite_code_id, code_entered, status, reviewed_by, reviewed_at, internal_note,
  join_token_hash, join_expires_at, created_at) values
  ('Isabella Moreau', 'isabella.moreau@applicants.in.example', '+447700900401', seed.city('paris'), null, 'monthly',
   array[seed.city('milan'), seed.city('london')], (select id from public.invite_codes where code = 'FOUNDERS'), 'founders',
   'submitted', null, null, null, null, null, now() - interval '1 day'),
  ('Thomas Achterberg', 'thomas@applicants.in.example', '+447700900402', null, 'Amsterdam', 'quarterly',
   array[seed.city('paris'), seed.city('new-york')], null, null,
   'submitted', null, null, null, null, null, now() - interval '3 days'),
  ('Ana Lucía Pérez', 'ana@applicants.in.example', '+447700900403', seed.city('madrid'), null, 'monthly',
   array[seed.city('paris'), seed.city('saint-tropez')], (select id from public.invite_codes where code = 'DESIGNWEEK'), 'DESIGNWEEK',
   'approved', '00000000-0000-4000-a000-000000000001', now() - interval '1 day', 'Introduced by Celeste.',
   encode(sha256(convert_to('demo-join-token-ana-lucia-perez-0001', 'UTF8')), 'hex'), now() + interval '13 days',
   now() - interval '4 days'),
  ('Robert Kane', 'robert@applicants.in.example', null, null, 'Chicago', 'occasionally',
   array[seed.city('new-york')], null, null,
   'declined', '00000000-0000-4000-a000-000000000001', now() - interval '8 days', 'Travels twice a year; not yet a fit.',
   null, null, now() - interval '10 days');

-- ---------------------------------------------------------------------------
-- Reply templates
-- ---------------------------------------------------------------------------
insert into public.reply_templates (title, body, request_type, city_id, owner_id) values
  ('Leave it with me', 'Leave it with me, {{first_name}}. I''ll come back to you within the hour.', null, null, null),
  ('Options ready', 'Here are the ones I''d choose for you. Tap the one you like and I''ll take care of the rest.', null, null, null),
  ('Confirmed', 'All arranged. Everything you need is on the card below. Just arrive.', null, null, null),
  ('Couldn''t do it', 'I''m sorry, {{first_name}}. This one isn''t possible on {{date}}. Here''s what I''d suggest instead.', null, null, null),
  ('Dress code', 'A note on dress: {{venue}} asks for jackets in the evening.', 'dining', null, null),
  ('Running late', 'No need to rush. I''ve told {{venue}} you''ll be a little late.', null, null, null),
  ('Paris dines late', 'Paris dines late; nine o''clock is the sweet spot for a table like this.', 'dining', seed.city('paris'), null),
  ('Bonsoir', 'Bonsoir {{first_name}}, I hope Paris is being kind to you.', null, seed.city('paris'), '00000000-0000-4000-a000-000000000105');

-- ---------------------------------------------------------------------------
drop schema seed cascade;
