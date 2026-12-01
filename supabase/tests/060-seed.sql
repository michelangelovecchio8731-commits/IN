-- The demo data is complete (runs after `supabase db reset`, which loads seed.sql).
begin;
select * from no_plan();

select is(
  (select count(*)::int from public.cities
   where slug in ('milan', 'rome', 'venice', 'paris', 'saint-tropez', 'london', 'madrid', 'new-york')),
  8, 'All eight launch cities exist');
select is(
  (select count(*)::int from public.cities c
   where c.slug in ('milan', 'rome', 'venice', 'paris', 'saint-tropez', 'london', 'madrid', 'new-york')
     and (select count(*) from public.venues v where v.city_id = c.id and v.status = 'published') = 8),
  8, 'Each has eight published venues');
select is(
  (select count(distinct category)::int from public.venues), 7, 'Venues cover every category');
select ok(
  (select bool_and(exists (
     select 1 from public.staff_cities sc join public.staff s on s.profile_id = sc.staff_id
     where sc.city_id = c.id and 'city_concierge' = any (s.roles)))
   from public.cities c
   where c.slug in ('milan', 'rome', 'venice', 'paris', 'saint-tropez', 'london', 'madrid', 'new-york')),
  'Every launch city has a City Concierge');
select is(
  (select count(*)::int from public.staff where 'lifestyle_manager' = any (roles)), 2, 'Two Lifestyle Managers');
select is(
  (select count(distinct status)::int from public.requests), 7, 'Requests exist at every status');
select is(
  (select count(*)::int from public.members m
   join public.memberships ms on ms.member_id = m.profile_id and ms.ended_at is null), 6,
  'Five demo members and the App Review account, all with memberships');
select is(
  (select ms.source::text from public.profiles p join public.memberships ms on ms.member_id = p.id
   where p.email = 'review@in.example'), 'complimentary', 'The App Review account is complimentary');
select ok(
  (select count(*) > 0 from public.bookings b join public.profiles p on p.id = b.member_id
   where p.email = 'review@in.example' and b.status = 'confirmed'),
  'The App Review account has plans tonight');
select is(
  (select count(*)::int from public.tier_prices where active and currency = 'usd'), 2, 'Two USD plans');
select is(
  (select unit_amount from public.tier_prices where lookup_key = 'core_1m_usd'), 33300, '$333 a month');
select is(
  (select unit_amount from public.tier_prices where lookup_key = 'core_6m_usd'), 99900, '$999 every six months');

select * from finish();
rollback;
