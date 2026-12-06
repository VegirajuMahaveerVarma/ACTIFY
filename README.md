# ACTIFY

**Turn scattered inputs into clear next actions.**

ACTIFY is a mobile-first action-intelligence app designed to help people capture tasks from everyday inputs, understand what needs attention, and decide what to do next.

> **Current stage:** Early MVP / foundation. This repository contains a Flutter mobile app, a FastAPI backend, an initial Gemini-powered task extraction service with a fallback, and early task-priority and scheduling code. The complete capture-to-action workflow is still under development.

## Product direction

ACTIFY aims to move beyond being another to-do list. Its core workflow is:

`CAPTURE → UNDERSTAND → REVIEW → PRIORITIZE → PLAN → ACT → ADAPT`

1. **Capture** — collect tasks from text first, then voice, images and documents.
2. **Understand** — extract structured task details from unstructured input.
3. **Review** — let the user correct and approve AI-generated suggestions.
4. **Prioritize** — explain why a task deserves attention.
5. **Plan** — create a realistic schedule and suggest the next best action.
6. **Act** — help users make progress and track task status.
7. **Adapt** — update the plan when priorities, availability or deadlines change.

The user stays in control: AI suggestions are drafts, not actions taken without approval.

## Development status

This table describes the implementation currently present on the default `main` branch. It is not a list of intended features.

| Component | Current status | Notes |
| --- | --- | --- |
| Flutter application foundation | Implemented | App entry point, theme, screens, models and reusable widgets exist. |
| Home dashboard | Partial | Uses sample tasks; completion changes are local UI state. |
| Capture screen | UI scaffold | Text, voice, image and document options are displayed but are not all connected to processing. |
| Mobile API integration | Partial | An extraction request helper exists but is not yet wired through the complete capture experience. |
| Camera and speech helpers | Scaffold | Helpers exist; there is no complete capture-to-task pipeline yet. |
| FastAPI application | Implemented | Routers and health endpoint are registered. |
| AI task extraction | Partial | Gemini extraction is available when configured; a basic fallback handles unavailable keys or extraction errors. |
| Task API | Partial | Create/list use in-memory storage; service contracts and CRUD behavior need work. |
| Priority service | Partial | An initial scoring function exists but is not correctly integrated with the task API. |
| Scheduling and next action | Partial | A basic scheduling helper exists; the schedule endpoint does not yet expose a complete planning flow. |
| Replanning | Placeholder | Current behavior does not resolve schedule conflicts. |
| Database | Schema / placeholder | PostgreSQL-oriented schema and Supabase scaffolding exist; persistence is not integrated. |
| Authentication | Not implemented | No complete sign-in or user-scoped authorization flow. |
| OCR and document parsing | Not implemented | No connected image/PDF extraction pipeline. |
| Automated tests | Minimal | Basic checks exist; broader behavior and integration coverage are required. |
| CI | Configured | GitHub Actions includes backend and Flutter checks; verify actual run results in Actions. |

## Development roadmap

The roadmap is ordered by dependencies. Finish and verify each milestone before expanding the product surface. Checkboxes represent planned work and should only be marked complete after implementation and validation.

### Milestone 0 — Stabilize the foundation

**Goal:** Make the existing backend predictable and testable.

- [ ] Inspect and document the current API contracts and data models.
- [ ] Fix the task-creation / priority-service contract mismatch.
- [ ] Define a consistent task schema, validation rules, stable IDs and timestamps.
- [ ] Add backend tests for task creation, listing, validation and priority edge cases.
- [ ] Improve error handling and configuration validation.
- [ ] Run backend tests and Flutter analysis/tests from a clean checkout.
- [ ] Fix all failures in the existing CI workflow.

**Exit criteria:** Core backend tests pass; task and priority services agree on inputs and outputs; CI is green on the default branch.

### Milestone 1 — Deliver the first end-to-end text workflow

**Goal:** A user can enter text and turn it into a saved, reviewable task.

- [ ] Implement the text capture submission flow in Flutter.
- [ ] Connect the screen to the FastAPI extraction endpoint.
- [ ] Show loading, success, empty and error states.
- [ ] Present extracted task fields as an editable draft.
- [ ] Require user confirmation before saving.
- [ ] Implement task create, list, update, complete/reopen and delete endpoints.
- [ ] Replace dashboard demo data with API-backed tasks.
- [ ] Add integration tests for capture → extraction → review → save → dashboard.

**Exit criteria:** A user can create a task from text, review and edit the result, save it, see it on the dashboard and change its status after restarting the app only once persistence is introduced in Milestone 3. Until then, document the in-memory limitation.

### Milestone 2 — Make prioritization and planning useful

**Goal:** ACTIFY can explain what matters next and build a usable plan.

- [ ] Define priority inputs such as urgency, importance, deadline, estimated effort and user preference.
- [ ] Normalize inputs and document the scoring logic and weights.
- [ ] Return a score, priority level and human-readable explanation.
- [ ] Add deterministic tie-breaking and tests for boundary cases.
- [ ] Connect priority calculation to task APIs and dashboard UI.
- [ ] Connect scheduling to the schedule API.
- [ ] Add availability, duration and deadline constraints.
- [ ] Return a concrete Next Best Action with a brief explanation.
- [ ] Implement replanning when task status or availability changes.
- [ ] Test conflicts, overdue tasks, missing estimates and unschedulable tasks.

**Exit criteria:** Priority and schedule results are deterministic, explainable, tested and visible through the app; replanning changes the schedule when relevant inputs change.

### Milestone 3 — Add persistence and secure user accounts

**Goal:** Store user data reliably and isolate it between accounts.

- [ ] Choose and document the database integration approach (Supabase / PostgreSQL).
- [ ] Create versioned database migrations and a data-access layer.
- [ ] Replace in-memory task storage with persistent storage.
- [ ] Add authentication and protected API routes.
- [ ] Enforce user ownership on every task and schedule query.
- [ ] Configure database row-level security where applicable.
- [ ] Add authorization and data-isolation tests.
- [ ] Document environment variables, local setup, migrations and backup expectations.

**Exit criteria:** Tasks survive restarts; unauthenticated access is rejected; users cannot read or modify another user's data; migrations can be applied reproducibly.

### Milestone 4 — Expand capture beyond text

**Goal:** Support additional input types without creating separate task workflows.

- [ ] Add image selection and upload with file validation and size limits.
- [ ] Integrate OCR for supported image formats.
- [ ] Add PDF/document text extraction with page-level error handling.
- [ ] Add voice capture and speech-to-text.
- [ ] Route extracted text from every source through the same review-and-confirm experience.
- [ ] Preserve source metadata where useful.
- [ ] Handle low-confidence extraction and ask the user to correct uncertain fields.
- [ ] Add duplicate detection and tests for malformed or unsupported files.

**Exit criteria:** Text, image, document and voice inputs all produce editable drafts through a shared workflow, with clear failures and no silent task creation.

### Milestone 5 — Improve everyday productivity

**Goal:** Make the core experience dependable for regular use.

- [ ] Add reminders and recurring tasks.
- [ ] Add subtasks and task dependencies.
- [ ] Add projects, labels, search and filters.
- [ ] Add offline access and a documented synchronization/conflict strategy.
- [ ] Explore calendar integration.
- [ ] Add progress summaries and workload insights.
- [ ] Add data export and account/data deletion.
- [ ] Improve accessibility, responsive layouts and performance.
- [ ] Document deployment, observability, backups and recovery.

**Exit criteria:** Core workflows are usable and accessible, data can be exported/deleted, and operational setup is documented.

## Immediate next steps

Work on these in order; avoid starting OCR, voice or calendar work before the first vertical slice is reliable.

1. **Audit contracts:** inspect task schemas, API routes and service function signatures.
2. **Repair task creation:** align priority inputs/outputs and cover the path with tests.
3. **Complete task CRUD:** establish stable task IDs and predictable API responses.
4. **Connect text capture:** wire the mobile screen to extraction and show an editable draft.
5. **Add confirmation and persistence boundary:** save only after user approval; keep the current in-memory limitation visible until database work is done.
6. **Connect the dashboard:** replace sample data with tasks from the API.
7. **Verify continuously:** run tests, static analysis and CI after each meaningful change.

## Product principles

- **User confirmation first:** generated tasks remain drafts until approved.
- **No invented details:** do not fabricate deadlines, durations or commitments.
- **Explainable intelligence:** show why a priority or next action was suggested.
- **Graceful degradation:** the app should communicate when AI or network services are unavailable.
- **Privacy by design:** protect credentials and user data; enforce authorization at the backend.
- **One workflow, many inputs:** different capture sources should converge on the same review and task-management flow.
- **Build in verified increments:** do not label placeholders or planned work as shipped functionality.

## Repository structure

```text
ACTIFY/
├── .github/workflows/       # CI workflows
├── ai/
│   ├── prompts/
│   └── schemas/
├── backend/
│   ├── app/
│   │   ├── api/             # AI, task and schedule endpoints
│   │   ├── core/            # Configuration and security
│   │   ├── database/        # Database integration
│   │   └── services/        # Extraction, priority and planning
│   ├── README.md
│   └── requirements.txt
├── database/
│   └── schema.sql
├── docs/                    # Architecture, API and demo docs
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

## Technology stack

| Layer | Technology | Purpose |
| --- | --- | --- |
| Mobile | Flutter, Dart | Cross-platform mobile application |
| State management | Provider | Declared mobile state-management dependency |
| Backend | Python, FastAPI, Pydantic | REST API and request/response validation |
| AI | Google Gen AI SDK, Gemini | Structured task extraction |
| Database target | Supabase, PostgreSQL | Planned persistent storage |
| Networking | Dart `http` | Mobile-to-backend requests |
| Capture packages | `image_picker`, `speech_to_text` | Planned image and voice capture integrations |
| Testing | pytest, Flutter test, flutter analyze | Backend and mobile validation |
| CI | GitHub Actions | Automated checks |

## Run locally

### Prerequisites

- Git
- Python 3.11 (the current CI workflow uses Python 3.11)
- Flutter SDK on the stable channel
- Gemini API key for live Gemini extraction (the fallback can run without it)

Database credentials are not required for the current in-memory implementation.

### Backend

From the repository root, in PowerShell:

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
Copy-Item .env.example .env
uvicorn app.main:app --reload
```

- Health check: http://127.0.0.1:8000/health
- Swagger UI: http://127.0.0.1:8000/docs

Add your Gemini key to `backend/.env` for live extraction. Never commit real credentials.

### Mobile

In a separate terminal:

```powershell
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

Configure the backend base URL for your target device. Android emulators commonly use `10.0.2.2` to reach the host machine; a physical device needs a reachable LAN address.

### Backend tests

From the repository root:

```powershell
python -m pip install -r backend/requirements.txt pytest
python -m pytest tests/backend tests/ai
```

Run relevant checks before opening or merging a pull request.

## Contributing

Contributions should be small, testable and aligned with the current milestone.

1. Check the roadmap and existing issues before starting work.
2. Open or comment on an issue for substantial changes.
3. Keep pull requests focused and include tests for behavior changes.
4. Update documentation when API contracts, setup steps or product behavior change.
5. Do not commit API keys, credentials, generated build files or local environment folders.

## Project

**Built by Quantum Coders**

*ACTIFY — Capture less chaos. Create more momentum.*
