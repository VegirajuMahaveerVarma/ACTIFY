# ACTIFY

ACTIFY is a mobile-first action-intelligence app designed to turn unstructured inputs into clear, reviewable tasks and help users decide what to do next.

**Development stage:** early MVP / foundation. The default `main` branch contains a Flutter application shell, a FastAPI backend, Gemini-based task extraction with a local fallback, an in-memory task API, initial priority and scheduling service code, and a PostgreSQL-oriented schema. The end-to-end capture-to-action workflow is not complete yet.

> This README describes what is present in the current `main` branch. A declared dependency, placeholder class, UI tile, or planned architecture component is not treated as a completed feature.

## Product goal

ACTIFY follows this intended workflow:

`CAPTURE → UNDERSTAND → REVIEW → PRIORITIZE → PLAN → ACT → ADAPT`

1. Capture an idea, reminder, or task.
2. Extract structured task details from the input.
3. Let the user review and correct the AI-generated draft.
4. Save the confirmed task.
5. Calculate an explainable priority.
6. Build a schedule and recommend the next best action.
7. Track progress and re-plan when things change.

## Implementation status

Statuses below are based on the code in the default `main` branch.

| Area | Status | Current implementation |
| --- | --- | --- |
| Flutter app foundation | Implemented | App entry point, Material app, theme, home screen, capture screen, task/schedule models and reusable widgets. |
| Home dashboard | Partial / demo data | Shows three hard-coded sample tasks. Completion toggles update local widget state only; tasks are not loaded from the backend. |
| Capture experience | UI only | Text, voice, image and document choices are displayed. The capture tiles do not yet submit or process user input. |
| Flutter API client | Partial | An HTTP method calls `POST /api/ai/extract-task`, but it is not connected to the current capture screen. |
| Camera helper | Scaffold only | An `image_picker` camera helper exists, but the UI does not invoke it and there is no upload/OCR pipeline. |
| Voice helper | Scaffold only | A speech-to-text helper exists, but it is not wired into the capture flow or task extraction. |
| FastAPI app and health endpoint | Implemented | AI, task and schedule routers are registered; `GET /health` returns service status. |
| Gemini task extraction | Partial | Uses the Google Gen AI SDK when a key is configured. Missing keys or extraction/JSON errors fall back to a basic text-derived task draft. |
| Task API | Partial / needs repair | Create and list endpoints use an in-memory list. The task creation call does not match the current priority-service function signature/return contract. |
| Priority calculation | Partial / currently disconnected | A deterministic scoring function exists, but its inputs and integer return type do not match the task API's current call and expected dictionary fields. |
| Scheduling | Partial / not exposed end-to-end | A basic sequential scheduling helper exists. The current schedule API endpoint still returns an empty schedule and `null` next action. |
| Replanning | Placeholder | A replanning function exists, but it currently returns the existing schedule without resolving conflicts. |
| Database | Schema and placeholders | SQL schema and Supabase package/client placeholders exist. Runtime persistence, migrations and repository/data-access integration are not complete. |
| Authentication and authorization | Not implemented | Security validation is a placeholder; there is no verified sign-in flow or user-scoped API access. |
| OCR and document parsing | Not implemented | No verified image/PDF text extraction pipeline is connected. |
| Tests and CI | Configured; coverage is minimal | GitHub Actions defines backend pytest and Flutter analyze/test jobs. Current tests are basic contract checks; passing CI status must be verified in Actions. |

## Repository structure

```text
ACTIFY/
├── .github/workflows/ci.yml
├── ai/
│   ├── prompts/
│   └── schemas/
├── backend/
│   ├── app/
│   │   ├── api/             # AI, task and schedule endpoints
│   │   ├── core/            # Configuration and security placeholder
│   │   ├── database/        # Supabase adapter placeholder
│   │   └── services/        # Gemini, priority, scheduling and replanning
│   ├── README.md
│   └── requirements.txt
├── database/
│   └── schema.sql
├── docs/
│   ├── api.md
│   ├── architecture.md
│   └── demo.md
├── mobile/
│   ├── lib/
│   │   ├── app/
│   │   ├── core/
│   │   ├── models/
│   │   ├── screens/
│   │   ├── services/
│   │   └── widgets/
│   ├── assets/
│   └── pubspec.yaml
└── tests/
    ├── ai/
    └── backend/
```

## Pending work

### P0 — Make the existing MVP reliable

- [ ] Fix the task/priority service contract: agree on score inputs, output shape and return type, then update the API and tests together.
- [ ] Add task validation and stable IDs; implement update, complete/reopen and delete endpoints.
- [ ] Connect the Flutter app to the backend with environment-specific API base URLs.
- [ ] Build the first usable text-capture flow: enter text, submit for extraction, show the draft and handle loading/errors.
- [ ] Add a review-and-confirm screen before saving extracted tasks.
- [ ] Replace hard-coded dashboard tasks with API-backed task data and loading, empty, error and retry states.
- [ ] Expand tests beyond the current minimal contract checks; cover extraction fallback, task CRUD, priority edge cases and the mobile flow.
- [ ] Run the GitHub Actions jobs and fix failures on a clean checkout.

### P1 — Complete the action-intelligence loop

- [ ] Implement a real priority model with documented inputs, normalization, weights, explanations and deterministic tie-breaking.
- [ ] Connect the scheduling helper to the schedule API and return a real Next Best Action.
- [ ] Add time-window, duration and conflict constraints to scheduling.
- [ ] Implement meaningful replanning when tasks or availability change.
- [ ] Integrate Supabase/PostgreSQL persistence with migrations and a data-access layer.
- [ ] Add authentication, protected API routes, user-scoped queries and row-level security.
- [ ] Add configuration validation, request limits, timeouts and safe error handling.

### P2 — Expand capture sources

- [ ] Wire camera/image selection into the capture experience.
- [ ] Add OCR for supported images and PDFs, retaining source references and handling low-confidence results.
- [ ] Wire voice recording/transcription into the same reviewable task workflow.
- [ ] Add document import, file validation, size limits and multi-page processing.
- [ ] Add duplicate detection across text, image, document and voice inputs.

### P3 — Product completeness

- [ ] Reminders, recurring tasks, subtasks and dependencies.
- [ ] Projects, tags, search and filters.
- [ ] Offline task access and synchronization/conflict handling.
- [ ] Calendar integration.
- [ ] Progress summaries and workload insights.
- [ ] Data export and account/data deletion.
- [ ] Accessibility, responsive layouts and performance testing.
- [ ] Deployment, database migration, backup and recovery documentation.

## Recommended implementation order

1. Repair the task/priority contract and add meaningful backend tests.
2. Complete task CRUD and verify the API through Swagger UI.
3. Implement the text capture → extraction → review → save flow.
4. Replace dashboard demo data with API-backed tasks.
5. Connect priority, scheduling and Next Best Action end-to-end.
6. Add database persistence, authentication and user-level access controls.
7. Integrate image/document OCR and then voice capture.
8. Expand into reminders, calendar, offline sync and analytics.

Keep the first vertical slice reliable before expanding to OCR, voice or calendar features.

## Technology stack

| Layer | Technology | Role / status |
| --- | --- | --- |
| Mobile | Flutter, Dart | Mobile application |
| State management | Provider | Dependency declared; broader state-management flow is not yet established |
| Backend | Python, FastAPI, Pydantic | REST API and request validation |
| AI | Google Gen AI SDK, Gemini | Structured task extraction from text |
| Database target | Supabase, PostgreSQL | Planned persistent storage; integration is placeholder-level |
| Mobile networking | `http` | Backend HTTP client |
| Capture packages | `image_picker`, `speech_to_text` | Helper scaffolds exist; capture flow is not wired |
| Testing | pytest, Flutter test, flutter analyze | Automated checks |
| CI | GitHub Actions | Backend and Flutter workflows |

## Local development

### Prerequisites

- Git
- Python 3.11 (the CI workflow uses Python 3.11)
- Flutter SDK on the stable channel and its bundled Dart SDK
- A Gemini API key for live Gemini extraction (the fallback works without one)

Supabase credentials are not required for the current placeholder implementation.

### Backend setup

From the repository root, in PowerShell:

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload
```

The API is available at:

- Health check: http://127.0.0.1:8000/health
- Swagger UI: http://127.0.0.1:8000/docs

Add your Gemini API key to `backend/.env` for live extraction. Without a configured key, the extraction service returns a fallback draft. Never commit real credentials.

### Mobile setup

In a separate terminal, from the repository root:

```powershell
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

Configure the backend base URL for the target device. Android emulators commonly use `10.0.2.2` to reach the host machine; a physical device needs a reachable LAN address.

### Backend tests

From the repository root:

```powershell
python -m pip install -r backend/requirements.txt pytest
python -m pytest tests/backend tests/ai
```

Run the same checks locally before opening or merging a pull request. GitHub Actions is configured to run these backend checks and the Flutter analyze/test jobs.

## Pull request status

Checked against GitHub on 5 December 2026. Open pull requests are not part of the default `main` branch until merged.

### Open

- [PR #1 — Improve ACTIFY MVP dashboard, capture flow, and backend task scoring](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/1)
- [PR #2 — Add a subtle hacker-inspired ACTIFY theme](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/2)
- [PR #3 — Build ACTIFY action-intelligence MVP loop](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/3)

### Merged

- [PR #4 — Add description for Offline Intelligence System](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/4)
- [PR #5 — Fix punctuation in project description](https://github.com/VegirajuMahaveerVarma/ACTIFY/pull/5)

Review PR changes and CI checks before treating proposed work as implemented in `main`.

## Product principles

- AI output should remain a reviewable draft; users decide what gets saved.
- Never invent deadlines or task details that the user did not provide.
- Make priority recommendations explainable and deterministic.
- Keep credentials out of source control and logs.
- Enforce user-level access before storing or returning personal task data.
- Provide clear fallbacks when AI or external services are unavailable.

## Project

**Built by Quantum Coders**

ACTIFY — Capture less chaos. Create more momentum.
