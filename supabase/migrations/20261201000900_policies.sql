-- Row Level Security for every table, implementing the access matrix in docs/plan.md.
-- Default deny: a table with RLS enabled and no matching policy returns nothing.
-- The service role (server routes, webhooks, matching) bypasses RLS by design.

create function app.member_is_active(m uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.memberships ms
    where ms.member_id = m and ms.ended_at is null
      and ms.status in ('active', 'past_due', 'cancelling')
  )
$$;

-- Enable RLS everywhere in public.
do $$
declare t record;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t.tablename);
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- Cities and tags: readable by everyone signed in (hidden cities: staff only)
-- ---------------------------------------------------------------------------
create policy "cities: read" on public.cities for select to authenticated
  using (launch_status <> 'hidden' or (select app.is_staff()));
create policy "cities: admin writes" on public.cities for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "tags: read" on public.tags for select to authenticated
  using (active or (select app.is_staff()));
create policy "tags: admin writes" on public.tags for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

-- ---------------------------------------------------------------------------
-- People
-- ---------------------------------------------------------------------------
create policy "profiles: self, colleagues, members in scope" on public.profiles for select to authenticated
  using (
    id = (select auth.uid())
    or (kind = 'staff' and (select app.is_staff()))
    or (kind = 'member' and app.staff_can_see_member(id))
  );
create policy "profiles: self or admin updates" on public.profiles for update to authenticated
  using (id = (select auth.uid()) or (select app.is_admin()))
  with check (id = (select auth.uid()) or (select app.is_admin()));

create policy "staff: self and colleagues" on public.staff for select to authenticated
  using (profile_id = (select auth.uid()) or (select app.is_staff()));
create policy "staff: self or admin updates" on public.staff for update to authenticated
  using ((profile_id = (select auth.uid()) and (select app.is_staff())) or (select app.is_admin()))
  with check ((profile_id = (select auth.uid()) and (select app.is_staff())) or (select app.is_admin()));

create policy "staff_cities: staff read" on public.staff_cities for select to authenticated
  using ((select app.is_staff()));
create policy "staff_cities: admin writes" on public.staff_cities for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "staff_specialties: staff read" on public.staff_specialties for select to authenticated
  using ((select app.is_staff()));
create policy "staff_specialties: admin writes" on public.staff_specialties for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "staff_time_off: staff read" on public.staff_time_off for select to authenticated
  using ((select app.is_staff()));
create policy "staff_time_off: own or admin" on public.staff_time_off for all to authenticated
  using ((staff_id = (select auth.uid()) and (select app.is_staff())) or (select app.is_admin()))
  with check ((staff_id = (select auth.uid()) and (select app.is_staff())) or (select app.is_admin()));

create policy "members: self or staff in scope" on public.members for select to authenticated
  using (profile_id = (select auth.uid()) or app.staff_can_see_member(profile_id));
create policy "members: self, their manager or admin updates" on public.members for update to authenticated
  using (profile_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(profile_id))
  with check (profile_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(profile_id));

-- ---------------------------------------------------------------------------
-- Configuration
-- ---------------------------------------------------------------------------
create policy "algorithm_configs: managers and admins read" on public.algorithm_configs for select to authenticated
  using ((select app.is_admin()) or (select app.is_manager()));
create policy "algorithm_configs: admin writes" on public.algorithm_configs for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "app_settings: admin" on public.app_settings for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

-- ---------------------------------------------------------------------------
-- Directory
-- ---------------------------------------------------------------------------
create policy "insiders: staff for their cities" on public.insiders for all to authenticated
  using (app.can_edit_city_content(city_id)) with check (app.can_edit_city_content(city_id));

create policy "venues: published in open cities, or staff" on public.venues for select to authenticated
  using (
    (select app.is_staff())
    or (status = 'published' and exists (
          select 1 from public.cities c where c.id = city_id and c.launch_status <> 'hidden'))
  );
create policy "venues: staff for their cities add" on public.venues for insert to authenticated
  with check (app.can_edit_city_content(city_id));
create policy "venues: staff for their cities edit" on public.venues for update to authenticated
  using (app.can_edit_city_content(city_id)) with check (app.can_edit_city_content(city_id));
create policy "venues: admin deletes" on public.venues for delete to authenticated
  using ((select app.is_admin()));

create policy "venue_tags: follow the venue" on public.venue_tags for select to authenticated
  using (exists (select 1 from public.venues v where v.id = venue_id));
create policy "venue_tags: staff for their cities" on public.venue_tags for all to authenticated
  using (exists (select 1 from public.venues v where v.id = venue_id and app.can_edit_city_content(v.city_id)))
  with check (exists (select 1 from public.venues v where v.id = venue_id and app.can_edit_city_content(v.city_id)));

create policy "venue_photos: follow the venue" on public.venue_photos for select to authenticated
  using (exists (select 1 from public.venues v where v.id = venue_id));
create policy "venue_photos: staff for their cities" on public.venue_photos for all to authenticated
  using (exists (select 1 from public.venues v where v.id = venue_id and app.can_edit_city_content(v.city_id)))
  with check (exists (select 1 from public.venues v where v.id = venue_id and app.can_edit_city_content(v.city_id)));

create policy "partners: staff with a reason" on public.partners for select to authenticated
  using (app.can_see_partner(id));
create policy "partners: managers and admins write" on public.partners for insert to authenticated
  with check ((select app.is_admin()) or (select app.is_manager()));
create policy "partners: managers and admins edit" on public.partners for update to authenticated
  using ((select app.is_admin()) or (select app.is_manager()))
  with check ((select app.is_admin()) or (select app.is_manager()));
create policy "partners: admin deletes" on public.partners for delete to authenticated
  using ((select app.is_admin()));

create policy "partner_agreements: staff with a reason" on public.partner_agreements for select to authenticated
  using (app.can_see_agreement(partner_id, venue_id));
create policy "partner_agreements: managers and admins write" on public.partner_agreements for all to authenticated
  using ((select app.is_admin()) or (select app.is_manager()))
  with check ((select app.is_admin()) or (select app.is_manager()));

create policy "agreement_blackouts: follow the agreement" on public.agreement_blackouts for select to authenticated
  using (exists (select 1 from public.partner_agreements a where a.id = agreement_id));
create policy "agreement_blackouts: managers and admins write" on public.agreement_blackouts for all to authenticated
  using ((select app.is_admin()) or (select app.is_manager()))
  with check ((select app.is_admin()) or (select app.is_manager()));

create policy "contacts: staff for their cities" on public.contacts for all to authenticated
  using (app.can_see_contact(venue_id, partner_id))
  with check (app.can_see_contact(venue_id, partner_id));

create policy "venue_imports: staff for their cities" on public.venue_imports for select to authenticated
  using (app.can_edit_city_content(city_id));
create policy "venue_imports: staff for their cities record" on public.venue_imports for insert to authenticated
  with check (app.can_edit_city_content(city_id) and uploaded_by = (select auth.uid()));

-- ---------------------------------------------------------------------------
-- Taste and private notes. Staff read taste only through audited functions.
-- ---------------------------------------------------------------------------
create policy "member_taste: own" on public.member_taste for all to authenticated
  using (member_id = (select auth.uid())) with check (member_id = (select auth.uid()));
create policy "member_taste_answers: own" on public.member_taste_answers for all to authenticated
  using (member_id = (select auth.uid())) with check (member_id = (select auth.uid()));
create policy "member_exclusions: own" on public.member_exclusions for all to authenticated
  using (member_id = (select auth.uid())) with check (member_id = (select auth.uid()));
create policy "saved_venues: own" on public.saved_venues for select to authenticated
  using (member_id = (select auth.uid()));
create policy "saved_venues: own save" on public.saved_venues for insert to authenticated
  with check (member_id = (select auth.uid()) and exists (select 1 from public.venues v where v.id = venue_id));
create policy "saved_venues: own unsave" on public.saved_venues for delete to authenticated
  using (member_id = (select auth.uid()));

create policy "member_notes: authors see their own" on public.member_notes for select to authenticated
  using (author_id = (select auth.uid()) and (select app.is_staff()));
create policy "member_notes: staff in scope add" on public.member_notes for insert to authenticated
  with check (author_id = (select auth.uid()) and app.staff_can_see_member(member_id));
create policy "member_notes: authors edit" on public.member_notes for update to authenticated
  using (author_id = (select auth.uid()) and (select app.is_staff()))
  with check (author_id = (select auth.uid()) and app.staff_can_see_member(member_id));
create policy "member_notes: authors delete" on public.member_notes for delete to authenticated
  using (author_id = (select auth.uid()) and (select app.is_staff()));

-- ---------------------------------------------------------------------------
-- Trips and matching
-- ---------------------------------------------------------------------------
create policy "trips: own or staff in scope" on public.trips for select to authenticated
  using (member_id = (select auth.uid())
         or app.staff_can_see_trip(member_id, city_id, city_concierge_id, ends_on));
create policy "trips: members add own; managers and admins on their behalf" on public.trips for insert to authenticated
  with check (
    (member_id = (select auth.uid())
     and app.member_is_active(member_id)
     and ends_on >= current_date - 1
     and exists (select 1 from public.cities c where c.id = city_id and c.launch_status <> 'hidden'))
    or (select app.is_admin())
    or app.manages_member(member_id)
  );
create policy "trips: own, their manager or admin edit" on public.trips for update to authenticated
  using (member_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(member_id))
  with check (member_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(member_id));

create policy "concierge_assignments: managers and admins" on public.concierge_assignments for select to authenticated
  using ((select app.is_admin())
         or app.manages_member((select t.member_id from public.trips t where t.id = trip_id)));
create policy "concierge_assignments: managers and admins override" on public.concierge_assignments for insert to authenticated
  with check (
    assigned_by = (select auth.uid())
    and method in ('override', 'member_request')
    and ((select app.is_admin())
         or app.manages_member((select t.member_id from public.trips t where t.id = trip_id)))
  );
create policy "concierge_assignments: admin edits" on public.concierge_assignments for update to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "concierge_change_requests: own, their manager, admin" on public.concierge_change_requests for select to authenticated
  using (member_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(member_id));
create policy "concierge_change_requests: members ask" on public.concierge_change_requests for insert to authenticated
  with check (
    member_id = (select auth.uid())
    and exists (select 1 from public.trips t where t.id = trip_id and t.member_id = (select auth.uid()))
  );
create policy "concierge_change_requests: managers and admins resolve" on public.concierge_change_requests for update to authenticated
  using ((select app.is_admin()) or app.manages_member(member_id))
  with check ((select app.is_admin()) or app.manages_member(member_id));

-- ---------------------------------------------------------------------------
-- Requests and conversations
-- ---------------------------------------------------------------------------
create policy "requests: own or staff with access" on public.requests for select to authenticated
  using (member_id = (select auth.uid())
         or app.staff_can_see_request(member_id, city_id, assignee_id, closed_at));
create policy "requests: active members ask; staff on their behalf" on public.requests for insert to authenticated
  with check (
    (member_id = (select auth.uid()) and app.member_is_active(member_id))
    or app.staff_can_see_member(member_id)
  );
create policy "requests: staff with access update" on public.requests for update to authenticated
  using (app.staff_can_see_request(member_id, city_id, assignee_id, closed_at))
  with check (app.staff_can_see_request(member_id, city_id, assignee_id, closed_at));

create policy "request_events: whoever sees the request" on public.request_events for select to authenticated
  using (app.can_see_request(request_id));

create policy "messages: own conversation, or staff with access" on public.messages for select to authenticated
  using (
    (not internal and exists (
       select 1 from public.requests r where r.id = request_id and r.member_id = (select auth.uid())))
    or app.staff_can_see_request_id(request_id)
  );
create policy "messages: members write in their open requests" on public.messages for insert to authenticated
  with check (
    sender_id = (select auth.uid())
    and kind = 'text' and not internal and booking_id is null
    and app.request_is_open_for_member(request_id)
    and app.member_is_active((select auth.uid()))
  );
create policy "messages: staff write where they have access" on public.messages for insert to authenticated
  with check (sender_id = (select auth.uid()) and app.staff_can_see_request_id(request_id));

create policy "request_reads: own" on public.request_reads for select to authenticated
  using (profile_id = (select auth.uid()));

create policy "request_options: whoever sees the request" on public.request_options for select to authenticated
  using (app.can_see_request(request_id));
create policy "request_options: staff with access write" on public.request_options for all to authenticated
  using (app.staff_can_see_request_id(request_id))
  with check (app.staff_can_see_request_id(request_id));

-- ---------------------------------------------------------------------------
-- Bookings and ratings
-- ---------------------------------------------------------------------------
create policy "bookings: own or staff in scope" on public.bookings for select to authenticated
  using (member_id = (select auth.uid()) or app.staff_can_see_member(member_id));
create policy "bookings: staff for their cities add" on public.bookings for insert to authenticated
  with check (
    (select app.is_admin()) or app.manages_member(member_id)
    or ((select app.is_concierge()) and city_id in (select app.my_city_ids())
        and app.concierge_scope_member(member_id))
  );
create policy "bookings: staff for their cities edit" on public.bookings for update to authenticated
  using (
    (select app.is_admin()) or app.manages_member(member_id)
    or ((select app.is_concierge()) and city_id in (select app.my_city_ids())
        and app.concierge_scope_member(member_id))
  )
  with check (
    (select app.is_admin()) or app.manages_member(member_id)
    or ((select app.is_concierge()) and city_id in (select app.my_city_ids())
        and app.concierge_scope_member(member_id))
  );

create policy "booking_internal: staff with access" on public.booking_internal for all to authenticated
  using (app.staff_can_see_booking_internal(booking_id))
  with check (app.staff_can_see_booking_internal(booking_id));

create policy "venue_ratings: own, managers, admins, concierges in scope" on public.venue_ratings for select to authenticated
  using (
    member_id = (select auth.uid())
    or (select app.is_admin()) or (select app.is_manager())
    or (member_id is not null and app.concierge_scope_member(member_id))
  );
create policy "venue_ratings: members rate their bookings" on public.venue_ratings for insert to authenticated
  with check (member_id = (select auth.uid()) and app.member_can_rate(booking_id));

create policy "concierge_ratings: own, their manager, admin" on public.concierge_ratings for select to authenticated
  using (
    member_id = (select auth.uid())
    or (select app.is_admin())
    or (member_id is not null and app.manages_member(member_id))
  );
create policy "concierge_ratings: members rate their bookings" on public.concierge_ratings for insert to authenticated
  with check (member_id = (select auth.uid()) and app.member_can_rate(booking_id));

-- ---------------------------------------------------------------------------
-- Membership and billing (prices never reach the app)
-- ---------------------------------------------------------------------------
create policy "membership_tiers: own tier, staff" on public.membership_tiers for select to authenticated
  using (
    (select app.is_staff())
    or exists (select 1 from public.memberships ms
               where ms.tier_id = membership_tiers.id and ms.member_id = (select auth.uid()))
  );
create policy "membership_tiers: admin writes" on public.membership_tiers for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "tier_prices: admin" on public.tier_prices for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "invite_codes: admin, or the member who owns the code" on public.invite_codes for select to authenticated
  using ((select app.is_admin()) or owner_member_id = (select auth.uid()));
create policy "invite_codes: admin writes" on public.invite_codes for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "applications: admin" on public.applications for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

create policy "memberships: own, their manager, admin" on public.memberships for select to authenticated
  using (member_id = (select auth.uid()) or (select app.is_admin()) or app.manages_member(member_id));
create policy "memberships: admin writes" on public.memberships for all to authenticated
  using ((select app.is_admin())) with check ((select app.is_admin()));

-- stripe_events: service role only (no policies).

-- ---------------------------------------------------------------------------
-- Operations
-- ---------------------------------------------------------------------------
create policy "reply_templates: shared and own" on public.reply_templates for select to authenticated
  using ((select app.is_staff()) and (owner_id is null or owner_id = (select auth.uid())));
create policy "reply_templates: own, or shared by managers and admins" on public.reply_templates for all to authenticated
  using ((select app.is_staff()) and (owner_id = (select auth.uid())
          or (owner_id is null and ((select app.is_admin()) or (select app.is_manager())))))
  with check ((select app.is_staff()) and (owner_id = (select auth.uid())
          or (owner_id is null and ((select app.is_admin()) or (select app.is_manager())))));

create policy "push_tokens: own" on public.push_tokens for all to authenticated
  using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

create policy "notification_prefs: own read" on public.notification_prefs for select to authenticated
  using (profile_id = (select auth.uid()));
create policy "notification_prefs: own create" on public.notification_prefs for insert to authenticated
  with check (profile_id = (select auth.uid()));
create policy "notification_prefs: own edit" on public.notification_prefs for update to authenticated
  using (profile_id = (select auth.uid())) with check (profile_id = (select auth.uid()));

create policy "notification_log: admin reads" on public.notification_log for select to authenticated
  using ((select app.is_admin()));

create policy "audit_log: admin reads" on public.audit_log for select to authenticated
  using ((select app.is_admin()));

-- ---------------------------------------------------------------------------
-- Grants. Explicit, so behaviour doesn't depend on whether the project
-- auto-exposes new tables. anon gets nothing; the website uses server routes.
-- ---------------------------------------------------------------------------
revoke all on all tables in schema public from anon;
revoke all on all sequences in schema public from anon;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;

-- Narrower column rights where members and staff share the authenticated role.
revoke update on public.profiles from authenticated;
grant update (full_name, preferred_name, phone) on public.profiles to authenticated;
revoke update on public.members from authenticated;
grant update (lifestyle_manager_id, home_city_id, home_city_other, travel_frequency,
              frequent_city_ids, languages, booking_alias, onboarded_at)
  on public.members to authenticated;
revoke update on public.staff from authenticated;
grant update (title, bio, languages, photo_path, roles, capacity, active) on public.staff to authenticated;
revoke insert, update, delete on public.audit_log from authenticated;
revoke all on public.stripe_events from authenticated;
revoke insert, update, delete on public.request_events from authenticated;
revoke insert, update, delete on public.request_reads from authenticated;
revoke insert, update, delete on public.notification_log from authenticated;

grant usage on schema app to authenticated, service_role;
revoke execute on all functions in schema app from public, anon;
grant execute on all functions in schema app to authenticated, service_role;
