# ACTIFY Backend

FastAPI backend for task extraction, explainable prioritization, scheduling and adaptive replanning.

## Local development

From this directory:

```bash
python -m venv .venv
# Windows PowerShell
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload
```

The backend listens on `http://127.0.0.1:8000`. Open `/docs` for the interactive API.

With no Supabase credentials, development uses process-local memory. Data is lost when the server restarts. Add `GEMINI_API_KEY` to enable Gemini extraction; without it the API returns a conservative fallback draft.

## Persistent mode

1. Create a Supabase project.
2. Run `database/schema.sql` and then `database/migrations/001_secure_user_data.sql` in the Supabase SQL editor.
3. Set `SUPABASE_URL` and `SUPABASE_ANON_KEY` in the backend environment.
4. Build the Flutter app with the same Supabase URL and anon key.

When Supabase is configured, the API verifies each bearer token against Supabase Auth and uses that token for user-scoped PostgREST requests. Row Level Security remains enabled as a second authorization boundary. Never use a service-role key for normal API traffic.

See [database setup](../docs/database.md) and [API reference](../docs/api.md) for details.
