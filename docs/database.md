# ACTIFY database setup

ACTIFY uses Supabase Auth and PostgreSQL through the PostgREST API.

## Apply the schema

1. Create a Supabase project.
2. Open the project's SQL Editor.
3. Run `database/schema.sql`.
4. Run `database/migrations/001_secure_user_data.sql`.
5. Confirm RLS is enabled for `profiles`, `tasks`, `schedule_items` and `activities`.

The migration adds priority-engine fields and constraints, auth-user foreign keys, indexes, an updated-at trigger and row-level security policies. Users can only access rows whose `user_id` matches their authenticated Supabase identity.

## Backend configuration

Set these server-side environment variables:

- `SUPABASE_URL`: project URL.
- `SUPABASE_ANON_KEY`: anon/publishable key (the backend also accepts the legacy `SUPABASE_KEY` variable).

Do not set a service-role key for normal task traffic. The API verifies incoming bearer tokens through `/auth/v1/user` and sends the user's token to PostgREST. RLS therefore remains active for every data operation.

## Mobile configuration

Pass the same project URL and anon/publishable key through Flutter compile-time defines. The Supabase Flutter SDK manages sign-up, sign-in and session refresh. The API client attaches the current access token to task and schedule requests.

The anon key is a public client key and may be embedded in the app. It is not a substitute for RLS, and must never be confused with the service-role secret.

## Development mode

When the backend has no Supabase URL/key and `ACTIFY_ENV=development`, it uses a local in-memory store. Tasks are not durable in this mode. When deploying, set `ACTIFY_ENV=production`; task routes then refuse access unless Supabase authentication and storage are configured.

## Operational notes

- Apply migrations before enabling Supabase mode.
- Enable email confirmation in Supabase Auth according to the product's registration policy.
- Configure allowed redirect URLs for the mobile app if using email confirmation links.
- Keep credentials out of Git, logs, screenshots and mobile source files.
- Use backups and database retention settings in the Supabase project.
- Test two separate accounts to verify data isolation before inviting users.
