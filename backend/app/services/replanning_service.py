from datetime import datetime

from app.services.scheduling_service import schedule_tasks


def replan(
    tasks: list[dict],
    *,
    start: datetime,
    available_minutes: int,
    previous_schedule_ids: list[str] | None = None,
) -> dict:
    """Rebuild a schedule and report additions, removals, and retained tasks."""
    result = schedule_tasks(
        tasks=tasks,
        start=start,
        available_minutes=available_minutes,
    )
    new_schedule = result["schedule"]
    new_ids = [str(item["id"]) for item in new_schedule]
    old_ids = [str(item) for item in (previous_schedule_ids or [])]
    new_set, old_set = set(new_ids), set(old_ids)

    changes = {
        "added": [task_id for task_id in new_ids if task_id not in old_set],
        "removed": [task_id for task_id in old_ids if task_id not in new_set],
        "retained": [task_id for task_id in new_ids if task_id in old_set],
    }
    return {
        **result,
        "changes": changes,
        "replanned": bool(previous_schedule_ids),
    }
