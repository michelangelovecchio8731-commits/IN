-- Functions the apps call (exposed through the Data API as RPCs) and the queue view.

-- ---------------------------------------------------------------------------
-- Member 360 for staff. Checks access and writes the audit row in the same call,
-- so a profile can't be read without being logged. Denied attempts are logged too.
-- Returns null when the caller may not see the member.
-- ---------------------------------------------------------------------------
create function public.get_member_360(p_member_id uuid) returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_sees_concierge_ratings boolean;
  v_result jsonb;
begin
  if not app.staff_can_see_member(p_member_id) then
    if app.is_staff() then
      perform app.log_audit('member.view_denied', p_member_id, 'member', p_member_id);
    end if;
    return null;
  end if;

  perform app.log_audit('member.view', p_member_id, 'member', p_member_id);
  v_sees_concierge_ratings := app.is_admin() or app.manages_member(p_member_id);

  select jsonb_build_object(
    'profile', jsonb_build_object(
      'id', p.id, 'full_name', p.full_name, 'preferred_name', p.preferred_name,
      'email', p.email, 'phone', p.phone),
    'member', jsonb_build_object(
      'member_number', m.member_number, 'member_since', m.created_at,
      'home_city_id', m.home_city_id, 'home_city_other', m.home_city_other,
      'travel_frequency', m.travel_frequency, 'frequent_city_ids', m.frequent_city_ids,
      'languages', m.languages, 'booking_alias', m.booking_alias, 'onboarded_at', m.onboarded_at),
    'lifestyle_manager', (
      select jsonb_build_object('id', lp.id, 'full_name', lp.full_name, 'preferred_name', lp.preferred_name)
      from public.profiles lp where lp.id = m.lifestyle_manager_id),
    'membership', (
      select jsonb_build_object(
        'status', ms.status, 'source', ms.source, 'current_period_end', ms.current_period_end,
        'cancel_at_period_end', ms.cancel_at_period_end, 'started_at', ms.started_at)
      from public.memberships ms where ms.member_id = m.profile_id and ms.ended_at is null),
    'taste', coalesce((
      select jsonb_agg(jsonb_build_object(
               'tag', t.slug, 'label', t.label, 'dimension', t.dimension,
               'stated', mt.stated_weight, 'learned', mt.learned_weight)
             order by t.dimension, mt.stated_weight + mt.learned_weight desc)
      from public.member_taste mt join public.tags t on t.id = mt.tag_id
      where mt.member_id = m.profile_id), '[]'),
    'answers', coalesce((
      select jsonb_agg(jsonb_build_object(
               'question', a.question_key, 'options', a.option_keys, 'text', a.free_text,
               'answered_at', a.answered_at) order by a.question_key)
      from public.member_taste_answers a where a.member_id = m.profile_id), '[]'),
    'exclusions', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', e.id, 'venue_id', e.venue_id, 'venue', v.name, 'tag', t.slug,
               'tag_label', t.label, 'note', e.note) order by e.created_at)
      from public.member_exclusions e
      left join public.venues v on v.id = e.venue_id
      left join public.tags t on t.id = e.tag_id
      where e.member_id = m.profile_id), '[]'),
    'saved_venues', coalesce((
      select jsonb_agg(jsonb_build_object('venue_id', v.id, 'name', v.name, 'city_id', v.city_id)
             order by s.created_at desc)
      from public.saved_venues s join public.venues v on v.id = s.venue_id
      where s.member_id = m.profile_id), '[]'),
    'trips', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', tr.id, 'city_id', tr.city_id, 'city', c.name, 'starts_on', tr.starts_on,
               'ends_on', tr.ends_on, 'purpose', tr.purpose, 'travelling_with', tr.travelling_with,
               'party_size', tr.party_size, 'status', tr.status,
               'city_concierge_id', tr.city_concierge_id, 'notes', tr.notes)
             order by tr.starts_on desc)
      from public.trips tr join public.cities c on c.id = tr.city_id
      where tr.member_id = m.profile_id
        and app.staff_can_see_trip(tr.member_id, tr.city_id, tr.city_concierge_id, tr.ends_on)), '[]'),
    'bookings', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', b.id, 'title', b.title, 'venue_id', b.venue_id, 'city_id', b.city_id,
               'starts_at', b.starts_at, 'timezone', b.timezone, 'party_size', b.party_size,
               'status', b.status) order by b.starts_at desc)
      from (select * from public.bookings bk where bk.member_id = m.profile_id
            order by bk.starts_at desc limit 50) b), '[]'),
    'venue_ratings', coalesce((
      select jsonb_agg(jsonb_build_object(
               'venue_id', vr.venue_id, 'venue', v.name, 'score', vr.score, 'note', vr.note,
               'created_at', vr.created_at) order by vr.created_at desc)
      from public.venue_ratings vr join public.venues v on v.id = vr.venue_id
      where vr.member_id = m.profile_id), '[]'),
    'concierge_ratings', case when v_sees_concierge_ratings then coalesce((
      select jsonb_agg(jsonb_build_object(
               'staff_id', cr.staff_id, 'score', cr.score, 'note', cr.note,
               'created_at', cr.created_at) order by cr.created_at desc)
      from public.concierge_ratings cr where cr.member_id = m.profile_id), '[]') end,
    'notes', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', n.id, 'body', n.body, 'pinned', n.pinned, 'author_id', n.author_id,
               'author', coalesce(ap.preferred_name, ap.full_name), 'created_at', n.created_at)
             order by n.pinned desc, n.created_at desc)
      from public.member_notes n left join public.profiles ap on ap.id = n.author_id
      where n.member_id = m.profile_id), '[]')
  )
  into v_result
  from public.members m
  join public.profiles p on p.id = m.profile_id
  where m.profile_id = p_member_id;

  return v_result;
end
$$;

-- Compact version for the request workspace sidebar. Also audited.
create function public.get_member_brief(p_member_id uuid, p_request_id uuid default null)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  if not app.staff_can_see_member(p_member_id) then
    if app.is_staff() then
      perform app.log_audit('member.brief_denied', p_member_id, 'request', p_request_id);
    end if;
    return null;
  end if;

  perform app.log_audit('member.brief', p_member_id, 'request', p_request_id);

  select jsonb_build_object(
    'id', p.id,
    'full_name', p.full_name,
    'preferred_name', p.preferred_name,
    'phone', p.phone,
    'languages', m.languages,
    'booking_alias', m.booking_alias,
    'member_number', m.member_number,
    'dietary', coalesce((
      select jsonb_agg(t.label order by t.sort_order)
      from public.member_taste mt join public.tags t on t.id = mt.tag_id
      where mt.member_id = m.profile_id and t.dimension = 'dietary'
        and mt.stated_weight + mt.learned_weight > 0), '[]'),
    'exclusions', coalesce((
      select jsonb_agg(coalesce(v.name, t.label, e.note) order by e.created_at)
      from public.member_exclusions e
      left join public.venues v on v.id = e.venue_id
      left join public.tags t on t.id = e.tag_id
      where e.member_id = m.profile_id), '[]'),
    'top_tastes', coalesce((
      select jsonb_agg(x.label order by x.w desc)
      from (select t.label, mt.stated_weight + mt.learned_weight as w
            from public.member_taste mt join public.tags t on t.id = mt.tag_id
            where mt.member_id = m.profile_id and t.dimension <> 'dietary'
              and mt.stated_weight + mt.learned_weight > 0
            order by w desc limit 8) x), '[]'),
    'pinned_notes', coalesce((
      select jsonb_agg(jsonb_build_object('body', n.body, 'created_at', n.created_at)
             order by n.created_at desc)
      from public.member_notes n where n.member_id = m.profile_id and n.pinned), '[]')
  )
  into v_result
  from public.members m join public.profiles p on p.id = m.profile_id
  where m.profile_id = p_member_id;

  return v_result;
end
$$;

-- ---------------------------------------------------------------------------
-- The member's team: their Lifestyle Manager and the City Concierges of current
-- and upcoming trips. Public fields only.
-- ---------------------------------------------------------------------------
create function public.my_team()
returns table (
  staff_id uuid,
  role public.staff_role,
  trip_id uuid,
  city_id uuid,
  city_name text,
  full_name text,
  preferred_name text,
  title text,
  bio text,
  languages text[],
  photo_path text
)
language sql
stable
security definer
set search_path = ''
as $$
  select s.profile_id, 'lifestyle_manager'::public.staff_role, null::uuid, null::uuid, null::text,
         p.full_name, p.preferred_name, s.title, s.bio, s.languages, s.photo_path
  from public.members m
  join public.staff s on s.profile_id = m.lifestyle_manager_id
  join public.profiles p on p.id = s.profile_id
  where m.profile_id = auth.uid()
  union all
  select s.profile_id, 'city_concierge'::public.staff_role, t.id, t.city_id, c.name,
         p.full_name, p.preferred_name, s.title, s.bio, s.languages, s.photo_path
  from public.trips t
  join public.staff s on s.profile_id = t.city_concierge_id
  join public.profiles p on p.id = s.profile_id
  join public.cities c on c.id = t.city_id
  where t.member_id = auth.uid() and t.status <> 'cancelled' and t.ends_on >= current_date
$$;

-- ---------------------------------------------------------------------------
-- Member actions on requests (members have no direct UPDATE rights on requests)
-- ---------------------------------------------------------------------------
create function public.select_option(p_option_id uuid) returns public.request_options
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_option public.request_options;
  v_request public.requests;
begin
  select * into v_option from public.request_options where id = p_option_id for update;
  if not found then
    raise exception 'Option not found' using errcode = 'P0002';
  end if;
  select * into v_request from public.requests where id = v_option.request_id for update;
  if v_request.member_id is distinct from auth.uid() then
    raise exception 'Option not found' using errcode = 'P0002';
  end if;
  if v_request.status <> 'options_sent' or v_option.status <> 'offered' then
    raise exception 'This option is no longer available' using errcode = 'P0001';
  end if;
  if v_option.hold_until is not null and v_option.hold_until < now() then
    update public.request_options set status = 'expired' where id = v_option.id;
    raise exception 'This option is no longer held' using errcode = 'P0001';
  end if;

  update public.request_options set status = 'declined'
  where request_id = v_request.id and status = 'offered' and id <> v_option.id;
  update public.request_options set status = 'selected', selected_at = now()
  where id = v_option.id
  returning * into v_option;

  insert into public.messages (request_id, sender_id, kind, body)
  values (v_request.id, auth.uid(), 'system', 'Chose ' || v_option.title);

  return v_option;
end
$$;

create function public.cancel_request(p_request_id uuid) returns public.requests
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_request public.requests;
begin
  select * into v_request from public.requests where id = p_request_id for update;
  if not found or v_request.member_id is distinct from auth.uid() then
    raise exception 'Request not found' using errcode = 'P0002';
  end if;
  if v_request.status in ('completed', 'cancelled', 'unfulfilled') then
    return v_request;
  end if;

  update public.requests set status = 'cancelled' where id = p_request_id
  returning * into v_request;
  update public.request_options set status = 'withdrawn'
  where request_id = p_request_id and status = 'offered';
  insert into public.messages (request_id, sender_id, kind, body)
  values (p_request_id, auth.uid(), 'system', 'Request cancelled');

  return v_request;
end
$$;

create function public.mark_read(p_request_id uuid) returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not app.can_see_request(p_request_id) then
    return;
  end if;
  insert into public.request_reads (request_id, profile_id, last_read_at)
  values (p_request_id, auth.uid(), now())
  on conflict (request_id, profile_id) do update set last_read_at = excluded.last_read_at;
end
$$;

-- ---------------------------------------------------------------------------
-- Companion share link for a trip's itinerary
-- ---------------------------------------------------------------------------
create function public.share_trip(p_trip_id uuid, p_enabled boolean default true) returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_trip public.trips;
  v_token text;
begin
  select * into v_trip from public.trips where id = p_trip_id for update;
  if not found or v_trip.member_id is distinct from auth.uid() then
    raise exception 'Trip not found' using errcode = 'P0002';
  end if;

  if not p_enabled then
    update public.trips set share_token = null, share_expires_at = null where id = p_trip_id;
    return null;
  end if;

  v_token := coalesce(v_trip.share_token,
                      replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''));
  update public.trips
  set share_token = v_token,
      -- Stops working a week after the trip ends.
      share_expires_at = ((v_trip.ends_on + 8)::timestamp at time zone 'UTC')
  where id = p_trip_id;
  return v_token;
end
$$;

-- Read-only itinerary for the share page. Callable without signing in.
-- Shows what companions need at the door, never whose trip it is.
create function public.shared_itinerary(p_token text) returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_trip public.trips;
  v_city public.cities;
begin
  if p_token is null or length(p_token) < 32 then
    return null;
  end if;
  select * into v_trip from public.trips
  where share_token = p_token and share_expires_at > now() and status <> 'cancelled';
  if not found then
    return null;
  end if;
  select * into v_city from public.cities where id = v_trip.city_id;

  perform app.log_audit('trip.share_viewed', v_trip.member_id, 'trip', v_trip.id);

  return jsonb_build_object(
    'city', v_city.name,
    'timezone', v_city.timezone,
    'starts_on', v_trip.starts_on,
    'ends_on', v_trip.ends_on,
    'bookings', coalesce((
      select jsonb_agg(jsonb_build_object(
               'title', b.title,
               'starts_at', b.starts_at,
               'ends_at', b.ends_at,
               'timezone', b.timezone,
               'local_date', (b.starts_at at time zone b.timezone)::date,
               'address', b.address,
               'lat', b.lat,
               'lng', b.lng,
               'dress_code', b.dress_code,
               'name_on_list', b.name_on_list,
               'party_size', b.party_size)
             order by b.starts_at)
      from public.bookings b
      where b.trip_id = v_trip.id and b.status in ('confirmed', 'completed')), '[]')
  );
end
$$;

-- ---------------------------------------------------------------------------
-- Dashboard queue. security_invoker: callers only see requests RLS allows.
-- ---------------------------------------------------------------------------
create view public.request_queue with (security_invoker = true) as
select
  r.id,
  r.title,
  r.type,
  r.status,
  r.is_conversation,
  r.member_id,
  coalesce(mp.preferred_name, mp.full_name) as member_name,
  r.trip_id,
  r.city_id,
  c.name as city_name,
  r.timezone,
  r.assignee_id,
  coalesce(ap.preferred_name, ap.full_name) as assignee_name,
  r.desired_at,
  r.desired_date,
  r.party_size,
  r.created_at,
  r.last_message_at,
  r.first_response_at,
  case
    when r.status = 'new' then r.first_response_due_at
    when r.status in ('in_progress', 'options_sent') then r.resolution_due_at
  end as sla_due_at,
  case
    when r.status = 'new' then now() > r.first_response_due_at
    when r.status in ('in_progress', 'options_sent') then now() > r.resolution_due_at
    else false
  end as sla_breached
from public.requests r
join public.profiles mp on mp.id = r.member_id
left join public.cities c on c.id = r.city_id
left join public.profiles ap on ap.id = r.assignee_id;

-- ---------------------------------------------------------------------------
-- Grants for functions and the view
-- ---------------------------------------------------------------------------
revoke execute on all functions in schema public from public, anon;
grant execute on all functions in schema public to authenticated, service_role;
grant execute on function public.shared_itinerary(text) to anon;
revoke all on public.request_queue from anon;
grant select on public.request_queue to authenticated, service_role;
