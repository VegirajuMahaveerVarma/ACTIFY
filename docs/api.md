# ACTIFY API

Base URL for local development: `http://127.0.0.1:8000`. Interactive OpenAPI documentation is available at `/docs`.

## Authentication and storage modes

When the backend has both `SUPABASE_URL` and `SUPABASE_ANON_KEY`, every task and schedule route requires:

```
Authorization: Bearer <Supabase access token>
```

The backend validates the token through Supabase Auth and scopes PostgREST reads/writes to the returned user ID. RLS policies provide an additional data-isolation boundary.

Without Supabase credentials, development mode uses in-memory storage for local evaluation. Data is lost when the backend restarts. Set `ACTIFY_ENV=production` to prevent task access without Supabase configuration.

## Health

- `GET /health` — service health check.

## AI extraction

- `POST /api/ai/extract-task`

Request:

```json
{"input": "Finish the machine learning assignment by Friday"}
```

Returns a structured, editable task draft. Input must contain 1–5,000 characters. Gemini is used when `GEMINI_API_KEY` is configured; otherwise a safe fallback draft is returned. The fallback does not invent a deadline.

## Tasks

All routes use `/api/tasks`.

| Method | Route | Purpose |
| --- | --- | --- |
| GET | `/` | List tasks with filters and pagination |
| POST | `/` | Create a task and calculate priority |
| GET | `/{task_id}` | Retrieve one task belonging to the authenticated user |
| PATCH | `/{task_id}` | Update task fields and recalculate priority |
| DELETE | `/{task_id}` | Delete a task belonging to the authenticated user |
| POST | `/score` | Calculate priority without saving |

Supported list query parameters: `status` (pending/in_progress/completed), `priority` (low/medium/high), `category` (case-insensitive exact match), `page` (>=1), and `page_size` (1–100). The response includes `tasks`, page `count`, filtered `total`, `page` and `page_size`.

Task fields include title, description, deadline, estimated duration, category, source, importance, progress, dependency count and status. Priority score/label/reason are calculated by the backend.

## Planning

- `POST /api/schedule/generate` — build a schedule for unfinished tasks.
- `POST /api/schedule/replan` — rebuild a plan and compare it with the previous scheduled task IDs.
- `GET /api/schedule/next-action?available_minutes=60` — return the next task that fits the requested time window.
- `GET /api/schedule/` — endpoint discovery message; use the POST routes to generate a plan.

Schedule request:

```json
{
  "start_at": "2026-12-29T09:00:00Z",
  "available_minutes": 180
}
```

`start_at` must include a timezone. `available_minutes` must be between 1 and 1,440. The response contains scheduled tasks with start/end timestamps, unscheduled tasks with reasons (`insufficient_time`, `deadline_conflict`, `invalid_duration`), the Next Best Action, available minutes and scheduled minutes.

Replan request adds:

```json
{"previous_schedule_ids": ["task-uuid-1", "task-uuid-2"]}
```

The response includes `changes.added`, `changes.removed` and `changes.retained`.

## Error behavior

- HTTP 422: invalid request fields or parameters.
- HTTP 401: missing, invalid or expired bearer token when Supabase mode is enabled.
- HTTP 404: task does not exist or does not belong to the authenticated user.
- HTTP 502/503: persistence or authentication provider unavailable.
