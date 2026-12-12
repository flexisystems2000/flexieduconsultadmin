-- Flexi edTech SYSTEMS shared backend schema.
-- Run once in the dedicated Flexi Supabase project. Do not run in Jarvis Tutor's separate project.

create extension if not exists pgcrypto;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to authenticated, service_role;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now()
);

create or replace function private.is_flexi_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.admin_users where user_id = (select auth.uid())); $$;
revoke all on function private.is_flexi_admin() from public, anon;
grant execute on function private.is_flexi_admin() to authenticated;

create table if not exists public.engineering_bookings (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  full_name text not null, email text not null, phone text, service text, timeline text,
  preferred_date date, organization text, budget_range text, message text,
  source text not null default 'corporate_website',
  status text not null default 'New' check (status in ('New','Contacted','In Progress','Completed','Rejected'))
);
create table if not exists public.jarvis_waitlist (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  full_name text not null, email text, phone text, interest text, platform text, message text,
  source text not null default 'corporate_website',
  status text not null default 'New' check (status in ('New','Contacted','In Progress','Completed','Rejected')),
  constraint jarvis_waitlist_contact_required check (nullif(trim(coalesce(email,'')), '') is not null or nullif(trim(coalesce(phone,'')), '') is not null)
);
create table if not exists public.schooleasy_demo_requests (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  full_name text not null, email text, phone text, school_name text not null, role text, message text,
  source text not null default 'corporate_website',
  status text not null default 'New' check (status in ('New','Contacted','In Progress','Completed','Rejected')),
  constraint schooleasy_demo_contact_required check (nullif(trim(coalesce(email,'')), '') is not null or nullif(trim(coalesce(phone,'')), '') is not null)
);
create table if not exists public.contact_messages (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  full_name text not null, email text, phone text, subject text, message text not null,
  source text not null default 'corporate_website',
  status text not null default 'New' check (status in ('New','Contacted','In Progress','Completed','Rejected')),
  constraint contact_message_contact_required check (nullif(trim(coalesce(email,'')), '') is not null or nullif(trim(coalesce(phone,'')), '') is not null)
);
create table if not exists public.newsletter_subscribers (
  id uuid primary key default gen_random_uuid(), created_at timestamptz not null default now(),
  email text not null unique, full_name text, source text not null default 'corporate_website',
  is_active boolean not null default true
);
create table if not exists public.system_audit_logs (
  id bigint generated always as identity primary key, created_at timestamptz not null default now(),
  actor_user_id uuid references auth.users(id) on delete set null, action text not null,
  resource_type text, resource_id text, details jsonb not null default '{}'::jsonb
);

create index if not exists engineering_bookings_created_at_idx on public.engineering_bookings(created_at desc);
create index if not exists engineering_bookings_status_idx on public.engineering_bookings(status);
create index if not exists jarvis_waitlist_created_at_idx on public.jarvis_waitlist(created_at desc);
create index if not exists jarvis_waitlist_status_idx on public.jarvis_waitlist(status);
create index if not exists schooleasy_demo_created_at_idx on public.schooleasy_demo_requests(created_at desc);
create index if not exists schooleasy_demo_status_idx on public.schooleasy_demo_requests(status);
create index if not exists contact_messages_created_at_idx on public.contact_messages(created_at desc);
create index if not exists contact_messages_status_idx on public.contact_messages(status);
create index if not exists system_audit_logs_actor_user_id_idx on public.system_audit_logs(actor_user_id);

alter table public.admin_users enable row level security;
alter table public.engineering_bookings enable row level security;
alter table public.jarvis_waitlist enable row level security;
alter table public.schooleasy_demo_requests enable row level security;
alter table public.contact_messages enable row level security;
alter table public.newsletter_subscribers enable row level security;
alter table public.system_audit_logs enable row level security;

drop policy if exists "Admins can read admin roster" on public.admin_users;
create policy "Admins can read admin roster" on public.admin_users for select to authenticated using (private.is_flexi_admin());

do $$
declare t text;
begin
  foreach t in array array['engineering_bookings','jarvis_waitlist','schooleasy_demo_requests','contact_messages','newsletter_subscribers','system_audit_logs'] loop
    execute format('drop policy if exists "Admins manage records" on public.%I', t);
    execute format('create policy "Admins manage records" on public.%I for all to authenticated using (private.is_flexi_admin()) with check (private.is_flexi_admin())', t);
  end loop;
end $$;

revoke all on public.admin_users, public.engineering_bookings, public.jarvis_waitlist,
  public.schooleasy_demo_requests, public.contact_messages, public.newsletter_subscribers,
  public.system_audit_logs from anon, authenticated;
grant select on public.admin_users to authenticated;
grant select, update, delete on public.engineering_bookings, public.jarvis_waitlist,
  public.schooleasy_demo_requests, public.contact_messages, public.newsletter_subscribers,
  public.system_audit_logs to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant all on public.admin_users, public.engineering_bookings, public.jarvis_waitlist,
  public.schooleasy_demo_requests, public.contact_messages, public.newsletter_subscribers,
  public.system_audit_logs to service_role;

-- Public submissions are rate-limited by hashed IP address. Raw IPs are not stored.
create table if not exists private.public_submission_limits (
  ip_hash text not null, window_start timestamptz not null,
  request_count integer not null default 0, primary key (ip_hash, window_start)
);
revoke all on private.public_submission_limits from public, anon, authenticated;
grant all on private.public_submission_limits to service_role;

create or replace function private.consume_submission_rate_limit(p_ip_hash text)
returns boolean language plpgsql security definer set search_path = ''
as $$
declare v_window timestamptz := date_trunc('minute', now()); v_count integer;
begin
  insert into private.public_submission_limits(ip_hash, window_start, request_count) values (p_ip_hash, v_window, 1)
  on conflict (ip_hash, window_start)
  do update set request_count = private.public_submission_limits.request_count + 1
  returning request_count into v_count;
  delete from private.public_submission_limits where window_start < now() - interval '10 minutes';
  return v_count <= 10;
end;
$$;
revoke all on function private.consume_submission_rate_limit(text) from public, anon, authenticated;
grant execute on function private.consume_submission_rate_limit(text) to service_role;

create or replace function public.consume_submission_rate_limit(p_ip_hash text)
returns boolean language sql security definer set search_path = ''
as $$ select private.consume_submission_rate_limit(p_ip_hash); $$;
revoke all on function public.consume_submission_rate_limit(text) from public, anon, authenticated;
grant execute on function public.consume_submission_rate_limit(text) to service_role;

-- After creating the first admin in Authentication, insert their Auth UUID:
-- insert into public.admin_users(user_id, display_name) values ('AUTH-USER-UUID', 'Administrator');
