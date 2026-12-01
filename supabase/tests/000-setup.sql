-- Test helpers and an isolated fixture, installed once per test run (this file commits).
-- Every other test file runs inside a transaction that is rolled back.
--
-- Fixture cast (all in dedicated test cities, so demo data never interferes):
--   member_a     active member; current trip in test-one (assigned to cc1); past trip in test-two
--   member_b     active member; trip in test-one starting in 30 days (assigned to cc4)
--   member_c     lapsed membership
--   lm1          Lifestyle Manager of member_a and member_c
--   lm2          Lifestyle Manager of member_b
--   cc1          concierge in test-one, assigned to member_a's current trip
--   cc2          concierge in test-one, not assigned (sees member_a via the current trip)
--   cc3          concierge in test-two (member_a's trip there ended 100 days ago)
--   cc4          concierge in test-one, assigned to member_b's far-off trip
--   admin        admin

create extension if not exists pgtap with schema extensions;
-- Our migrations stop PUBLIC from executing new functions; tests run assertions as
-- the authenticated and anon roles, so they need pgTAP.
grant usage on schema extensions to anon, authenticated, service_role;
grant execute on all functions in schema extensions to anon, authenticated, service_role;

create schema if not exists tests;
grant usage on schema tests to anon, authenticated, service_role;

create or replace function tests.id(p_name text) returns uuid
language sql immutable
as $$
  select case p_name
    when 'city_one' then 'f1000000-0000-4000-a000-000000000001'
    when 'city_two' then 'f1000000-0000-4000-a000-000000000002'
    when 'city_guides' then 'f1000000-0000-4000-a000-000000000003'
    when 'city_hidden' then 'f1000000-0000-4000-a000-000000000004'
    when 'admin' then 'f2000000-0000-4000-a000-000000000001'
    when 'lm1' then 'f2000000-0000-4000-a000-000000000011'
    when 'lm2' then 'f2000000-0000-4000-a000-000000000012'
    when 'cc1' then 'f2000000-0000-4000-a000-000000000101'
    when 'cc2' then 'f2000000-0000-4000-a000-000000000102'
    when 'cc3' then 'f2000000-0000-4000-a000-000000000103'
    when 'cc4' then 'f2000000-0000-4000-a000-000000000104'
    when 'member_a' then 'f3000000-0000-4000-a000-000000000001'
    when 'member_b' then 'f3000000-0000-4000-a000-000000000002'
    when 'member_c' then 'f3000000-0000-4000-a000-000000000003'
    when 'trip_a1' then 'f4000000-0000-4000-a000-000000000001'
    when 'trip_b1' then 'f4000000-0000-4000-a000-000000000002'
    when 'trip_a2' then 'f4000000-0000-4000-a000-000000000003'
    when 'request_a' then 'f5000000-0000-4000-a000-000000000001'
    when 'request_b' then 'f5000000-0000-4000-a000-000000000002'
    when 'request_a_old' then 'f5000000-0000-4000-a000-000000000003'
    when 'venue_one' then 'f6000000-0000-4000-a000-000000000001'
    when 'venue_draft' then 'f6000000-0000-4000-a000-000000000002'
    when 'venue_hidden' then 'f6000000-0000-4000-a000-000000000003'
    when 'venue_two' then 'f6000000-0000-4000-a000-000000000004'
    when 'booking_a1' then 'f7000000-0000-4000-a000-000000000001'
    when 'booking_a2' then 'f7000000-0000-4000-a000-000000000002'
    when 'partner_one' then 'f8000000-0000-4000-a000-000000000001'
    when 'partner_two' then 'f8000000-0000-4000-a000-000000000002'
  end::uuid
$$;

-- Act as a signed-in user (aal2 = completed two-factor) or as anon / service role.
create or replace function tests.as_user(p_name text, p_aal text default 'aal2') returns void
language plpgsql
as $$
begin
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object(
    'sub', tests.id(p_name), 'role', 'authenticated', 'aal', p_aal)::text, true);
end
$$;

create or replace function tests.as_anon() returns void
language plpgsql
as $$
begin
  perform set_config('role', 'anon', true);
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
end
$$;

create or replace function tests.as_service() returns void
language plpgsql
as $$
begin
  perform set_config('role', 'service_role', true);
  perform set_config('request.jwt.claims', '{"role":"service_role"}', true);
end
$$;

create or replace function tests.make_user(p_name text, p_kind public.profile_kind, p_full_name text)
returns uuid
language plpgsql
as $$
declare
  v_id uuid := tests.id(p_name);
  v_email text := replace(p_name, '_', '.') || '@fixture.test';
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email, '',
    now(), '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', '');
  insert into public.profiles (id, kind, full_name, email) values (v_id, p_kind, p_full_name, v_email);
  return v_id;
end
$$;

create or replace function tests.make_staff(p_name text, p_roles public.staff_role[], p_city text default null)
returns uuid
language plpgsql
as $$
declare v_id uuid := tests.make_user(p_name, 'staff', initcap(replace(p_name, '_', ' ')));
begin
  insert into public.staff (profile_id, roles, languages, capacity) values (v_id, p_roles, '{en}', 8);
  if p_city is not null then
    insert into public.staff_cities (staff_id, city_id) values (v_id, tests.id(p_city));
  end if;
  return v_id;
end
$$;

create or replace function tests.make_member(p_name text, p_manager text, p_status public.membership_status)
returns uuid
language plpgsql
as $$
declare v_id uuid := tests.make_user(p_name, 'member', initcap(replace(p_name, '_', ' ')));
begin
  insert into public.members (profile_id, lifestyle_manager_id, languages)
  values (v_id, tests.id(p_manager), '{en}');
  insert into public.memberships (member_id, tier_id, source, status)
  values (v_id, (select id from public.membership_tiers where slug = 'core'), 'complimentary', p_status);
  return v_id;
end
$$;

create or replace function tests.fixture() returns void
language plpgsql
as $$
begin
  -- Production default: staff need two-factor (tests pass aal2 unless checking this).
  update public.app_settings set value = 'true'::jsonb where key = 'staff_mfa_required';

  insert into public.cities (id, slug, name, country_code, timezone, currency, launch_status) values
    (tests.id('city_one'), 'test-one', 'Test One', 'IT', 'Europe/Rome', 'EUR', 'full_concierge'),
    (tests.id('city_two'), 'test-two', 'Test Two', 'FR', 'Europe/Paris', 'EUR', 'full_concierge'),
    (tests.id('city_guides'), 'test-guides', 'Test Guides', 'ES', 'Europe/Madrid', 'EUR', 'guides_only'),
    (tests.id('city_hidden'), 'test-hidden', 'Test Hidden', 'GB', 'Europe/London', 'GBP', 'hidden');

  perform tests.make_staff('admin', '{admin}');
  perform tests.make_staff('lm1', '{lifestyle_manager}');
  perform tests.make_staff('lm2', '{lifestyle_manager}');
  perform tests.make_staff('cc1', '{city_concierge}', 'city_one');
  perform tests.make_staff('cc2', '{city_concierge}', 'city_one');
  perform tests.make_staff('cc3', '{city_concierge}', 'city_two');
  perform tests.make_staff('cc4', '{city_concierge}', 'city_one');
  perform tests.make_member('member_a', 'lm1', 'active');
  perform tests.make_member('member_b', 'lm2', 'active');
  perform tests.make_member('member_c', 'lm1', 'lapsed');

  insert into public.member_taste (member_id, tag_id, stated_weight)
  select tests.id('member_a'), id, 0.9 from public.tags where slug in ('cuisine.italian', 'dietary.vegan');
  insert into public.member_exclusions (member_id, note) values (tests.id('member_a'), 'No clubs');
  insert into public.member_notes (member_id, author_id, body, pinned)
  values (tests.id('member_a'), tests.id('lm1'), 'Prefers corner tables.', true);

  insert into public.venues (id, city_id, category, name, status, access_level) values
    (tests.id('venue_one'), tests.id('city_one'), 'restaurant', 'Fixture Trattoria', 'published', 'guaranteed'),
    (tests.id('venue_draft'), tests.id('city_one'), 'bar', 'Fixture Draft Bar', 'draft', 'open'),
    (tests.id('venue_hidden'), tests.id('city_hidden'), 'bar', 'Fixture Hidden Bar', 'published', 'open'),
    (tests.id('venue_two'), tests.id('city_two'), 'restaurant', 'Fixture Bistro', 'published', 'priority');

  insert into public.partners (id, name, kind) values
    (tests.id('partner_one'), 'Fixture Partner One', 'venue'),
    (tests.id('partner_two'), 'Fixture Partner Two', 'venue');
  insert into public.partner_agreements (partner_id, venue_id, status, guaranteed_tables_per_night, commission_pct) values
    (tests.id('partner_one'), tests.id('venue_one'), 'active', 2, 10),
    (tests.id('partner_two'), tests.id('venue_two'), 'active', 1, 12);
  insert into public.contacts (venue_id, partner_id, name, is_primary) values
    (tests.id('venue_one'), tests.id('partner_one'), 'Maître One', true),
    (tests.id('venue_two'), tests.id('partner_two'), 'Maître Two', true);

  insert into public.trips (id, member_id, city_id, starts_on, ends_on, status) values
    (tests.id('trip_a1'), tests.id('member_a'), tests.id('city_one'), current_date - 1, current_date + 2, 'in_progress'),
    (tests.id('trip_b1'), tests.id('member_b'), tests.id('city_one'), current_date + 30, current_date + 33, 'upcoming'),
    (tests.id('trip_a2'), tests.id('member_a'), tests.id('city_two'), current_date - 100, current_date - 95, 'completed');
  insert into public.concierge_assignments (trip_id, staff_id, status, method, score) values
    (tests.id('trip_a1'), tests.id('cc1'), 'active', 'algorithm', 0.9),
    (tests.id('trip_b1'), tests.id('cc4'), 'active', 'algorithm', 0.8),
    (tests.id('trip_a2'), tests.id('cc3'), 'ended', 'algorithm', 0.7);
  update public.trips set city_concierge_id = tests.id('cc3') where id = tests.id('trip_a2');

  insert into public.requests (id, member_id, trip_id, type, body) values
    (tests.id('request_a'), tests.id('member_a'), tests.id('trip_a1'), 'dining', 'Dinner for two tonight'),
    (tests.id('request_b'), tests.id('member_b'), tests.id('trip_b1'), 'dining', 'Dinner next month');
  -- Closed long ago, during member A's trip to test-two (assigned to cc3).
  insert into public.requests (id, member_id, trip_id, type, body, status, closed_at) values
    (tests.id('request_a_old'), tests.id('member_a'), tests.id('trip_a2'), 'dining', 'Old dinner',
     'completed', now() - interval '95 days');
  insert into public.messages (request_id, sender_id, body, internal) values
    (tests.id('request_a'), tests.id('member_a'), 'Dinner for two tonight', false),
    (tests.id('request_a'), tests.id('cc1'), 'Leave it with me.', false),
    (tests.id('request_a'), tests.id('cc1'), 'Called the venue; waiting.', true),
    (tests.id('request_b'), tests.id('member_b'), 'Dinner next month', false);

  insert into public.bookings (id, member_id, request_id, venue_id, title, starts_at, status) values
    (tests.id('booking_a1'), tests.id('member_a'), tests.id('request_a'), tests.id('venue_one'),
     'Fixture Trattoria', now() + interval '6 hours', 'confirmed');
  insert into public.bookings (id, member_id, trip_id, venue_id, title, starts_at, status) values
    (tests.id('booking_a2'), tests.id('member_a'), tests.id('trip_a2'), tests.id('venue_two'),
     'Fixture Bistro', now() - interval '97 days', 'completed');
  insert into public.booking_internal (booking_id, used_guarantee, expected_commission) values
    (tests.id('booking_a1'), true, 30),
    (tests.id('booking_a2'), false, 12);
  insert into public.venue_ratings (booking_id, member_id, venue_id, score) values
    (tests.id('booking_a2'), tests.id('member_a'), tests.id('venue_two'), 4);
  insert into public.concierge_ratings (booking_id, member_id, staff_id, score, note) values
    (tests.id('booking_a2'), tests.id('member_a'), tests.id('cc3'), 3, 'Slow to reply.');

  insert into public.concierge_change_requests (trip_id, member_id, from_staff_id, reason)
  values (tests.id('trip_a1'), tests.id('member_a'), tests.id('cc1'), 'Fixture reason');

  insert into public.applications (full_name, email, status) values ('Fixture Applicant', 'applicant@fixture.test', 'submitted');
end
$$;

grant execute on all functions in schema tests to anon, authenticated, service_role;

select plan(1);
select pass('Test helpers installed');
select * from finish();
