-- Reply templates, push notifications, audit log.

create table public.reply_templates (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  -- Placeholders: {{first_name}}, {{venue}}, {{time}}, {{date}}, {{party_size}}.
  body text not null check (length(body) <= 4000),
  request_type public.request_type,
  city_id uuid references public.cities (id) on delete cascade,
  -- null = shared with the whole team.
  owner_id uuid references public.staff (profile_id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger reply_templates_touch before update on public.reply_templates
  for each row execute function app.touch_updated_at();

create table public.push_tokens (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  token text not null unique,
  app_version text,
  last_seen_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index push_tokens_profile_idx on public.push_tokens (profile_id);

create table public.notification_prefs (
  profile_id uuid primary key references public.profiles (id) on delete cascade,
  messages boolean not null default true,
  options boolean not null default true,
  confirmations boolean not null default true,
  reminders boolean not null default true,
  -- Off by default: the lock screen says "A message from Camille", not what it says.
  show_previews boolean not null default false,
  updated_at timestamptz not null default now()
);
create trigger notification_prefs_touch before update on public.notification_prefs
  for each row execute function app.touch_updated_at();

-- One row per notification sent, so a reminder can never go out twice.
create table public.notification_log (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  kind public.notification_kind not null,
  ref_id uuid not null,
  variant text not null default '',
  status text not null default 'sent',
  error text,
  sent_at timestamptz not null default now(),
  unique (profile_id, kind, ref_id, variant)
);

-- Append-only. Written only by SECURITY DEFINER functions; read only by admins.
-- member_id deliberately has no foreign key: entries outlive deleted accounts.
create table public.audit_log (
  id bigint generated always as identity primary key,
  actor_id uuid,
  actor_roles text[] not null default '{}',
  action text not null check (action ~ '^[a-z_]+(\.[a-z_]+)+$'),
  member_id uuid,
  entity text,
  entity_id uuid,
  metadata jsonb not null default '{}' check (jsonb_typeof(metadata) = 'object'),
  created_at timestamptz not null default now()
);
create index audit_log_member_idx on public.audit_log (member_id, created_at desc);
create index audit_log_actor_idx on public.audit_log (actor_id, created_at desc);

create function app.audit_log_immutable() returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'The audit log is append-only' using errcode = '42501';
end
$$;
create trigger audit_log_immutable before update or delete on public.audit_log
  for each row execute function app.audit_log_immutable();
