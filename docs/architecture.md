# ACTIFY Architecture

## Product workflow

`CAPTURE → UNDERSTAND → REVIEW → PRIORITIZE → PLAN → ACT → ADAPT`

ACTIFY combines AI-based task extraction with deterministic application logic. AI proposes a task draft; the user reviews it before the backend saves it. Priority scoring, scheduling and replanning are computed by explainable Python services rather than delegated to an opaque LLM response.

## Components

- **Flutter mobile:** dashboard, text/voice capture, task completion/deletion, schedule view and optional Supabase sign-in.
- **FastAPI:** typed request validation, task CRUD, task extraction, scheduling and replanning endpoints.
- **Gemini service:** extracts a single task from untrusted text, normalizes model output and falls back to a conservative draft when the provider is unavailable.
- **Priority service:** deterministic score and explanation from urgency, importance, effort, dependency count and progress.
- **Scheduling service:** orders eligible tasks, honors the available-time budget, never truncates task durations and avoids placing a task past its deadline.
- **Replanning service:** rebuilds the schedule and reports newly added, removed and retained task IDs.
- **Supabase Auth + PostgREST:** optional verified authentication and user-scoped persistent tasks.
- **Local development store:** process-local memory when Supabase is not configured; data is lost on backend restart.

## Request flows

### Task capture

1. The mobile client submits text to `POST /api/ai/extract-task`.
2. Gemini or the fallback returns a structured task draft.
3. The user edits and confirms the task in the mobile review dialog.
4. The client sends the approved details to `POST /api/tasks/`.
5. The API validates the task, computes priority and stores it in memory or Supabase.
6. The dashboard refreshes from `GET /api/tasks/`.

### Authenticated persistence

When both `SUPABASE_URL` and `SUPABASE_ANON_KEY` are configured on the backend, task routes require a bearer token. The backend validates the token through Supabase Auth, derives the user ID from the verified response, and sends the same user token to PostgREST. It never accepts a client-supplied owner ID. Database Row Level Security is a second isolation boundary.

When Supabase is not configured, development mode uses a local in-memory store. Production mode refuses task-route access without Supabase configuration.

### Planning and adaptation

1. The app sends a timezone-aware start time and an available-minute budget to `POST /api/schedule/generate`.
2. The scheduler sorts unfinished tasks by priority score, then deadline and stable tie-breakers.
3. Tasks are scheduled at their full estimated duration. Items that do not fit or would finish after their deadline are returned with a reason.
4. The first scheduled item becomes the Next Best Action.
5. When a schedule is rebuilt, `POST /api/schedule/replan` compares task IDs with the previous plan and reports changes.

## Current boundaries

- The scheduling model uses one continuous time window. Calendar events, breaks, multi-window availability and actual dependency graphs are not yet modeled.
- Priority is explainable and deterministic, not personalized from historical user behaviour.
- Voice uses device speech recognition and converts the result into the same text-capture flow.
- Image OCR, PDF/document parsing, calendar sync, push reminders and offline synchronization are outside this MVP.
- Production deployment still requires a configured Supabase project, Gemini key (optional), hosting and platform build/signing setup.

## Security principles

- Never expose Gemini or Supabase secrets in the mobile bundle.
- Never put a Supabase service-role key in the app or normal backend task flow.
- Validate bearer tokens with Supabase Auth and derive ownership from the verified token.
- Keep RLS enabled and restrict each query to the authenticated user.
- Treat natural-language content and model output as untrusted input.
- Keep task creation behind explicit user confirmation.
