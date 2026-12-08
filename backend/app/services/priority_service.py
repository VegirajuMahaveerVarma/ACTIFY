from datetime import datetime, timezone


def calculate_priority(
    *,
    deadline: str | None = None,
    importance: int = 50,
    estimated_minutes: int = 30,
    progress: int = 0,
    dependency_count: int = 0,
) -> dict[str, int | str]:
    """Return a deterministic and explainable priority result.

    Inputs use human-friendly units: importance/progress are 0-100,
    estimated_minutes is a positive duration, and dependency_count is
    a non-negative number of blocked tasks.
    """
    importance = max(0, min(100, int(importance)))
    progress = max(0, min(100, int(progress)))
    estimated_minutes = max(1, int(estimated_minutes))
    dependency_count = max(0, int(dependency_count))

    urgency = 0
    if deadline:
        try:
            due = datetime.fromisoformat(deadline.replace("Z", "+00:00"))
            if due.tzinfo is None:
                due = due.replace(tzinfo=timezone.utc)
            hours_left = (due - datetime.now(timezone.utc)).total_seconds() / 3600
            if hours_left <= 0:
                urgency = 100
            elif hours_left <= 24:
                urgency = 90
            elif hours_left <= 72:
                urgency = 70
            elif hours_left <= 168:
                urgency = 50
            else:
                urgency = 25
        except (TypeError, ValueError):
            urgency = 0

    effort = min(100, round(100 / estimated_minutes * 30))
    dependency = min(100, dependency_count * 20)
    score = round(
        urgency * 0.40
        + importance * 0.30
        + effort * 0.10
        + dependency * 0.10
        + (100 - progress) * 0.10
    )
    score = max(0, min(100, score))

    if score >= 70:
        label = "high"
    elif score >= 40:
        label = "medium"
    else:
        label = "low"

    reasons = []
    if urgency >= 70:
        reasons.append("deadline is approaching or overdue")
    if importance >= 70:
        reasons.append("importance is high")
    if dependency_count:
        reasons.append(f"{dependency_count} task(s) depend on this")
    if progress:
        reasons.append(f"{progress}% already completed")
    reason = "; ".join(reasons) if reasons else "based on the task details provided"

    return {"score": score, "label": label, "reason": reason}
