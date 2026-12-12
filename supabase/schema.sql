-- Run in a dedicated Flexi edTech Supabase project, not the Jarvis Tutor project.
create extension if not exists pgcrypto;
create table if not exists public.admin_users(user_id uuid primary key references auth.users(id) on delete cascade,created_at timestamptz not null default now());
alter table public.admin_users enable row level security;
create or replace function public.is_flexi_admin() returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from public.admin_users where user_id=auth.uid()); $$;
revoke all on function public.is_flexi_admin() from public; grant execute on function public.is_flexi_admin() to authenticated;
create table if not exists public.engineering_bookings(id uuid primary key default gen_random_uuid(),created_at timestamptz not null default now(),full_name text not null,email text not null,phone text,service text,preferred_date date,message text,status text not null default 'New' check(status in ('New','Contacted','In Progress','Completed','Rejected')));
create table if not exists public.jarvis_waitlist(id uuid primary key default gen_random_uuid(),created_at timestamptz not null default now(),full_name text not null,email text not null,phone text,interest text,message text,status text not null default 'New' check(status in ('New','Contacted','In Progress','Completed','Rejected')));
create table if not exists public.schooleasy_demo_requests(id uuid primary key default gen_random_uuid(),created_at timestamptz not null default now(),full_name text not null,email text not null,phone text,school_name text,role text,message text,status text not null default 'New' check(status in ('New','Contacted','In Progress','Completed','Rejected')));
create policy "Admins can read admin roster" on public.admin_users for select to authenticated using (public.is_flexi_admin());
do $$ declare t text; begin foreach t in array array['engineering_bookings','jarvis_waitlist','schooleasy_demo_requests'] loop execute format('alter table public.%I enable row level security',t); execute format('create policy "Admins manage enquiries" on public.%I for all to authenticated using (public.is_flexi_admin()) with check (public.is_flexi_admin())',t); end loop; end $$;
grant select,update,delete on public.engineering_bookings,public.jarvis_waitlist,public.schooleasy_demo_requests to authenticated;
-- After creating the Auth user: INSERT INTO public.admin_users(user_id) VALUES ('AUTH-USER-UUID');
