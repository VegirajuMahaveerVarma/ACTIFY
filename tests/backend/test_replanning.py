from datetime import datetime, timezone

from app.services.replanning_service import replan
from app.services.scheduling_service import schedule_tasks


START = datetime(2026, 12, 29, 9, 0, tzinfo=timezone.utc)


def test_replan_reports_added_removed_and_retained_tasks():
    tasks = [
        {"id": "keep", "title": "Keep", "priority_score": 90, "estimated_minutes": 20},
        {"id": "add", "title": "Add", "priority_score": 70, "estimated_minutes": 20},
    ]

    result = replan(
        tasks,
        start=START,
        available_minutes=60,
        previous_schedule_ids=["keep", "remove"],
    )

    assert [item["id"] for item in result["schedule"]] == ["keep", "add"]
    assert result["changes"] == {
        "added": ["add"],
        "removed": ["remove"],
        "retained": ["keep"],
    }
    assert result["replanned"] is True


def test_scheduler_keeps_task_unscheduled_when_it_would_miss_deadline():
    tasks = [
        {
            "id": "late",
            "title": "Too late",
            "priority_score": 100,
            "estimated_minutes": 45,
            "deadline": "2026-12-29T09:30:00Z",
        },
        {
            "id": "fits",
            "title": "Fits",
            "priority_score": 60,
            "estimated_minutes": 20,
            "deadline": "2026-12-29T10:00:00Z",
        },
    ]

    result = schedule_tasks(tasks, START, 60)

    assert [item["id"] for item in result["schedule"]] == ["fits"]
    assert result["unscheduled_tasks"][0]["id"] == "late"
    assert result["unscheduled_tasks"][0]["schedule_reason"] == "deadline_conflict"
