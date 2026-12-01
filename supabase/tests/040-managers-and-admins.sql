-- Lifestyle Managers, admins, and two-factor enforcement.
begin;
select * from no_plan();
select tests.fixture();

select tests.as_user('lm1');
select ok(exists (select 1 from public.profiles where id = tests.id('member_a')), 'lm1 sees member A (portfolio)');
select ok(exists (select 1 from public.profiles where id = tests.id('member_c')), 'and member C (portfolio)');
select ok(not exists (select 1 from public.profiles where id = tests.id('member_b')), 'but not member B');
select ok(exists (select 1 from public.trips where id = tests.id('trip_a2')), 'Managers see their members'' trips in every city');
select is((select count(*)::int from public.concierge_ratings), 1, 'and the concierge ratings their members gave');
select is((select count(*)::int from public.concierge_assignments where trip_id = tests.id('trip_a1')), 1,
  'and the match breakdowns');
select is((select count(*)::int from public.concierge_assignments where trip_id = tests.id('trip_b1')), 0,
  'not for other portfolios');
select is((select count(*)::int from public.concierge_change_requests), 1, 'Requests to change concierge');
select is((select count(*)::int from public.memberships where member_id = tests.id('member_a')), 1, 'Membership status');
select is((select count(*)::int from public.applications), 0, 'No applications (admin only)');
select is((select count(*)::int from public.tier_prices), 0, 'No prices (admin only)');
select ok(exists (select 1 from public.partners where id = tests.id('partner_two')), 'Partners in every city');

select lives_ok(
  $$ insert into public.concierge_assignments (trip_id, staff_id, method, assigned_by, reason)
     values (tests.id('trip_a1'), tests.id('cc2'), 'override', tests.id('lm1'), 'Member asked') $$,
  'A manager overrides the match');
select throws_ok(
  $$ insert into public.concierge_assignments (trip_id, staff_id, method, assigned_by)
     values (tests.id('trip_b1'), tests.id('cc1'), 'override', tests.id('lm1')) $$,
  '42501', null, 'but not outside their portfolio');
update public.members set lifestyle_manager_id = tests.id('lm2') where profile_id = tests.id('member_a');
select is((select lifestyle_manager_id from public.members where profile_id = tests.id('member_a')), tests.id('lm1'),
  'Only admins move a member to another manager');

reset role;
select is((select city_concierge_id from public.trips where id = tests.id('trip_a1')), tests.id('cc2'),
  'After an override the trip has the new concierge');
select is((select assignee_id from public.requests where id = tests.id('request_a')), tests.id('cc2'),
  'and its open requests follow');
select is((select count(*)::int from public.concierge_assignments where trip_id = tests.id('trip_a1') and status = 'active'), 1,
  'There is only ever one active assignment');

select tests.as_user('lm2');
select ok(not exists (select 1 from public.profiles where id = tests.id('member_a')), 'lm2 does not see member A');
select is(public.get_member_360(tests.id('member_a')), null, 'nor open their profile');

select tests.as_user('admin');
select is((select count(*)::int from public.profiles
           where id in (tests.id('member_a'), tests.id('member_b'), tests.id('member_c'))), 3, 'Admins see every member');
select is((select count(*)::int from public.applications where email = 'applicant@fixture.test'), 1, 'and applications');
select ok((select count(*) from public.tier_prices) >= 2, 'and prices');
select ok(public.get_member_360(tests.id('member_b')) is not null, 'and can open any profile');
select ok((select count(*) from public.audit_log) >= 1, 'and read the audit log');
select is((select count(*)::int from public.member_notes where member_id = tests.id('member_a')), 0,
  'Even admins read private notes only through the audited view');
update public.members set lifestyle_manager_id = tests.id('lm2') where profile_id = tests.id('member_a');
select is((select lifestyle_manager_id from public.members where profile_id = tests.id('member_a')), tests.id('lm2'),
  'Admins can move a member to another manager');

-- Two-factor: staff who signed in without their authenticator app see nothing
select tests.as_user('admin', 'aal1');
select is((select count(*)::int from public.profiles where id = tests.id('member_a')), 0,
  'Without two-factor, an admin sees no members');
select is((select count(*)::int from public.applications), 0, 'nor applications');
select tests.as_user('cc1', 'aal1');
select is((select count(*)::int from public.requests where id = tests.id('request_a')), 0,
  'Without two-factor, a concierge sees no requests');
reset role;
update public.app_settings set value = 'false'::jsonb where key = 'staff_mfa_required';
select tests.as_user('cc2', 'aal1');
select is((select count(*)::int from public.requests where id = tests.id('request_a')), 1,
  'Two-factor can be relaxed for local development only');

select * from finish();
rollback;
