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


def create_sample_task():
    response = client.post("/api/tasks/", json={"title": "Finish assignment"})
    assert response.status_code == 200
    return response.json()["task"]


def test_create_and_list_task():
    task = create_sample_task()
    assert task["title"] == "Finish assignment"
    assert task["id"]
    assert task["priority_label"] in {"low", "medium", "high"}
    assert task["status"] == "pending"

    listed = client.get("/api/tasks/")
    assert listed.status_code == 200
    assert listed.json()["tasks"][0]["id"] == task["id"]


def test_task_title_cannot_be_empty_or_whitespace():
    for title in ("", "   "):
        response = client.post("/api/tasks/", json={"title": title})
        assert response.status_code == 422


def test_task_duration_must_be_positive():
    response = client.post(
        "/api/tasks/", json={"title": "Invalid duration", "estimated_minutes": 0}
    )
    assert response.status_code == 422


def test_create_rejects_invalid_deadline():
    response = client.post(
        "/api/tasks/", json={"title": "Invalid deadline", "deadline": "next Friday"}
    )
    assert response.status_code == 422


def test_update_rejects_invalid_deadline():
    task = create_sample_task()
    response = client.patch(
        f"/api/tasks/{task['id']}", json={"deadline": "not-a-date"}
    )
    assert response.status_code == 422


def test_get_update_and_complete_task():
    task = create_sample_task()
    task_id = task["id"]

    fetched = client.get(f"/api/tasks/{task_id}")
    assert fetched.status_code == 200

    updated = client.patch(
        f"/api/tasks/{task_id}",
        json={"title": "Updated assignment", "progress": 100},
    )
    assert updated.status_code == 200
    assert updated.json()["task"]["title"] == "Updated assignment"
    assert updated.json()["task"]["status"] == "completed"
    assert updated.json()["task"]["progress"] == 100


def test_marking_task_completed_sets_progress_to_100():
    task = create_sample_task()
    response = client.patch(
        f"/api/tasks/{task['id']}", json={"status": "completed"}
    )

    assert response.status_code == 200
    assert response.json()["task"]["status"] == "completed"
    assert response.json()["task"]["progress"] == 100


def test_lowering_progress_reopens_completed_task():
    task = create_sample_task()
    client.patch(f"/api/tasks/{task['id']}", json={"progress": 100})

    response = client.patch(f"/api/tasks/{task['id']}", json={"progress": 40})

    assert response.status_code == 200
    assert response.json()["task"]["status"] == "in_progress"
    assert response.json()["task"]["progress"] == 40


def test_update_rejects_invalid_status():
    task = create_sample_task()
    response = client.patch(
        f"/api/tasks/{task['id']}", json={"status": "unknown"}
    )
    assert response.status_code == 422


def test_delete_task_and_return_404_afterwards():
    task = create_sample_task()
    task_id = task["id"]

    deleted = client.delete(f"/api/tasks/{task_id}")
    assert deleted.status_code == 200
    assert deleted.json()["deleted"] is True
    assert client.get(f"/api/tasks/{task_id}").status_code == 404


def test_unknown_task_returns_404():
    assert client.get("/api/tasks/missing").status_code == 404
