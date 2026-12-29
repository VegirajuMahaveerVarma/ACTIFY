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
    assert listed.json()["count"] == 1
    assert listed.json()["total"] == 1


def test_task_title_cannot_be_empty_or_whitespace():
    for title in ("", "   "):
        assert client.post("/api/tasks/", json={"title": title}).status_code == 422


def test_task_duration_must_be_positive():
    response = client.post(
        "/api/tasks/", json={"title": "Invalid duration", "estimated_minutes": 0}
    )
    assert response.status_code == 422


@pytest.mark.parametrize("priority", ["urgent", "critical", ""])
def test_create_rejects_unsupported_priority(priority):
    response = client.post(
        "/api/tasks/", json={"title": "Invalid priority", "priority": priority}
    )
    assert response.status_code == 422


def test_create_accepts_supported_priority_values():
    for priority in ("low", "medium", "high"):
        response = client.post(
            "/api/tasks/", json={"title": f"{priority} task", "priority": priority}
        )
        assert response.status_code == 200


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
    assert client.get(f"/api/tasks/{task_id}").status_code == 200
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
    response = client.patch(f"/api/tasks/{task['id']}", json={"status": "completed"})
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
    response = client.patch(f"/api/tasks/{task['id']}", json={"status": "unknown"})
    assert response.status_code == 422


@pytest.mark.parametrize("priority", ["urgent", "critical", ""])
def test_update_rejects_unsupported_priority(priority):
    task = create_sample_task()
    response = client.patch(
        f"/api/tasks/{task['id']}", json={"priority": priority}
    )
    assert response.status_code == 422


def test_update_accepts_supported_priority_values():
    task = create_sample_task()
    for priority in ("low", "medium", "high"):
        response = client.patch(
            f"/api/tasks/{task['id']}", json={"priority": priority}
        )
        assert response.status_code == 200


def test_delete_task_and_return_404_afterwards():
    task = create_sample_task()
    task_id = task["id"]
    deleted = client.delete(f"/api/tasks/{task_id}")
    assert deleted.status_code == 200
    assert deleted.json()["deleted"] is True
    assert client.get(f"/api/tasks/{task_id}").status_code == 404


def test_unknown_task_returns_404():
    assert client.get("/api/tasks/missing").status_code == 404


def test_list_tasks_can_filter_by_status():
    pending = create_sample_task()
    completed = client.post(
        "/api/tasks/", json={"title": "Completed task", "progress": 100}
    ).json()["task"]
    response = client.get("/api/tasks/", params={"status": "completed"})
    assert response.status_code == 200
    assert [task["id"] for task in response.json()["tasks"]] == [completed["id"]]
    assert pending["id"] not in [task["id"] for task in response.json()["tasks"]]
    assert response.json()["count"] == 1


def test_list_tasks_can_filter_by_calculated_priority():
    high = client.post(
        "/api/tasks/",
        json={
            "title": "Urgent task",
            "deadline": "2020-01-01T00:00:00Z",
            "importance": 100,
        },
    ).json()["task"]
    client.post(
        "/api/tasks/",
        json={"title": "Low priority task", "importance": 0, "progress": 100},
    )
    response = client.get("/api/tasks/", params={"priority": "high"})
    assert response.status_code == 200
    assert all(task["priority_label"] == "high" for task in response.json()["tasks"])
    assert high["id"] in [task["id"] for task in response.json()["tasks"]]


def test_list_tasks_can_filter_by_category_case_insensitively():
    client.post("/api/tasks/", json={"title": "College task", "category": "College"})
    client.post("/api/tasks/", json={"title": "Personal task", "category": "personal"})
    response = client.get("/api/tasks/", params={"category": "COLLEGE"})
    assert response.status_code == 200
    assert [task["title"] for task in response.json()["tasks"]] == ["College task"]


def test_list_task_filters_can_be_combined():
    client.post("/api/tasks/", json={"title": "College pending", "category": "college"})
    client.post("/api/tasks/", json={"title": "Personal pending", "category": "personal"})
    client.post(
        "/api/tasks/",
        json={"title": "College completed", "category": "college", "progress": 100},
    )
    response = client.get(
        "/api/tasks/", params={"status": "pending", "category": "college"}
    )
    assert response.status_code == 200
    assert [task["title"] for task in response.json()["tasks"]] == ["College pending"]


@pytest.mark.parametrize(
    "params",
    [{"status": "done"}, {"priority": "urgent"}, {"category": ""}],
)
def test_list_tasks_rejects_invalid_filters(params):
    response = client.get("/api/tasks/", params=params)
    assert response.status_code == 422


def test_list_tasks_supports_pagination():
    for title in ("Task one", "Task two", "Task three"):
        response = client.post("/api/tasks/", json={"title": title})
        assert response.status_code == 200

    first_page = client.get("/api/tasks/", params={"page": 1, "page_size": 2})
    second_page = client.get("/api/tasks/", params={"page": 2, "page_size": 2})

    assert first_page.status_code == 200
    assert second_page.status_code == 200
    assert [task["title"] for task in first_page.json()["tasks"]] == [
        "Task one", "Task two"
    ]
    assert [task["title"] for task in second_page.json()["tasks"]] == ["Task three"]
    assert first_page.json()["count"] == 2
    assert first_page.json()["total"] == 3
    assert second_page.json()["total"] == 3
    assert second_page.json()["page"] == 2


@pytest.mark.parametrize(
    "params",
    [{"page": 0}, {"page_size": 0}, {"page_size": 101}],
)
def test_list_tasks_rejects_invalid_pagination(params):
    assert client.get("/api/tasks/", params=params).status_code == 422
