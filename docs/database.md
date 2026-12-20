# ACTIFY database setup

ACTIFY targets Supabase (PostgreSQL). The SQL in this directory is deliberately split into a baseline schema and versioned migrations.

## Apply the schema

1. Create a Supabase project.
2. Open the project's SQL Editor.
3. Run `database/schema.sql` once to create the initial tables.
4. Run migrations in filename order from `database/migrations/`.
5. Verify that Row Level Security (RLS) is enabled on `profiles`, `tasks`, `schedule_items`, and `activities`.

## Migration 001: user-scoped data

`001_secure_user_data.sql` adds task fields used by the priority engine, timestamps and constraints, foreign keys to Supabase Auth users, indexes, and RLS policies.

The policies use the authenticated user's JWT identity (`auth.uid()`). Schedule rows are additionally checked against ownership of their parent task. The migration grants table access to the `authenticated` role and revokes it from `anon`.

## Important current limitation

This migration is database groundwork only. The current FastAPI task endpoints still use in-memory storage and do not authenticate requests or attach a verified user ID. **Do not connect the API using a Supabase service-role key or expose persistent task routes until authentication and user-scoped authorization are implemented.** A service-role key bypasses RLS and must never be placed in the Flutter app.

The next backend milestone is to verify Supabase access tokens, derive the user ID from the verified token (never from a client-supplied body field), and use a user-scoped repository. Until that work is complete, the existing API remains an in-memory prototype.

## Local secrets

Keep credentials in an untracked `.env` file. Never commit a real Supabase key. Use the publishable/anon key only with authenticated user JWTs and RLS; reserve service-role credentials for trusted administrative jobs that intentionally bypass RLS.
