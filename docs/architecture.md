# ACTIFY Architecture

## Product workflow

CAPTURE → UNDERSTAND → REVIEW → PRIORITIZE → PLAN → ACT → ADAPT

The first release should deliver a reliable text-first vertical slice. Other capture modes should reuse the same review and task-management path after their integrations are implemented.

## Current components

- **Flutter mobile app:** mobile UI, dashboard, capture interface and task presentation.
- **FastAPI:** REST API boundary with health, AI extraction, task list/create/score and placeholder schedule routes.
- **Gemini integration:** structured task extraction when configured, with a basic fallback response.
- **Priority service:** deterministic score, priority label and explanation from deadline, importance, effort, progress and dependency count.
- **Scheduling helper:** simple sequential scheduling utility; not yet connected to the schedule endpoint.
- **In-memory task store:** temporary process-local storage. Data is lost when the backend restarts.
- **Supabase/PostgreSQL:** planned persistence and user data isolation; not yet wired into task routes.

## Current text-first data flow

1. User submits text to `POST /api/ai/extract-task`.
2. Backend returns a structured task draft (Gemini or fallback).
3. Mobile should display the draft for review and editing before saving.
4. Approved task data is submitted to `POST /api/tasks/`.
5. Task API validates input, calculates explainable priority and stores the task in memory.
6. Dashboard can retrieve current process tasks from `GET /api/tasks/`.

**Important:** Steps 3, 4 and 6 are the intended mobile integration flow; the current capture screen is still a UI scaffold. Do not describe the complete end-to-end workflow as shipped yet.

## Planned architecture evolution

- Add task update, completion and delete operations with clear API contracts.
- Replace in-memory storage with a repository/data-access layer backed by PostgreSQL.
- Add authentication and enforce user ownership at every data access boundary.
- Connect the scheduling helper to a validated schedule request/response contract.
- Add image, document and voice extraction as input adapters that produce the same reviewable task draft.
- Add integration tests across mobile, API, persistence and AI fallback behavior.

## Design constraints

- AI extraction creates drafts; only explicit user confirmation may create tasks.
- Never invent deadlines, durations or commitments.
- Keep priority explanations visible and deterministic.
- Treat provider keys as server-side secrets.
- Clearly represent missing network/AI functionality instead of showing false success.
