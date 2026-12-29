from fastapi.testclient import TestClient

from app.api.tasks import _TASKS
from app.main import app

client = TestClient(app)


def setup_function():
    _TASKS.clear()


def teardown_function():
    _TASKS.clear()


def test_next_action_endpoint_returns_highest_priority_feasible_task():
    client.post(
        "/api/tasks/",
        json={"title": "Short task", "estimated_minutes": 20, "importance": 90},
    )
    client.post(
        "/api/tasks/",
        json={"title": "Long task", "estimated_minutes": 180, "importance": 80},
    )

    response = client.get("/api/schedule/next-action?available_minutes=30")

    assert response.status_code == 200
    assert response.json()["next_best_action"]["title"] == "Short task"


def test_replan_endpoint_returns_schedule_changes():
    first = client.post(
        "/api/tasks/",
        json={"title": "First task", "estimated_minutes": 20, "importance": 90},
    ).json()["task"]
    second = client.post(
        "/api/tasks/",
        json={"title": "Second task", "estimated_minutes": 20, "importance": 80},
    ).json()["task"]

    response = client.post(
        "/api/schedule/replan",
        json={
            "start_at": "2026-12-29T09:00:00Z",
            "available_minutes": 60,
            "previous_schedule_ids": [first["id"], "removed-task"],
        },
    )

    assert response.status_code == 200
    assert response.json()["changes"]["retained"] == [first["id"]]
    assert response.json()["changes"]["added"] == [second["id"]]
    assert response.json()["changes"]["removed"] == ["removed-task"]
