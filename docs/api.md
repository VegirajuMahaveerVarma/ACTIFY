# ACTIFY API

The API is an early MVP. Tasks currently live in process memory and are cleared when the backend restarts. Authentication and persistent storage are not implemented.

## Health

`GET /health`

Returns `{"status": "ok", "service": "actify-api"}`.

## AI task extraction

`POST /api/ai/extract-task`

Request: `{"input": "Complete the DAA assignment by Friday"}`.

Returns an extracted task draft. When Gemini is unavailable or not configured, the backend returns a basic fallback draft. Review extracted details before saving; the fallback does not infer missing commitments.

## Tasks

All task routes use `/api/tasks`.

| Method | Route | Purpose |
|---|---|---|
| GET | `/` | List tasks, with optional filters |
| POST | `/` | Create a task and calculate priority |
| GET | `/{task_id}` | Retrieve one task |
| PATCH | `/{task_id}` | Update supplied task fields |
| DELETE | `/{task_id}` | Delete a task |
| POST | `/score` | Calculate priority without saving |

### List filters

Optional query parameters can be combined:

| Parameter | Accepted values | Behavior |
|---|---|---|
| `status` | `pending`, `in_progress`, `completed` | Match task status |
| `priority` | `low`, `medium`, `high` | Match calculated priority label |
| `category` | Non-empty text, up to 80 characters | Case-insensitive exact category match |

Example: `GET /api/tasks/?status=pending&category=college`

The response includes `tasks` and `count`. Invalid filter values return HTTP 422.

### Create example

```json
{
  "title": "Complete the DAA assignment",
  "description": "Finish and review the assignment",
  "deadline": null,
  "estimated_minutes": 60,
  "importance": 80,
  "progress": 0,
  "dependency_count": 0,
  "category": "college",
  "source": "manual"
}
```

Task creation returns a UUID, status, creation timestamp, priority score (0-100), priority label (low/medium/high), and explanation.

### Update example

```json
{"progress": 100}
```

Updates accept only supplied fields. Progress at 100 automatically marks the task completed. Setting status to `completed` also sets progress to 100. Lowering progress on a completed task reopens it as `in_progress` or `pending`. Valid statuses are `pending`, `in_progress`, and `completed`. Priority is recalculated after an update.

### Validation

- title: non-blank, 1-200 characters
- description: at most 2,000 characters
- deadline: null or a valid ISO-8601 date/datetime
- estimated_minutes: 1-1,440
- importance and progress: 0-100
- dependency_count: non-negative integer

Unknown task IDs return HTTP 404; invalid input returns HTTP 422.

## Schedule

`GET /api/schedule/` currently returns an empty schedule. Scheduling is not yet connected to stored tasks.

## Known limitations / next work

- In-memory task storage is temporary and not suitable for multiple workers.
- Authentication and per-user authorization are not implemented.
- Supabase/PostgreSQL persistence and migrations remain pending.
- Scheduling endpoint integration and mobile task-management screens remain pending.
