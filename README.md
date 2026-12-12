# Flexi edTech SYSTEMS Admin PWA

Installable admin workspace for the Flexi edTech SYSTEMS ecosystem.

## Connected backend

- Supabase project: `jswswggcfgvvjrcgtmuo`
- API URL: `https://jswswggcfgvvjrcgtmuo.supabase.co`
- Public intake endpoint: `/functions/v1/public-submit`
- Database schema: `supabase/schema.sql`

The dashboard uses the public publishable key in `config.js`. Never place a Supabase service-role/secret key in browser code.

## Current modules

- Engineering service bookings
- Jarvis AI waitlist
- SchoolEasy demo requests
- General contact messages
- Admin sign-in, enquiry search/filter, details, status updates and CSV export

Newsletter subscribers have a database table and intake endpoint, ready for a website signup form to be connected.

## First administrator

1. Create an administrator with email/password in Supabase Authentication.
2. Copy that user's Auth UUID.
3. Run this in the Supabase SQL Editor, replacing the UUID and display name:

```sql
insert into public.admin_users(user_id, display_name)
values ('AUTH-USER-UUID', 'Administrator');
```

Only approved Auth users can enter the dashboard. Public website visitors submit through the Edge Function; they do not receive direct table write access.

## Live deployment

Admin dashboard: https://flexi-edtech-admin.vercel.app

Vercel project: `flexi-edtech-admin` (production branch: `main`). New pushes to the linked GitHub repository deploy automatically. Open the dashboard URL and sign in with the approved administrator account.

## Install

- Desktop/Android: use the browser's Install option.
- iPhone/iPad: Safari → Share → Add to Home Screen.

## Security notes

- All public tables have Row Level Security enabled.
- Anonymous direct database access is revoked.
- Public form requests are validated and rate-limited (10 submissions per IP per minute).
- The Edge Function uses the server-side Supabase service key; it is never included in this repository.
