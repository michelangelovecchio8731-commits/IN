-- Member taste, the "never book me" list, saved venues and private staff notes.

-- Weighted tags. "Stated" comes from onboarding and Profile edits; "learned" comes
-- from ratings. Kept apart so editing a profile never erases what ratings taught us.
create table public.member_taste (
  member_id uuid not null references public.members (profile_id) on delete cascade,
  tag_id uuid not null references public.tags (id) on delete cascade,
  stated_weight real not null default 0 check (stated_weight between -1 and 1),
  learned_weight real not null default 0 check (learned_weight between -1 and 1),
  updated_at timestamptz not null default now(),
  primary key (member_id, tag_id)
);
create trigger member_taste_touch before update on public.member_taste
  for each row execute function app.touch_updated_at();

-- Members may edit what they told us, never what we learned.
create function app.member_taste_guard() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if not app.is_privileged() then
    if tg_op = 'INSERT' then
      new.learned_weight := 0;
    else
      new.learned_weight := old.learned_weight;
    end if;
  end if;
  return new;
end
$$;
create trigger member_taste_guard before insert or update on public.member_taste
  for each row execute function app.member_taste_guard();

-- Raw onboarding answers; question keys are defined in packages/core.
create table public.member_taste_answers (
  member_id uuid not null references public.members (profile_id) on delete cascade,
  question_key text not null check (question_key ~ '^[a-z_]+$'),
  option_keys text[] not null default '{}',
  free_text text,
  answered_at timestamptz not null default now(),
  primary key (member_id, question_key)
);

-- "Never book me": a specific venue, a kind of place (tag), or a free-text note
-- the concierge must respect ("nothing owned by the X group").
create table public.member_exclusions (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  venue_id uuid references public.venues (id) on delete cascade,
  tag_id uuid references public.tags (id) on delete cascade,
  note text,
  created_at timestamptz not null default now(),
  check (venue_id is not null or tag_id is not null or nullif(btrim(note), '') is not null)
);
create index member_exclusions_member_idx on public.member_exclusions (member_id);

create table public.saved_venues (
  member_id uuid not null references public.members (profile_id) on delete cascade,
  venue_id uuid not null references public.venues (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (member_id, venue_id)
);

-- Private notes by staff. Never visible to members; staff read them only through
-- functions that write an audit row (see get_member_360 / get_member_brief).
create table public.member_notes (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references public.members (profile_id) on delete cascade,
  author_id uuid references public.staff (profile_id) on delete set null,
  body text not null check (length(btrim(body)) between 1 and 4000),
  pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index member_notes_member_idx on public.member_notes (member_id, pinned desc, created_at desc);
create trigger member_notes_touch before update on public.member_notes
  for each row execute function app.touch_updated_at();
