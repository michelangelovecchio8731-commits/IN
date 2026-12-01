-- Routing, response targets, status history, options, share links, ratings, account deletion.
begin;
select * from no_plan();
select tests.fixture();

-- Routing
insert into public.trips (id, member_id, city_id, starts_on, ends_on)
values ('f4000000-0000-4000-a000-0000000000b1', tests.id('member_b'), tests.id('city_guides'), current_date, current_date + 2);
insert into public.requests (id, member_id, trip_id, body)
values ('f5000000-0000-4000-a000-0000000000b1', tests.id('member_b'), 'f4000000-0000-4000-a000-0000000000b1', 'Tapas tonight');
select is((select assignee_id from public.requests where id = 'f5000000-0000-4000-a000-0000000000b1'), tests.id('lm2'),
  'Requests in guides-only cities go to the Lifestyle Manager');
select is((select timezone from public.requests where id = 'f5000000-0000-4000-a000-0000000000b1'), 'Europe/Madrid',
  'and carry the city''s timezone');

insert into public.requests (id, member_id, body)
values ('f5000000-0000-4000-a000-0000000000c1', tests.id('member_c'), 'A dentist in Geneva');
select is((select assignee_id from public.requests where id = 'f5000000-0000-4000-a000-0000000000c1'), tests.id('lm1'),
  'Requests with no trip go to the Lifestyle Manager');
select is((select title from public.requests where id = 'f5000000-0000-4000-a000-0000000000c1'), 'A dentist in Geneva',
  'and get a title from their first line');

-- Response targets
insert into public.requests (id, member_id, trip_id, body, desired_at)
values ('f5000000-0000-4000-a000-0000000000d1', tests.id('member_a'), tests.id('trip_a1'), 'A table in two hours', now() + interval '2 hours'),
       ('f5000000-0000-4000-a000-0000000000d2', tests.id('member_a'), tests.id('trip_a1'), 'Dinner next week', now() + interval '7 days');
select is((select first_response_due_at - created_at from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'),
  interval '5 minutes', 'Urgent requests: first reply within 5 minutes');
select is((select resolution_due_at - created_at from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'),
  interval '45 minutes', 'and options within 45');
select is((select first_response_due_at - created_at from public.requests where id = 'f5000000-0000-4000-a000-0000000000d2'),
  interval '10 minutes', 'Other requests: first reply within 10 minutes');
select is((select resolution_due_at - created_at from public.requests where id = 'f5000000-0000-4000-a000-0000000000d2'),
  interval '2 hours', 'and options within 2 hours');

-- A concierge's first reply starts the work; internal notes don't count
insert into public.messages (request_id, sender_id, body, internal)
values ('f5000000-0000-4000-a000-0000000000d1', tests.id('cc1'), 'Checking with the venue', true);
select is((select status::text from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'), 'new',
  'Internal notes are not a reply');
insert into public.messages (request_id, sender_id, body)
values ('f5000000-0000-4000-a000-0000000000d1', tests.id('cc1'), 'Leave it with me.');
select is((select status::text from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'), 'in_progress',
  'The first reply moves the request to in progress');
select ok((select first_response_at is not null from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'),
  'and records the response time');
select set_eq(
  $$ select coalesce(from_status::text, '-') || '>' || to_status::text from public.request_events
     where request_id = 'f5000000-0000-4000-a000-0000000000d1' $$,
  $$ values ('->new'), ('new>in_progress') $$,
  'Status history is recorded');
update public.requests set status = 'completed' where id = 'f5000000-0000-4000-a000-0000000000d1';
select ok((select closed_at is not null from public.requests where id = 'f5000000-0000-4000-a000-0000000000d1'),
  'Closing a request stamps closed_at');

-- Options: the member taps one, the rest are declined
update public.requests set status = 'options_sent' where id = tests.id('request_a');
insert into public.request_options (id, request_id, position, title) values
  ('f9000000-0000-4000-a000-000000000001', tests.id('request_a'), 1, 'Option one'),
  ('f9000000-0000-4000-a000-000000000002', tests.id('request_a'), 2, 'Option two');
select tests.as_user('member_b');
select throws_ok($$ select public.select_option('f9000000-0000-4000-a000-000000000001') $$, 'P0002', null,
  'Nobody else can pick a member''s option');
select tests.as_user('member_a');
select is((public.select_option('f9000000-0000-4000-a000-000000000002')).status::text, 'selected',
  'The member picks an option');
select throws_ok($$ select public.select_option('f9000000-0000-4000-a000-000000000001') $$, 'P0001', null,
  'Once chosen, the others are no longer available');
select lives_ok($$ select public.mark_read(tests.id('request_a')) $$, 'Members mark conversations read');
select is((select count(*)::int from public.request_reads where request_id = tests.id('request_a')), 1, 'Read state is stored');
reset role;
select is((select status::text from public.request_options where id = 'f9000000-0000-4000-a000-000000000001'), 'declined',
  'The other option was declined');

-- Share links: anyone with the link sees the itinerary, not whose it is
select tests.as_user('member_a');
select set_config('tests.share_token', public.share_trip(tests.id('trip_a1')), true);
select tests.as_anon();
select is(public.shared_itinerary(current_setting('tests.share_token')) ->> 'city', 'Test One',
  'The share link shows the itinerary');
select is(jsonb_array_length(public.shared_itinerary(current_setting('tests.share_token')) -> 'bookings'), 1,
  'with its bookings');
select ok(position('Member A' in public.shared_itinerary(current_setting('tests.share_token'))::text) = 0,
  'but never the member''s name');
select is(public.shared_itinerary('0000000000000000000000000000000000000000'), null, 'Unknown links show nothing');
select throws_ok($$ select count(*) from public.trips $$, '42501', null, 'Anyone without a session reads no tables');
reset role;
select is((select count(*)::int from public.audit_log where action = 'trip.share_viewed'), 3, 'Share-link views are logged');
update public.trips set share_expires_at = now() - interval '1 minute' where id = tests.id('trip_a1');
select tests.as_anon();
select is(public.shared_itinerary(current_setting('tests.share_token')), null, 'Expired links stop working');
reset role;

-- Ratings update scores
update public.bookings set status = 'completed' where id = tests.id('booking_a1');
select tests.as_user('member_a');
select lives_ok(
  $$ insert into public.venue_ratings (booking_id, member_id, venue_id, score)
     values (tests.id('booking_a1'), tests.id('member_a'), tests.id('venue_one'), 5) $$,
  'Members rate the venue after a booking');
select lives_ok(
  $$ insert into public.concierge_ratings (booking_id, member_id, score) values (tests.id('booking_a1'), tests.id('member_a'), 5) $$,
  'and the concierge');
select throws_ok(
  $$ insert into public.venue_ratings (booking_id, member_id, venue_id, score)
     values (tests.id('booking_a1'), tests.id('member_a'), tests.id('venue_one'), 1) $$,
  '23505', null, 'once');
reset role;
select is((select rating_avg from public.venues where id = tests.id('venue_one')), 5.00::numeric(3, 2),
  'The venue''s average updates');
select is((select staff_id from public.concierge_ratings where booking_id = tests.id('booking_a1')), tests.id('cc1'),
  'The rating goes to the concierge who handled the request');
select is((select rating_count from public.staff where profile_id = tests.id('cc1')), 1, 'and their average updates');

-- Deleting an account removes personal data; ratings stay, anonymised
delete from auth.users where id = tests.id('member_a');
select is((select count(*)::int from public.profiles where id = tests.id('member_a')), 0, 'Deleting an account removes the profile');
select is((select count(*)::int from public.requests where member_id = tests.id('member_a')), 0, 'its requests');
select is((select count(*)::int from public.bookings where member_id = tests.id('member_a')), 0, 'its bookings');
select is((select count(*)::int from public.member_notes where member_id = tests.id('member_a')), 0, 'and private notes');
select is((select count(*)::int from public.venue_ratings where venue_id = tests.id('venue_one') and member_id is null), 1,
  'Ratings survive, anonymised');
select is((select rating_avg from public.venues where id = tests.id('venue_one')), 5.00::numeric(3, 2),
  'so venue scores are unaffected');

select * from finish();
rollback;
