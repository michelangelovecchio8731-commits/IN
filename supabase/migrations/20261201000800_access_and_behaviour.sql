-- Access helpers used by RLS policies, plus the triggers that route requests,
-- record status history and keep assignments consistent.
--
-- Who can see a member (staff side):
--   * Admin: everyone.
--   * Lifestyle Manager: their portfolio (members.lifestyle_manager_id).
--   * City Concierge: members "in scope":
--       - assigned to one of the member's trips, until 30 days after it ends; or
--       - the member has a current trip, or one starting within 14 days, in a
--         city the concierge covers; or
--       - an open request is assigned to them directly.
--     Concierges see preferences and bookings everywhere (to personalise), but
--     trips and conversations only in their own cities.
-- Staff must have signed in with their authenticator app (aal2) unless the
-- staff_mfa_required setting is off (local development only).

-- ---------------------------------------------------------------------------
-- Identity
-- ---------------------------------------------------------------------------
create function app.setting(p_key text) returns jsonb
language sql stable security definer
set search_path = ''
as $$
  select s.value from public.app_settings s where s.key = p_key
$$;

create function app.staff_mfa_ok() returns boolean
language sql stable security definer
set search_path = ''
as $$
  select coalesce((auth.jwt() ->> 'aal') = 'aal2', false)
      or coalesce((app.setting('staff_mfa_required') #>> '{}')::boolean, true) = false
$$;

-- Roles of the signed-in staff member; null for members, inactive staff, or
-- staff who haven't completed two-factor sign-in.
create function app.staff_roles() returns public.staff_role[]
language sql stable security definer
set search_path = ''
as $$
  select s.roles from public.staff s
  where s.profile_id = auth.uid() and s.active and app.staff_mfa_ok()
$$;

create function app.is_staff() returns boolean
language sql stable security definer
set search_path = ''
as $$ select app.staff_roles() is not null $$;

create function app.has_role(r public.staff_role) returns boolean
language sql stable security definer
set search_path = ''
as $$ select coalesce(r = any (app.staff_roles()), false) $$;

create function app.is_admin() returns boolean
language sql stable security definer
set search_path = ''
as $$ select app.has_role('admin') $$;

create function app.is_manager() returns boolean
language sql stable security definer
set search_path = ''
as $$ select app.has_role('lifestyle_manager') $$;

create function app.is_concierge() returns boolean
language sql stable security definer
set search_path = ''
as $$ select app.has_role('city_concierge') $$;

create function app.my_city_ids() returns setof uuid
language sql stable security definer
set search_path = ''
as $$
  select sc.city_id from public.staff_cities sc
  where sc.staff_id = auth.uid() and app.is_staff()
$$;

-- ---------------------------------------------------------------------------
-- Scope
-- ---------------------------------------------------------------------------
create function app.manages_member(m uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_manager() and exists (
    select 1 from public.members mm
    where mm.profile_id = m and mm.lifestyle_manager_id = auth.uid()
  )
$$;

create function app.concierge_scope_member(m uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_concierge() and (
    exists (
      select 1 from public.trips t
      where t.member_id = m
        and t.city_concierge_id = auth.uid()
        and t.status <> 'cancelled'
        and t.ends_on >= current_date - 30
    )
    or exists (
      select 1 from public.trips t
      join public.staff_cities sc on sc.city_id = t.city_id and sc.staff_id = auth.uid()
      where t.member_id = m
        and t.status <> 'cancelled'
        and t.ends_on >= current_date
        and t.starts_on <= current_date + 14
    )
    or exists (
      select 1 from public.requests r
      where r.member_id = m
        and r.assignee_id = auth.uid()
        and r.status in ('new', 'in_progress', 'options_sent', 'confirmed')
    )
  )
$$;

create function app.staff_can_see_member(m uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin() or app.manages_member(m) or app.concierge_scope_member(m)
$$;

create function app.staff_can_see_trip(
  t_member uuid, t_city uuid, t_concierge uuid, t_ends_on date
) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin()
      or app.manages_member(t_member)
      or (app.is_concierge() and (
            (t_concierge = auth.uid() and t_ends_on >= current_date - 30)
            or (t_city in (select app.my_city_ids()) and app.concierge_scope_member(t_member))
         ))
$$;

-- Concierges: requests in their cities for members in scope, plus requests assigned
-- to them while open and for 30 days after they close.
create function app.staff_can_see_request(
  r_member uuid, r_city uuid, r_assignee uuid, r_closed_at timestamptz
) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin()
      or app.manages_member(r_member)
      or (app.is_concierge() and (
            (r_assignee = auth.uid() and (r_closed_at is null or r_closed_at > now() - interval '30 days'))
            or (r_city in (select app.my_city_ids()) and app.concierge_scope_member(r_member))
         ))
$$;

-- Member who owns the request, or staff who can see it.
create function app.can_see_request(rid uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.requests r
    where r.id = rid
      and (r.member_id = auth.uid()
           or app.staff_can_see_request(r.member_id, r.city_id, r.assignee_id, r.closed_at))
  )
$$;

create function app.staff_can_see_request_id(rid uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.requests r
    where r.id = rid
      and app.staff_can_see_request(r.member_id, r.city_id, r.assignee_id, r.closed_at)
  )
$$;

create function app.request_is_open_for_member(rid uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.requests r
    where r.id = rid and r.member_id = auth.uid()
      and r.status in ('new', 'in_progress', 'options_sent', 'confirmed')
  )
$$;

create function app.staff_can_see_booking_internal(b uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.bookings bk
    where bk.id = b
      and (app.is_admin()
           or app.manages_member(bk.member_id)
           or (app.is_concierge()
               and bk.city_id in (select app.my_city_ids())
               and app.concierge_scope_member(bk.member_id)))
  )
$$;

-- Directory: admins and Lifestyle Managers everywhere, concierges in their cities.
create function app.can_edit_city_content(c uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin() or app.is_manager()
      or (app.is_concierge() and c in (select app.my_city_ids()))
$$;

create function app.can_see_partner(p uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin() or app.is_manager()
      or (app.is_concierge() and (
            exists (select 1 from public.partners pa
                    where pa.id = p and pa.relationship_owner_id = auth.uid())
            or exists (select 1 from public.partner_agreements a
                       join public.venues v on v.id = a.venue_id
                       where a.partner_id = p and v.city_id in (select app.my_city_ids()))
         ))
$$;

create function app.can_see_agreement(a_partner uuid, a_venue uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin() or app.is_manager()
      or (app.is_concierge() and (
            exists (select 1 from public.venues v
                    where v.id = a_venue and v.city_id in (select app.my_city_ids()))
            or exists (select 1 from public.partners pa
                       where pa.id = a_partner and pa.relationship_owner_id = auth.uid())
         ))
$$;

create function app.can_see_contact(c_venue uuid, c_partner uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select app.is_admin() or app.is_manager()
      or (app.is_concierge() and (
            (c_venue is not null and exists (
               select 1 from public.venues v
               where v.id = c_venue and v.city_id in (select app.my_city_ids())))
            or (c_partner is not null and app.can_see_partner(c_partner))
         ))
$$;

create function app.member_can_rate(b uuid) returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.bookings bk
    where bk.id = b and bk.member_id = auth.uid()
      and (bk.status = 'completed'
           or (bk.status = 'confirmed' and coalesce(bk.ends_at, bk.starts_at) < now()))
  )
$$;

-- ---------------------------------------------------------------------------
-- Audit
-- ---------------------------------------------------------------------------
create function app.log_audit(
  p_action text, p_member uuid, p_entity text, p_entity_id uuid, p_metadata jsonb default '{}'
) returns void
language sql volatile security definer
set search_path = ''
as $$
  insert into public.audit_log (actor_id, actor_roles, action, member_id, entity, entity_id, metadata)
  values (
    auth.uid(),
    coalesce((select s.roles::text[] from public.staff s where s.profile_id = auth.uid()), '{}'),
    p_action, p_member, p_entity, p_entity_id, coalesce(p_metadata, '{}')
  )
$$;

-- ---------------------------------------------------------------------------
-- Guards: what members (and staff) may change on rows they can update
-- ---------------------------------------------------------------------------
create function app.profiles_guard() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not (app.is_privileged() or app.is_admin()) then
    -- Names are changed by the team, so the name on reservations stays right.
    new.full_name := old.full_name;
  end if;
  return new;
end
$$;
create trigger profiles_guard before update on public.profiles
  for each row execute function app.profiles_guard();

create function app.members_guard() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not (app.is_privileged() or app.is_admin()) then
    new.lifestyle_manager_id := old.lifestyle_manager_id;
  end if;
  return new;
end
$$;
create trigger members_guard before update on public.members
  for each row execute function app.members_guard();

create function app.staff_guard() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not (app.is_privileged() or app.is_admin()) then
    new.roles := old.roles;
    new.capacity := old.capacity;
    new.active := old.active;
    new.rating_avg := old.rating_avg;
    new.rating_count := old.rating_count;
  end if;
  return new;
end
$$;
create trigger staff_guard before update on public.staff
  for each row execute function app.staff_guard();

create function app.trips_guard() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not (app.is_privileged() or app.is_staff()) then
    if tg_op = 'INSERT' then
      new.city_concierge_id := null;
      new.share_token := null;
      new.share_expires_at := null;
      new.status := case when new.starts_on <= current_date then 'in_progress' else 'upcoming' end;
    else
      new.member_id := old.member_id;
      new.city_id := old.city_id;
      new.city_concierge_id := old.city_concierge_id;
      new.share_token := old.share_token;
      new.share_expires_at := old.share_expires_at;
      if new.status is distinct from old.status and new.status <> 'cancelled' then
        new.status := old.status;
      end if;
    end if;
  end if;
  return new;
end
$$;
create trigger trips_guard before insert or update on public.trips
  for each row execute function app.trips_guard();

-- ---------------------------------------------------------------------------
-- Requests: routing, response-time targets, status history
-- ---------------------------------------------------------------------------
create function app.trip_owner_and_city(p_trip uuid, out member_id uuid, out city_id uuid)
language sql stable security definer
set search_path = ''
as $$
  select t.member_id, t.city_id from public.trips t where t.id = p_trip
$$;

create function app.city_timezone(p_city uuid) returns text
language sql stable security definer
set search_path = ''
as $$ select c.timezone from public.cities c where c.id = p_city $$;

-- The member's trip happening now (one day's grace either side), preferring the city given.
create function app.current_trip_for(p_member uuid, p_city uuid) returns uuid
language sql stable security definer
set search_path = ''
as $$
  select t.id from public.trips t
  where t.member_id = p_member
    and t.status <> 'cancelled'
    and current_date between t.starts_on - 1 and t.ends_on + 1
    and (p_city is null or t.city_id = p_city)
  order by t.starts_on desc
  limit 1
$$;

-- The trip's City Concierge where the city has full concierge service;
-- otherwise (no trip, guides-only city, outside our cities) the Lifestyle Manager.
create function app.route_request(p_member uuid, p_trip uuid) returns uuid
language sql stable security definer
set search_path = ''
as $$
  select coalesce(
    (select t.city_concierge_id
     from public.trips t join public.cities c on c.id = t.city_id
     where t.id = p_trip and c.launch_status = 'full_concierge'),
    (select m.lifestyle_manager_id from public.members m where m.profile_id = p_member)
  )
$$;

create function app.default_request_title(
  p_conversation boolean, p_type public.request_type, p_body text
) returns text
language sql immutable
set search_path = ''
as $$
  select case
    when p_conversation then 'Conversation'
    when nullif(btrim(split_part(coalesce(p_body, ''), E'\n', 1)), '') is not null then
      case when length(btrim(split_part(p_body, E'\n', 1))) > 60
           then left(btrim(split_part(p_body, E'\n', 1)), 59) || '…'
           else btrim(split_part(p_body, E'\n', 1)) end
    when p_type is not null then initcap(replace(p_type::text, '_', ' '))
    else 'Request'
  end
$$;

create function app.requests_before_insert() returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_trusted boolean := app.is_privileged() or app.is_staff();
  v_trip record;
  v_sla jsonb := coalesce(app.setting('sla'), '{}');
  v_urgent boolean;
begin
  if not v_trusted then
    -- Members can't set anything the team controls.
    new.status := 'new';
    new.assignee_id := null;
    new.first_response_due_at := null;
    new.resolution_due_at := null;
    new.first_response_at := null;
    new.last_message_at := null;
    new.closed_at := null;
    new.unfulfilled_reason := null;
  end if;

  if new.trip_id is null then
    new.trip_id := app.current_trip_for(new.member_id, new.city_id);
  end if;

  if new.trip_id is not null then
    select * into v_trip from app.trip_owner_and_city(new.trip_id);
    if v_trip.member_id is distinct from new.member_id then
      raise exception 'Trip does not belong to this member' using errcode = '22023';
    end if;
    new.city_id := v_trip.city_id;
  end if;

  if new.city_id is not null then
    new.timezone := coalesce(app.city_timezone(new.city_id), new.timezone);
  end if;

  if new.assignee_id is null then
    new.assignee_id := app.route_request(new.member_id, new.trip_id);
  end if;

  if new.first_response_due_at is null then
    v_urgent := coalesce(new.desired_at < now() + make_interval(
                  hours => coalesce((v_sla ->> 'urgent_window_hours')::int, 6)), false)
             or coalesce(new.desired_date <= (now() at time zone new.timezone)::date, false);
    new.first_response_due_at := now() + make_interval(mins => coalesce((v_sla ->> case when v_urgent
      then 'urgent_first_response_minutes' else 'first_response_minutes' end)::int, 10));
    new.resolution_due_at := now() + make_interval(mins => coalesce((v_sla ->> case when v_urgent
      then 'urgent_resolution_minutes' else 'resolution_minutes' end)::int, 120));
  end if;

  new.last_message_at := coalesce(new.last_message_at, now());
  if btrim(coalesce(new.title, '')) = '' then
    new.title := app.default_request_title(new.is_conversation, new.type, new.body);
  end if;
  return new;
end
$$;
create trigger requests_before_insert before insert on public.requests
  for each row execute function app.requests_before_insert();

create function app.requests_before_update() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.member_id is distinct from old.member_id then
    raise exception 'A request cannot move to another member' using errcode = '22023';
  end if;
  if new.status is distinct from old.status then
    if new.status in ('completed', 'cancelled', 'unfulfilled') then
      new.closed_at := coalesce(new.closed_at, now());
    else
      new.closed_at := null;
    end if;
  end if;
  return new;
end
$$;
create trigger requests_before_update before update on public.requests
  for each row execute function app.requests_before_update();

create function app.requests_record_status() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.request_events (request_id, actor_id, from_status, to_status)
  values (new.id, auth.uid(), case when tg_op = 'UPDATE' then old.status end, new.status);
  return null;
end
$$;
create trigger requests_record_status_insert after insert on public.requests
  for each row execute function app.requests_record_status();
create trigger requests_record_status_update after update of status on public.requests
  for each row when (old.status is distinct from new.status)
  execute function app.requests_record_status();

-- ---------------------------------------------------------------------------
-- Messages: first response, auto "in progress", last activity
-- ---------------------------------------------------------------------------
create function app.messages_before_insert() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not app.is_privileged() then
    new.sender_id := auth.uid();
    new.created_at := now();
  end if;
  return new;
end
$$;
create trigger messages_before_insert before insert on public.messages
  for each row execute function app.messages_before_insert();

create function app.messages_after_insert() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_from_staff boolean := exists (select 1 from public.staff s where s.profile_id = new.sender_id);
begin
  update public.requests r set
    last_message_at = case when new.internal then r.last_message_at
                           else greatest(coalesce(r.last_message_at, new.created_at), new.created_at) end,
    first_response_at = case when v_from_staff and not new.internal and r.first_response_at is null
                             then new.created_at else r.first_response_at end,
    status = case when v_from_staff and not new.internal and r.status = 'new'
                  then 'in_progress'::public.request_status else r.status end
  where r.id = new.request_id;
  return null;
end
$$;
create trigger messages_after_insert after insert on public.messages
  for each row execute function app.messages_after_insert();

-- ---------------------------------------------------------------------------
-- Concierge assignments: one active per trip; the trip and its open requests follow
-- ---------------------------------------------------------------------------
create function app.concierge_assignments_before_insert() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = 'active' then
    update public.concierge_assignments
    set status = 'replaced', ended_at = now()
    where trip_id = new.trip_id and status = 'active';
  end if;
  return new;
end
$$;
create trigger concierge_assignments_before_insert before insert on public.concierge_assignments
  for each row execute function app.concierge_assignments_before_insert();

create function app.concierge_assignments_after_insert() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_previous uuid;
  v_full_service boolean;
begin
  if new.status <> 'active' then
    return null;
  end if;
  select t.city_concierge_id, c.launch_status = 'full_concierge'
    into v_previous, v_full_service
  from public.trips t join public.cities c on c.id = t.city_id
  where t.id = new.trip_id;

  update public.trips set city_concierge_id = new.staff_id where id = new.trip_id;

  if v_full_service then
    update public.requests
    set assignee_id = new.staff_id
    where trip_id = new.trip_id
      and status in ('new', 'in_progress', 'options_sent', 'confirmed')
      and (assignee_id is null or assignee_id = v_previous);
  end if;
  return null;
end
$$;
create trigger concierge_assignments_after_insert after insert on public.concierge_assignments
  for each row execute function app.concierge_assignments_after_insert();

-- ---------------------------------------------------------------------------
-- Bookings: fill city and timezone; keep member, request and trip consistent
-- ---------------------------------------------------------------------------
create function app.bookings_defaults() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_member uuid;
begin
  if new.request_id is not null then
    select r.member_id into v_member from public.requests r where r.id = new.request_id;
    if v_member is distinct from new.member_id then
      raise exception 'Request does not belong to this member' using errcode = '22023';
    end if;
    if new.trip_id is null then
      select r.trip_id into new.trip_id from public.requests r where r.id = new.request_id;
    end if;
  end if;
  if new.trip_id is not null then
    select t.member_id into v_member from public.trips t where t.id = new.trip_id;
    if v_member is distinct from new.member_id then
      raise exception 'Trip does not belong to this member' using errcode = '22023';
    end if;
  end if;
  if new.city_id is null then
    new.city_id := coalesce(
      (select v.city_id from public.venues v where v.id = new.venue_id),
      (select t.city_id from public.trips t where t.id = new.trip_id),
      (select r.city_id from public.requests r where r.id = new.request_id));
  end if;
  if new.timezone is null then
    new.timezone := coalesce(
      (select v.timezone from public.venues v where v.id = new.venue_id),
      (select c.timezone from public.cities c where c.id = new.city_id));
  end if;
  return new;
end
$$;
create trigger bookings_defaults before insert or update of member_id, request_id, trip_id, venue_id, city_id
  on public.bookings for each row execute function app.bookings_defaults();

-- ---------------------------------------------------------------------------
-- Ratings: fill venue/concierge from the booking; keep averages current
-- ---------------------------------------------------------------------------
create function app.venue_ratings_defaults() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.booking_id is not null then
    select b.venue_id, b.member_id into new.venue_id, new.member_id
    from public.bookings b where b.id = new.booking_id;
  end if;
  if new.venue_id is null then
    raise exception 'This booking has no venue to rate' using errcode = '23502';
  end if;
  return new;
end
$$;
create trigger venue_ratings_defaults before insert on public.venue_ratings
  for each row execute function app.venue_ratings_defaults();

create function app.concierge_ratings_defaults() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.booking_id is not null then
    select b.member_id,
           coalesce(new.staff_id, r.assignee_id, t.city_concierge_id)
      into new.member_id, new.staff_id
    from public.bookings b
    left join public.requests r on r.id = b.request_id
    left join public.trips t on t.id = b.trip_id
    where b.id = new.booking_id;
  end if;
  if new.staff_id is null then
    raise exception 'No concierge to rate for this booking' using errcode = '23502';
  end if;
  return new;
end
$$;
create trigger concierge_ratings_defaults before insert on public.concierge_ratings
  for each row execute function app.concierge_ratings_defaults();

create function app.refresh_venue_rating() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_venue uuid := coalesce(new.venue_id, old.venue_id);
begin
  update public.venues v set
    rating_count = s.n,
    rating_avg = s.avg
  from (select count(*)::int as n, round(avg(score), 2) as avg
        from public.venue_ratings where venue_id = v_venue) s
  where v.id = v_venue;
  return null;
end
$$;
create trigger venue_ratings_refresh after insert or update or delete on public.venue_ratings
  for each row execute function app.refresh_venue_rating();

create function app.refresh_staff_rating() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_staff uuid := coalesce(new.staff_id, old.staff_id);
begin
  update public.staff st set
    rating_count = s.n,
    rating_avg = s.avg
  from (select count(*)::int as n, round(avg(score), 2) as avg
        from public.concierge_ratings where staff_id = v_staff) s
  where st.profile_id = v_staff;
  return null;
end
$$;
create trigger concierge_ratings_refresh after insert or update or delete on public.concierge_ratings
  for each row execute function app.refresh_staff_rating();
