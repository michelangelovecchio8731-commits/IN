-- What a member can see and do.
begin;
select * from no_plan();
select tests.fixture();

select tests.as_user('member_a');

-- Their own data, and nobody else's
select is((select count(*)::int from public.profiles), 1, 'A member sees exactly one profile');
select is((select id from public.profiles), tests.id('member_a'), '... their own');
select is((select count(*)::int from public.members), 1, 'A member sees only their own member record');
select is((select count(*)::int from public.trips where member_id <> tests.id('member_a')), 0, 'No one else''s trips');
select is((select count(*)::int from public.trips), 2, 'Both of their own trips');
select is((select count(*)::int from public.requests where member_id <> tests.id('member_a')), 0, 'No one else''s requests');
select is((select count(*)::int from public.messages where request_id = tests.id('request_a')), 2,
  'Their conversation, without internal notes');
select is((select count(*)::int from public.messages where internal), 0, 'Never an internal note');
select is((select count(*)::int from public.bookings), 2, 'Their own bookings');
select is((select count(*)::int from public.member_taste), 2, 'Their own taste profile');
select is((select count(*)::int from public.memberships), 1, 'Their own membership');
select is((select count(*)::int from public.membership_tiers), 1, 'The name of their tier');
select is((select count(*)::int from public.concierge_ratings), 1, 'The ratings they gave');
select is((select count(*)::int from public.concierge_change_requests), 1, 'Their own requests for a different concierge');

-- Never visible to members
select is((select count(*)::int from public.booking_internal), 0, 'No booking internals');
select is((select count(*)::int from public.member_notes), 0, 'No private notes, not even about themselves');
select is((select count(*)::int from public.concierge_assignments), 0, 'No match breakdowns');
select is((select count(*)::int from public.staff), 0, 'No staff list');
select is((select count(*)::int from public.partners), 0, 'No partners');
select is((select count(*)::int from public.partner_agreements), 0, 'No agreement terms');
select is((select count(*)::int from public.contacts), 0, 'No venue contacts');
select is((select count(*)::int from public.insiders), 0, 'No insider contact details');
select is((select count(*)::int from public.applications), 0, 'No applications');
select is((select count(*)::int from public.tier_prices), 0, 'No prices: the app never shows them');
select is((select count(*)::int from public.audit_log), 0, 'No audit log');
select is((select count(*)::int from public.app_settings), 0, 'No settings');
select is((select count(*)::int from public.algorithm_configs), 0, 'No algorithm weights');
select is(public.get_member_360(tests.id('member_a')), null, 'Member 360 is for staff only');

-- The directory
select ok(exists (select 1 from public.venues where id = tests.id('venue_one')), 'Published venues are visible');
select ok(not exists (select 1 from public.venues where id = tests.id('venue_draft')), 'Drafts are not');
select ok(not exists (select 1 from public.venues where id = tests.id('venue_hidden')), 'Nor venues in hidden cities');
select ok(not exists (select 1 from public.cities where id = tests.id('city_hidden')), 'Nor hidden cities');

-- Their team: Lifestyle Manager and the concierge of the current trip (not past trips)
select set_eq(
  $$ select staff_id from public.my_team() $$,
  $$ values (tests.id('lm1')), (tests.id('cc1')) $$,
  'my_team returns their manager and current concierge');

-- Profile edits
update public.profiles set full_name = 'Someone Else', preferred_name = 'Ally' where id = tests.id('member_a');
select is((select full_name from public.profiles), 'Member A', 'Members cannot rename themselves (names are on reservations)');
select is((select preferred_name from public.profiles), 'Ally', 'but can set what they like to be called');
select throws_ok(
  $$ update public.profiles set email = 'other@fixture.test' where id = tests.id('member_a') $$,
  '42501', null, 'Members cannot change their email through the API');

-- Taste: what they told us is theirs to edit; what we learned is not
update public.member_taste set stated_weight = 0.1, learned_weight = 0.9;
select is((select max(stated_weight) from public.member_taste), 0.1::real, 'Stated weights are editable');
select is((select max(learned_weight) from public.member_taste), 0::real, 'Learned weights are not');

-- Requests
select lives_ok(
  $$ insert into public.requests (id, member_id, type, body, status, assignee_id)
     values ('f5000000-0000-4000-a000-0000000000aa', tests.id('member_a'), 'dining', 'Lunch tomorrow',
             'confirmed', tests.id('cc4')) $$,
  'A member opens a request');
select is((select status::text from public.requests where id = 'f5000000-0000-4000-a000-0000000000aa'), 'new',
  'It always starts as new');
select is((select trip_id from public.requests where id = 'f5000000-0000-4000-a000-0000000000aa'), tests.id('trip_a1'),
  'It attaches to the trip they are on');
select is((select assignee_id from public.requests where id = 'f5000000-0000-4000-a000-0000000000aa'), tests.id('cc1'),
  'It goes to that trip''s concierge, whatever the member sent');
select ok((select first_response_due_at is not null and resolution_due_at is not null
           from public.requests where id = 'f5000000-0000-4000-a000-0000000000aa'), 'Response targets are set');
select throws_ok(
  $$ insert into public.requests (member_id, body) values (tests.id('member_b'), 'Not mine') $$,
  '42501', null, 'Members cannot open requests for someone else');

update public.requests set status = 'completed' where id = tests.id('request_a');
select is((select status::text from public.requests where id = tests.id('request_a')), 'in_progress',
  'Members cannot change a request''s status directly');

select lives_ok(
  $$ insert into public.messages (request_id, sender_id, body) values (tests.id('request_a'), tests.id('member_a'), 'Thank you') $$,
  'Members write in their own open requests');
select throws_ok(
  $$ insert into public.messages (request_id, sender_id, body, internal)
     values (tests.id('request_a'), tests.id('member_a'), 'psst', true) $$,
  '42501', null, 'Members cannot write internal notes');
select throws_ok(
  $$ insert into public.messages (request_id, sender_id, body) values (tests.id('request_b'), tests.id('member_a'), 'Hello') $$,
  '42501', null, 'Members cannot write in someone else''s request');

select is((public.cancel_request(tests.id('request_a'))).status::text, 'cancelled', 'Members can cancel their own request');
select throws_ok($$ select public.cancel_request(tests.id('request_b')) $$, 'P0002', null,
  'but not someone else''s');

-- Trips
select lives_ok(
  $$ insert into public.trips (id, member_id, city_id, starts_on, ends_on, city_concierge_id)
     values ('f4000000-0000-4000-a000-0000000000aa', tests.id('member_a'), tests.id('city_two'),
             current_date + 5, current_date + 7, tests.id('cc3')) $$,
  'Members add trips');
select is((select city_concierge_id from public.trips where id = 'f4000000-0000-4000-a000-0000000000aa'), null,
  'but cannot choose their own concierge (matching does)');
select throws_ok(
  $$ insert into public.trips (member_id, city_id, starts_on, ends_on)
     values (tests.id('member_a'), tests.id('city_hidden'), current_date + 5, current_date + 7) $$,
  '42501', null, 'Trips can''t be added in hidden cities');
select ok(length(public.share_trip(tests.id('trip_a1'))) >= 32, 'Members can create a share link for their trip');
select throws_ok($$ select public.share_trip(tests.id('trip_b1')) $$, 'P0002', null,
  'but not for someone else''s');

-- Ratings only after the booking has happened
select throws_ok(
  $$ insert into public.venue_ratings (booking_id, member_id, venue_id, score)
     values (tests.id('booking_a1'), tests.id('member_a'), tests.id('venue_one'), 5) $$,
  '42501', null, 'A booking can''t be rated before it happens');

-- Another member sees nothing of member A
select tests.as_user('member_b');
select is((select count(*)::int from public.profiles where id = tests.id('member_a')), 0, 'Members never see each other');
select is((select count(*)::int from public.bookings where member_id = tests.id('member_a')), 0, 'nor each other''s bookings');
select is((select count(*)::int from public.messages where request_id = tests.id('request_a')), 0, 'nor each other''s conversations');

-- A lapsed member can sign in and read, but can't ask for anything new
select tests.as_user('member_c');
select throws_ok(
  $$ insert into public.requests (member_id, body) values (tests.id('member_c'), 'Dinner') $$,
  '42501', null, 'Lapsed members cannot open requests');
select throws_ok(
  $$ insert into public.trips (member_id, city_id, starts_on, ends_on)
     values (tests.id('member_c'), tests.id('city_one'), current_date + 5, current_date + 7) $$,
  '42501', null, 'Lapsed members cannot add trips');

select * from finish();
rollback;
