from datetime import datetime, timezone

import pytest
from fastapi.testclient import TestClient

from app.api.tasks import _TASKS
from app.main import app
from app.services.scheduling_service import schedule_tasks

client = TestClient(app)


@pytest.fixture(autouse=True)
def clear_tasks():
    _TASKS.clear()
    yield
    _TASKS.clear()


def add_task(title, duration, score, status="pending", deadline=None):
    response = client.post(
        "/api/tasks/",
        json={
            "title": title,
            "estimated_minutes": duration,
            "importance": 50,
            "progress": 100 if status == "completed" else 0,
            "deadline": deadline,
        },
    )
    assert response.status_code == 200
    task = response.json()["task"]
    # The in-memory API store is the scheduler's source of truth.
    _TASKS[-1]["priority_score"] = score
    _TASKS[-1]["status"] = status
    return task


def test_scheduler_orders_by_priority_and_never_overlaps():
    start = datetime(2026, 12, 29, 9, 0, tzinfo=timezone.utc)
    tasks = [
        {"id": "low", "priority_score": 20, "estimated_minutes": 30},
        {"id": "high", "priority_score": 90, "estimated_minutes": 45},
    ]

    result = schedule_tasks(tasks, start, 90)

    assert [item["id"] for item in result["schedule"]] == ["high", "low"]
    assert result["schedule"][0]["start"] == start.isoformat()
    assert result["schedule"][0]["end"] == "2026-12-29T09:45:00+00:00"
    assert result["schedule"][1]["start"] == result["schedule"][0]["end"]


def test_scheduler_returns_tasks_that_do_not_fit_without_truncating():
    tasks = [
        {"id": "long", "priority_score": 100, "estimated_minutes": 90},
        {"id": "short", "priority_score": 50, "estimated_minutes": 20},
    ]
    result = schedule_tasks(
        tasks, datetime(2026, 12, 29, 9, tzinfo=timezone.utc), 30
    )

    assert [item["id"] for item in result["schedule"]] == ["short"]
    assert result["unscheduled_tasks"][0]["id"] == "long"
    assert result["unscheduled_tasks"][0]["schedule_reason"] == "insufficient_time"


def test_scheduler_skips_completed_tasks():
    tasks = [
        {"id": "done", "status": "completed", "estimated_minutes": 15},
        {"id": "open", "status": "pending", "estimated_minutes": 15},
    ]
    result = schedule_tasks(
        tasks, datetime(2026, 12, 29, 9, tzinfo=timezone.utc), 30
    )
    assert [item["id"] for item in result["schedule"]] == ["open"]


def test_scheduler_uses_deadline_to_break_priority_ties():
    tasks = [
        {"id": "later", "priority_score": 50, "estimated_minutes": 10,
         "deadline": "2027-01-02T00:00:00Z"},
        {"id": "sooner", "priority_score": 50, "estimated_minutes": 10,
         "deadline": "2026-12-30T00:00:00Z"},
    ]
    result = schedule_tasks(
        tasks, datetime(2026, 12, 29, 9, tzinfo=timezone.utc), 30
    )
    assert [item["id"] for item in result["schedule"]] == ["sooner", "later"]


def test_scheduler_rejects_naive_start_time():
    with pytest.raises(ValueError, match="timezone-aware"):
        schedule_tasks([], datetime(2026, 12, 29, 9), 30)


def test_generate_schedule_endpoint_returns_next_best_action():
    add_task("Prepare report", 30, 80)
    add_task("Read chapter", 20, 40)

    response = client.post(
        "/api/schedule/generate",
        json={
            "start_at": "2026-12-29T09:00:00+05:30",
            "available_minutes": 60,
        },
    )

    assert response.status_code == 200
    body = response.json()
    assert len(body["schedule"]) == 2
    assert body["next_best_action"]["title"] == "Prepare report"
    assert body["scheduled_minutes"] == 50
    assert body["unscheduled_tasks"] == []


def test_generate_schedule_rejects_timezone_naive_start():
    response = client.post(
        "/api/schedule/generate",
        json={"start_at": "2026-12-29T09:00:00", "available_minutes": 60},
    )
    assert response.status_code == 422


def test_generate_schedule_rejects_invalid_time_budget():
    response = client.post(
        "/api/schedule/generate",
        json={
            "start_at": "2026-12-29T09:00:00Z",
            "available_minutes": 0,
        },
    )
    assert response.status_code == 422
