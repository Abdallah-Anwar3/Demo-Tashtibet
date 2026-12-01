# Demo environment

A separate Supabase project + a separate Vercel project, with fake accounts and fake data. Nothing here touches production.

## 1. Supabase (the **Demo** project)

1. Copy its **Reference ID** (Project Settings → General).
2. `node scripts/bundle-migrations.mjs --ref <REF>` → creates `demo/01-all-migrations.sql`.
3. SQL Editor: run `demo/01-all-migrations.sql`, then `demo/02-demo-seed.sql`. The second one creates the fake accounts and data, and schedules a reset at the start of every hour (`0 * * * *`).
   Already ran the older nightly version? Run `demo/03-hourly-reset.sql` once instead of re-running the seed.
4. Edge functions: deploy `admin-users`, `send-weekly-report` and `send-push` (with `--no-verify-jwt`, or set `verify_jwt = false` for them in `supabase/config.toml`). `send-push` powers all push notifications, including the admin test button in Settings; `send-weekly-report` sends the Thursday report. The demo locks still apply: `admin-users` refuses to act while the `demo_marker` table exists, and the demo UI does not allow creating, editing or deleting accounts.
5. Auth → URL Configuration: set Site URL to the demo's Vercel address.
6. Set the VAPID secrets (`VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT`) — push notifications work in the demo. Generate one pair with `npx web-push generate-vapid-keys` and use the same public key in Vercel (see below). Also set `RESEND_API_KEY`, `MAIL_FROM` and `APP_URL` if the weekly report should actually send (`MAIL_FROM` must be from a Resend-verified domain, otherwise mail only reaches the account owner).

## 2. Vercel

Environment variables: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY` (from the Demo project), `VITE_VAPID_PUBLIC_KEY` (the same public key registered in Supabase — without it the enable-push button stays hidden) and `VITE_DEMO=1`. Then deploy.
`VITE_DEMO=1` shows the "demo" banner and the quick-login buttons on the sign-in page, and switches these off:

- changing a password (key button, "forgot password" link and the `/reset-password` page);
- the Team page's add / edit / suspend / delete buttons (viewing the team and disbursing custody still work).
  Never set `VITE_DEMO=1` on a real client's deployment.

These locks live in the browser. Someone who calls the Supabase API directly with the public anon key could still change a demo password; the hourly reset undoes it within the hour.

## 3. Accounts (password for all: `Demo@2026!`)

| Role            | Email                          |
| --------------- | ------------------------------ |
| System admin    | admin@demo.test                |
| Project manager | manager@demo.test              |
| Site engineer   | eng1@demo.test, eng2@demo.test |
| Client          | client@demo.test               |

## 4. Notes

- Every hour (on the hour) all demo users are deleted and re-created, so anyone signed in at that moment is signed out and sees the seed data again. Tell prospects to expect this.
- `demo_reset()` deletes all users and data, then re-seeds. It refuses to run unless the `demo_marker` table exists, which only the demo seed creates. Never run `02-demo-seed.sql` on a real project.
- Photos uploaded by visitors stay in Storage after a reset; clear the buckets from the dashboard now and then.
- Keep-alive: the workflow in `.github/workflows/demo-keepalive.yml` pings the API daily. Add the repository secrets `DEMO_SUPABASE_URL` and `DEMO_SUPABASE_ANON_KEY`.
