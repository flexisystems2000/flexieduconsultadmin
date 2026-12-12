# Flexi edTech SYSTEMS Admin PWA

Responsive installable PWA for Engineering bookings, Jarvis waitlist and SchoolEasy demo requests. Includes sign-in, enquiry overview, search/filter, detail view, status updates and CSV export.

## Setup required before live use
1. Create a dedicated Supabase project for Flexi edTech SYSTEMS (separate from Jarvis Tutor).
2. Run supabase/schema.sql in Supabase SQL Editor.
3. Create an administrator in Supabase Authentication using email/password.
4. Add that Auth user's UUID to public.admin_users: INSERT INTO public.admin_users(user_id) VALUES ('AUTH-USER-UUID');
5. Put the Project URL and anon/publishable key in config.js. Never put a service_role key in browser code.
6. Deploy this repository to an HTTPS host.

The public website forms are not connected yet. They must be wired to these tables, preferably through a Cloudflare Worker that validates and writes submissions. Until that is done, the dashboard will not show submissions. No fake sample leads are used.

## Install
Desktop: Chrome/Edge Install option. Android: Chrome Install/Add to Home Screen. iPhone/iPad: Safari Share → Add to Home Screen.
