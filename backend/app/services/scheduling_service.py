from datetime import datetime, timedelta, timezone


def _deadline_key(task: dict) -> datetime:
    value = task.get("deadline")
    if not value:
        return datetime.max.replace(tzinfo=timezone.utc)
    try:
        deadline = datetime.fromisoformat(str(value).replace("Z", "+00:00"))
        if deadline.tzinfo is None:
            deadline = deadline.replace(tzinfo=timezone.utc)
        return deadline.astimezone(timezone.utc)
    except ValueError:
        return datetime.max.replace(tzinfo=timezone.utc)


def schedule_tasks(
    tasks: list[dict],
    start: datetime,
    available_minutes: int,
) -> dict[str, list[dict]]:
    """Build a deterministic schedule without truncating tasks or missing deadlines."""
    if start.tzinfo is None or start.utcoffset() is None:
        raise ValueError("start must be timezone-aware")
    if available_minutes < 1:
        raise ValueError("available_minutes must be positive")

    eligible = [
        task for task in tasks
        if task.get("status", "pending") != "completed"
    ]
    ordered = sorted(
        eligible,
        key=lambda task: (
            -int(task.get("priority_score", 0)),
            _deadline_key(task),
            str(task.get("created_at", "")),
            str(task.get("id", "")),
        ),
    )

    scheduled: list[dict] = []
    unscheduled: list[dict] = []
    cursor = start
    remaining = available_minutes

    for task in ordered:
        try:
            duration = int(task.get("estimated_minutes", 30))
        except (TypeError, ValueError):
            duration = 0

        if duration < 1:
            unscheduled.append({**task, "schedule_reason": "invalid_duration"})
            continue
        if duration > remaining:
            unscheduled.append({**task, "schedule_reason": "insufficient_time"})
            continue

        end = cursor + timedelta(minutes=duration)
        deadline = task.get("deadline")
        if deadline:
            due = _deadline_key(task)
            if due != datetime.max.replace(tzinfo=timezone.utc) and end > due:
                unscheduled.append({**task, "schedule_reason": "deadline_conflict"})
                continue

        scheduled.append({
            **task,
            "start": cursor.isoformat(),
            "end": end.isoformat(),
        })
        cursor = end
        remaining -= duration

    return {
        "schedule": scheduled,
        "unscheduled_tasks": unscheduled,
    }
