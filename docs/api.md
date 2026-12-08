# ACTIFY API

The API is an early MVP. Task records currently live in process memory and are cleared when the backend restarts. Authentication and persistent storage are not implemented.

## Health

`GET /health`

Returns:

```json
{"status": "ok", "service": "actify-api"}
```

## AI task extraction

`POST /api/ai/extract-task`

Request:

```json
{"input": "Complete the DAA assignment by Friday"}
```

Returns an extracted task draft. When Gemini is unavailable or not configured, the backend returns a basic fallback draft. The fallback does not claim to understand deadlines or infer missing details.

## Tasks

### List tasks

`GET /api/tasks/`

Returns `{"tasks": [...]}`.

### Create task

`POST /api/tasks/`

Example request:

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

The response contains the created task, a generated UUID, pending status, and an explainable priority result. The current implementation stores the task in an in-memory list.

Validation:
- title: 1-200 characters
- description: at most 2,000 characters
- estimated_minutes: 1-1,440
- importance and progress: 0-100
- dependency_count: non-negative integer

### Score a task

`POST /api/tasks/score`

Accepts the same task fields and returns `score` (0-100), `label` (low/medium/high), and a human-readable `reason`. The score is deterministic for the same inputs except that deadline urgency depends on the current time.

## Schedule

`GET /api/schedule/`

Currently returns an empty schedule and no next-best action. The scheduling helper is not yet connected to this endpoint.

## Not implemented yet

Task update/delete/status endpoints, persistence, authentication, per-user authorization, and a complete scheduling API remain future work.
