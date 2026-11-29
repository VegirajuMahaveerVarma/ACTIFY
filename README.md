# ACTIFY — Focus Into Action

ACTIFY is a mobile-first productivity app intended to turn notes, screenshots, documents, and voice inputs into reviewed tasks, then help users prioritize and decide what to do next.

**Current development stage:** early MVP / foundation. The default `main` branch contains a Flutter UI shell, a FastAPI backend, a Gemini extraction service with a local fallback, an initial task API, a placeholder schedule API, and a PostgreSQL-oriented schema. Several visible UI elements are still static, and task data is not yet persisted.

> This README distinguishes what is present in `main` from work that is still pending. A dependency in a package file or a table in a schema does not mean the feature is implemented.

## Product workflow

1. Capture text or an input source.
2. Extract a task draft and its context.
3. Let the user review and correct the draft.
4. Save the task.
5. Calculate an explainable priority.
6. Recommend the next best action and schedule.
7. Track progress and re-plan as tasks change.

## Current implementation status

Statuses below describe the code inspected on the default `main` branch. They are not inferred from the product vision.

| Area | Current status | What is actually present |
| --- | --- | --- |
| Flutter application shell | Implemented | App entry point, Material app, dark theme, home screen and capture screen. |
| Home dashboard | Partial / demo data | Displays three hard-coded sample tasks; checkboxes update local widget state only. |
| Capture screen | UI only | Text, voice, image and document options are displayed, but the tiles do not yet perform capture actions. |
| Flutter-to-backend HTTP client | Partial | An API client method calls the task-extraction endpoint; confirm it is wired into the current capture UI before treating the flow as usable. |
| FastAPI application and health check | Implemented | API app registers AI, task and schedule routers; `GET /health` returns service status. |
| Gemini task extraction | Partial | Gemini SDK integration exists; without a key or on an exception, the service returns a basic fallback draft. |
| Task API | Partial / currently needs repair | In-memory task list and create/list/score endpoints exist. There is no durable storage. The task endpoint and priority-service function currently have mismatched argument signatures and need to be reconciled. |
| Priority calculation | Partial | A deterministic scoring function exists, but its current inputs do not match the task API call. |
| Scheduling / Next Best Action | Not implemented | The current schedule endpoint returns an empty schedule and `null` next action. |
| Database schema | Initial schema only | SQL defines profiles, tasks, schedule items and activities; runtime database integration and migrations are not complete. |
| Supabase integration | Not implemented end-to-end | Client/dependency and example environment variables exist, but tasks are not persisted through Supabase. |
| Authentication and user isolation | Not implemented | No verified sign-in flow or enforced per-user authorization in the inspected main-branch API. |
| OCR, image import and document parsing | Not implemented | UI/dependencies indicate direction only; no verified processing pipeline. |
| Voice capture and transcription | Not implemented | A package is declared, but the current capture screen is presentation-only. |
| Automated tests and CI | Configured, verification pending | A GitHub Actions workflow is present for backend tests and Flutter analyze/tests. Passing status must be checked from Actions; it has not been verified here. |

## Repository layout

```text
ACTIFY/
├── mobile/                 # Flutter application
│   ├── lib/
│   │   ├── app/            # App setup and theme
│   │   ├── screens/        # Home and capture screens
│   │   └── services/       # Backend API client
│   └── pubspec.yaml
├── backend/                # FastAPI service
│   ├── app/
│   │   ├── api/            # AI, task and schedule endpoints
│   │   ├── core/            # Configuration
│   │   └── services/       # Gemini and priority logic
│   ├── requirements.txt
│   └── .env.example
├── database/
│   └── schema.sql
├── tests/
│   ├── backend/
│   └── ai/
└── .github/workflows/
    └── ci.yml
```

## Prioritized work remaining

### P0 — Make the existing MVP reliable

- [ ] **Repair task creation and priority scoring.** Align the arguments and return type between the task API and priority service; add validation for deadline, effort, progress, and dependencies.
- [ ] **Add task lifecycle endpoints.** Implement update, complete/reopen, and delete operations; define stable task IDs and clear error responses.
- [ ] **Connect the Flutter app to the backend.** Configure the API base URL per environment and connect text capture, extraction, review, task creation, and task listing.
- [ ] **Replace hard-coded home-screen tasks.** Load actual tasks from the API and show loading, empty, error, and retry states.
- [ ] **Add backend and Flutter tests.** Cover extraction fallback, task CRUD, priority edge cases, API errors, and the key mobile flow.
- [ ] **Run and fix CI.** Confirm both backend and Flutter jobs pass on a clean checkout.

### P1 — Complete the core action-intelligence loop

- [ ] **Task review and correction.** Show AI-extracted title, description, deadline, estimate, category, confidence and source; require user confirmation before saving.
- [ ] **Scheduling engine.** Implement time-window and duration constraints, conflict handling, and a real Next Best Action response.
- [ ] **Explainable priority model.** Document score inputs, weights, normalization and tie-breaking; test deterministic results.
- [ ] **Persist tasks in Supabase/PostgreSQL.** Add migrations, repository/data-access layer, timestamps and ownership constraints.
- [ ] **Authentication and authorization.** Add sign-in, protected API routes, user-scoped queries and row-level security.
- [ ] **Configuration and API hardening.** Validate environment settings, request limits, input sizes, timeouts and safe error handling.

### P2 — Expand capture sources

- [ ] **Text capture UX.** Add an editable text input, submit action, extraction progress and result review.
- [ ] **Image and screenshot import.** Implement picker/camera integration, file validation and image upload.
- [ ] **OCR pipeline.** Extract text from supported images and PDFs, preserve page/source references, and flag low-confidence results.
- [ ] **Voice capture.** Implement recording, transcription, permissions and failure states.
- [ ] **Duplicate detection.** Detect likely duplicate tasks across text, image, document and voice sources.
- [ ] **Document support.** Add supported file types, size limits and multi-page processing.

### P3 — Product completeness

- [ ] Reminders, recurring tasks, subtasks and dependencies.
- [ ] Projects, tags, search and filters.
- [ ] Offline task access and robust synchronization/conflict handling.
- [ ] Calendar integration.
- [ ] Progress summaries and workload insights.
- [ ] Data export and account/data deletion.
- [ ] Accessibility, responsive layouts and performance testing.
- [ ] Deployment, database migration, backup and recovery guides.

## Suggested implementation sequence

1. Fix the task/priority contract and add backend tests.
2. Finish task CRUD and verify the API through its interactive docs.
3. Wire the Flutter text-capture flow to extraction and task creation.
4. Replace demo dashboard data with API-backed tasks.
5. Implement real scheduling and Next Best Action.
6. Add Supabase persistence, then authentication and row-level security.
7. Add image/document OCR, then voice capture.
8. Expand the product with reminders, calendar, offline sync and analytics.

Do not start OCR, voice, or calendar work before the text-to-task-to-priority-to-next-action loop is reliable.

## Technology stack

| Layer | Technology | Role |
| --- | --- | --- |
| Mobile | Flutter, Dart | Android/mobile interface |
| State management | Provider (dependency declared) | Shared application state; verify usage as implementation grows |
| Backend | Python, FastAPI, Pydantic | HTTP API and request validation |
| AI | Google Gen AI SDK / Gemini | Convert unstructured text into task drafts |
| Database target | Supabase / PostgreSQL | Planned persistent user and task data |
| Input packages | HTTP, image picker, speech-to-text | Client networking and planned capture integrations |
| Testing | pytest, Flutter test, flutter analyze | Automated verification |
| CI | GitHub Actions | Backend and Flutter checks |

## Local development

### Prerequisites

- Git
- Python 3.11 recommended for the configured CI environment
- Flutter SDK (stable channel) and Dart
- A Gemini API key for live Gemini extraction
- Supabase project credentials only when database integration is implemented

### Backend

From the repository root:

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload
```

The API should be available at:

- Health: http://127.0.0.1:8000/health
- Swagger UI: http://127.0.0.1:8000/docs

Add your Gemini key to `backend/.env` to enable the live extraction path. Without it, the current service returns a fallback draft.

### Mobile

In a separate terminal, from the repository root:

```powershell
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

Configure the app's backend URL for the target device. Android emulators commonly reach the host machine through `10.0.2.2`; a physical device needs a reachable LAN address.

### Backend tests

From the repository root:

```powershell
python -m pip install -r backend/requirements.txt pytest
python -m pytest tests/backend tests/ai
```

Run the same checks locally before opening or merging a pull request. The CI workflow is the source of truth for automated check results.

## Pull requests and pending work

Open pull requests are separate from the default branch until merged. Review their current status and checks before treating their changes as part of `main`:

- [PR #1 — MVP dashboard, capture flow and backend task scoring](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/1)
- [PR #2 — ACTIFY visual theme](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/2)
- [PR #3 — Action-intelligence MVP loop](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/3)

Update this section when pull requests are merged or closed. Do not mark roadmap items complete solely because a PR description says they are implemented; verify the merged code and tests.

## Product and safety principles

- Keep AI output as a reviewable draft; users remain in control of saved tasks.
- Never invent deadlines or task details that were not provided.
- Make priority recommendations explainable and deterministic.
- Keep credentials out of source control and logs.
- Enforce user-level access before storing or returning personal task data.
- Provide clear fallbacks when AI or external services are unavailable.

## Project

**Built by Quantum Coders**

ACTIFY — Capture less chaos. Create more momentum.
