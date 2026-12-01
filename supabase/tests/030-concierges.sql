-- What City Concierges can see and do.
begin;
select * from no_plan();
select tests.fixture();

-- cc1: assigned to member A's current trip in test-one
select tests.as_user('cc1');
select ok(exists (select 1 from public.profiles where id = tests.id('member_a')), 'cc1 sees member A (assigned to their trip)');
select ok(not exists (select 1 from public.profiles where id = tests.id('member_b')),
  'cc1 does not see member B (trip more than 14 days away, not assigned)');
select ok(exists (select 1 from public.requests where id = tests.id('request_a')), 'cc1 sees member A''s request');
select ok(not exists (select 1 from public.requests where id = tests.id('request_b')), 'but not member B''s');
select is((select count(*)::int from public.messages where request_id = tests.id('request_a')), 3,
  'The whole conversation, internal notes included');
select ok(exists (select 1 from public.trips where id = tests.id('trip_a1')), 'The trip in their city');
select ok(not exists (select 1 from public.trips where id = tests.id('trip_a2')), 'not the member''s trips elsewhere');
select is((select count(*)::int from public.bookings where member_id = tests.id('member_a')), 2,
  'Past bookings everywhere, to personalise');
select ok(exists (select 1 from public.booking_internal where booking_id = tests.id('booking_a1')),
  'Booking internals in their city');
select ok(not exists (select 1 from public.booking_internal where booking_id = tests.id('booking_a2')),
  'not booking internals elsewhere');

select is((select count(*)::int from public.member_taste), 0, 'Taste is not readable directly');
select is((select count(*)::int from public.member_exclusions), 0, 'Never-book-me is not readable directly');
select is((select count(*)::int from public.member_notes), 0, 'Private notes are not readable directly');
select is((select count(*)::int from public.concierge_ratings), 0, 'No concierge ratings');
select is((select count(*)::int from public.concierge_assignments), 0, 'No match breakdowns');
select is((select count(*)::int from public.concierge_change_requests), 0,
  'Requests to change concierge stay hidden from concierges');
select is((select count(*)::int from public.applications), 0, 'No applications');
select is((select count(*)::int from public.audit_log), 0, 'No audit log');
select is((select count(*)::int from public.tier_prices), 0, 'No prices');

select ok(exists (select 1 from public.partners where id = tests.id('partner_one')), 'Partners in their city');
select ok(not exists (select 1 from public.partners where id = tests.id('partner_two')), 'not partners elsewhere');
select is((select count(*)::int from public.partner_agreements where partner_id = tests.id('partner_one')), 1,
  'Agreement terms in their city');
select is((select count(*)::int from public.partner_agreements where partner_id = tests.id('partner_two')), 0,
  'not agreement terms elsewhere');
select is((select count(*)::int from public.contacts where partner_id = tests.id('partner_two')), 0,
  'not contacts elsewhere');
select ok(exists (select 1 from public.venues where id = tests.id('venue_draft')), 'Staff see draft venues');

-- Member 360 goes through the audited function
select ok(public.get_member_360(tests.id('member_a')) is not null, 'cc1 opens Member 360 for member A');
select is(jsonb_array_length(public.get_member_360(tests.id('member_a')) -> 'notes'), 1, 'It includes private notes');
select is(jsonb_array_length(public.get_member_360(tests.id('member_a')) -> 'trips'), 1,
  'and only the trips in the concierge''s city');
select is(public.get_member_360(tests.id('member_a')) -> 'concierge_ratings', 'null'::jsonb,
  'but no concierge ratings');
select is(public.get_member_360(tests.id('member_b')), null, 'cc1 cannot open member B');
select ok(public.get_member_brief(tests.id('member_a'), tests.id('request_a')) ->> 'full_name' is not null,
  'The request sidebar brief works for members in scope');

-- Writes
select lives_ok(
  $$ insert into public.messages (request_id, sender_id, body) values (tests.id('request_a'), tests.id('cc1'), 'Options shortly.') $$,
  'cc1 replies in their request');
select throws_ok(
  $$ insert into public.messages (request_id, sender_id, body) values (tests.id('request_b'), tests.id('cc1'), 'Hello') $$,
  '42501', null, 'cc1 cannot write in requests they cannot see');
select lives_ok(
  $$ insert into public.member_notes (member_id, author_id, body) values (tests.id('member_a'), tests.id('cc1'), 'Window seat.') $$,
  'cc1 adds a private note for a member in scope');
select throws_ok(
  $$ insert into public.member_notes (member_id, author_id, body) values (tests.id('member_b'), tests.id('cc1'), 'x') $$,
  '42501', null, 'but not for members out of scope');
select lives_ok($$ update public.venues set summary = 'Updated' where id = tests.id('venue_one') $$,
  'cc1 edits venues in their city');
select throws_ok(
  $$ insert into public.venues (city_id, category, name) values (tests.id('city_two'), 'bar', 'Elsewhere') $$,
  '42501', null, 'but cannot add venues in other cities');
update public.venues set summary = 'Not mine to change' where id = tests.id('venue_two');
reset role;
select is((select summary from public.venues where id = tests.id('venue_two')), null,
  'nor edit venues in other cities');

-- cc2: same city, not assigned; member A is there now
select tests.as_user('cc2');
select ok(exists (select 1 from public.profiles where id = tests.id('member_a')),
  'cc2 sees member A through the current trip in their city');
select ok(exists (select 1 from public.requests where id = tests.id('request_a')), 'and the request, to cover for cc1');
select ok(not exists (select 1 from public.profiles where id = tests.id('member_b')), 'but not member B');

-- cc3: other city; member A's trip there ended 100 days ago
select tests.as_user('cc3');
select ok(not exists (select 1 from public.profiles where id = tests.id('member_a')),
  'cc3 lost access 30 days after the trip ended');
select is((select count(*)::int from public.bookings where member_id = tests.id('member_a')), 0, 'bookings included');
select is(public.get_member_360(tests.id('member_a')), null, 'and Member 360');
select ok(not exists (select 1 from public.requests where id = tests.id('request_a_old')),
  'and conversations they handled, 30 days after they closed');
select is((select count(*)::int from public.messages m where m.request_id = tests.id('request_a_old')), 0,
  'including their messages');

-- cc4: assigned to member B's trip a month away
select tests.as_user('cc4');
select ok(exists (select 1 from public.profiles where id = tests.id('member_b')), 'cc4 sees member B (assigned)');
select ok(exists (select 1 from public.profiles where id = tests.id('member_a')),
  'cc4 sees member A (current trip in their city)');

-- Every view was logged, denied attempts too
reset role;
select is((select count(*)::int from public.audit_log
           where actor_id = tests.id('cc1') and action = 'member.view' and member_id = tests.id('member_a')), 4,
  'Each Member 360 view by cc1 was logged');
select is((select count(*)::int from public.audit_log
           where actor_id = tests.id('cc1') and action = 'member.view_denied'), 1, 'The denied attempt was logged');
select is((select count(*)::int from public.audit_log
           where actor_id = tests.id('cc1') and action = 'member.brief'), 1, 'The sidebar brief was logged');
select is((select count(*)::int from public.audit_log
           where actor_id = tests.id('cc3') and action = 'member.view_denied'), 1, 'cc3''s attempt was logged');

select * from finish();
rollback;
