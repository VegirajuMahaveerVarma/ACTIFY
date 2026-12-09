from app.services.priority_service import calculate_priority


def test_priority_returns_explainable_result():
    result = calculate_priority(
        deadline=None,
        importance=90,
        estimated_minutes=30,
        progress=0,
        dependency_count=1,
    )

    assert 0 <= result["score"] <= 100
    assert result["label"] in {"low", "medium", "high"}
    assert isinstance(result["reason"], str)
    assert result["reason"]


def test_priority_clamps_out_of_range_values():
    result = calculate_priority(
        deadline="not-a-date",
        importance=500,
        estimated_minutes=0,
        progress=-20,
        dependency_count=-3,
    )

    # importance=100, effort=100, and remaining progress=100
    assert result["score"] == 50
    assert result["label"] == "medium"


def test_approaching_deadline_increases_priority():
    from datetime import datetime, timedelta, timezone

    soon = (datetime.now(timezone.utc) + timedelta(hours=2)).isoformat()
    no_deadline = calculate_priority(
        importance=50, estimated_minutes=30, progress=0, dependency_count=0
    )
    urgent = calculate_priority(
        deadline=soon,
        importance=50,
        estimated_minutes=30,
        progress=0,
        dependency_count=0,
    )

    assert urgent["score"] > no_deadline["score"]
