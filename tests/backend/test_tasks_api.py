import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.api.tasks import _TASKS

client = TestClient(app)


@pytest.fixture(autouse=True)
def clear_tasks():
    _TASKS.clear()
    yield
    _TASKS.clear()


def test_create_and_list_task():
    response = client.post(
        "/api/tasks/",
        json={"title": "Finish assignment", "importance": 80},
    )

    assert response.status_code == 200
    task = response.json()["task"]
    assert task["title"] == "Finish assignment"
    assert task["id"]
    assert task["priority_label"] in {"low", "medium", "high"}
    assert task["status"] == "pending"

    listed = client.get("/api/tasks/")
    assert listed.status_code == 200
    assert listed.json()["tasks"][0]["id"] == task["id"]


def test_task_title_cannot_be_empty():
    response = client.post("/api/tasks/", json={"title": "   "})
    assert response.status_code == 422


def test_task_duration_must_be_positive():
    response = client.post(
        "/api/tasks/",
        json={"title": "Invalid duration", "estimated_minutes": 0},
    )
    assert response.status_code == 422
