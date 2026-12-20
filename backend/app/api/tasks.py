from datetime import datetime, timezone
from uuid import uuid4

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel, Field, field_validator

from app.services.priority_service import calculate_priority

router = APIRouter()
_TASKS: list[dict] = []


def _validate_deadline(value: str | None) -> str | None:
    """Accept ISO-8601 deadlines and reject ambiguous malformed strings."""
    if value is None:
        return None
    value = value.strip()
    if not value:
        raise ValueError("deadline cannot be blank; use null when no deadline is set")
    try:
        datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as exc:
        raise ValueError("deadline must be a valid ISO-8601 date or datetime") from exc
    return value


def _validate_priority(value: str | None) -> str | None:
    """Restrict persisted priority values to the database-supported labels."""
    if value is not None and value not in {"low", "medium", "high"}:
        raise ValueError("priority must be low, medium, or high")
    return value


class TaskCreate(BaseModel):
    title: str = Field(min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=2000)
    deadline: str | None = None
    priority: str = "medium"
    estimated_minutes: int = Field(default=30, ge=1, le=1440)
    category: str = Field(default="general", max_length=80)
    source: str = "manual"
    importance: int = Field(default=50, ge=0, le=100)
    progress: int = Field(default=0, ge=0, le=100)
    dependency_count: int = Field(default=0, ge=0)

    @field_validator("title")
    @classmethod
    def title_must_not_be_blank(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("title cannot be blank")
        return value

    @field_validator("deadline")
    @classmethod
    def deadline_must_be_valid(cls, value: str | None) -> str | None:
        return _validate_deadline(value)

    @field_validator("priority")
    @classmethod
    def priority_must_be_valid(cls, value: str) -> str:
        return _validate_priority(value)


class TaskUpdate(BaseModel):
    title: str | None = Field(default=None, min_length=1, max_length=200)
    description: str | None = Field(default=None, max_length=2000)
    deadline: str | None = None
    priority: str | None = None
    estimated_minutes: int | None = Field(default=None, ge=1, le=1440)
    category: str | None = Field(default=None, max_length=80)
    importance: int | None = Field(default=None, ge=0, le=100)
    progress: int | None = Field(default=None, ge=0, le=100)
    dependency_count: int | None = Field(default=None, ge=0)
    status: str | None = None

    @field_validator("title")
    @classmethod
    def title_must_not_be_blank(cls, value: str | None) -> str | None:
        if value is not None:
            value = value.strip()
            if not value:
                raise ValueError("title cannot be blank")
        return value

    @field_validator("deadline")
    @classmethod
    def deadline_must_be_valid(cls, value: str | None) -> str | None:
        return _validate_deadline(value)

    @field_validator("priority")
    @classmethod
    def priority_must_be_valid(cls, value: str | None) -> str | None:
        return _validate_priority(value)

    @field_validator("status")
    @classmethod
    def status_must_be_valid(cls, value: str | None) -> str | None:
        if value is not None and value not in {"pending", "in_progress", "completed"}:
            raise ValueError("status must be pending, in_progress, or completed")
        return value


def _find_task(task_id: str) -> dict:
    task = next((item for item in _TASKS if item["id"] == task_id), None)
    if task is None:
        raise HTTPException(status_code=404, detail="Task not found")
    return task


def _apply_priority(task: dict) -> None:
    result = calculate_priority(
        deadline=task.get("deadline"),
        importance=task.get("importance", 50),
        estimated_minutes=task.get("estimated_minutes", 30),
        progress=task.get("progress", 0),
        dependency_count=task.get("dependency_count", 0),
    )
    task.update({
        "priority_score": result["score"],
        "priority_label": result["label"],
        "priority_reason": result["reason"],
    })


@router.get("/")
def list_tasks(
    status: str | None = Query(default=None, pattern="^(pending|in_progress|completed)$"),
    priority: str | None = Query(default=None, pattern="^(low|medium|high)$"),
    category: str | None = Query(default=None, min_length=1, max_length=80),
    page: int = Query(default=1, ge=1),
    page_size: int = Query(default=20, ge=1, le=100),
):
    """List tasks with optional filters and bounded page-based pagination."""
    tasks = _TASKS
    if status is not None:
        tasks = [task for task in tasks if task["status"] == status]
    if priority is not None:
        tasks = [task for task in tasks if task["priority_label"] == priority]
    if category is not None:
        normalized_category = category.strip().casefold()
        if not normalized_category:
            raise HTTPException(status_code=422, detail="category cannot be blank")
        tasks = [
            task for task in tasks
            if task.get("category", "").casefold() == normalized_category
        ]

    total = len(tasks)
    start = (page - 1) * page_size
    page_tasks = tasks[start:start + page_size]
    return {
        "tasks": page_tasks,
        "count": len(page_tasks),
        "total": total,
        "page": page,
        "page_size": page_size,
    }


@router.post("/")
def create_task(payload: TaskCreate):
    task = payload.model_dump()
    task.update({
        "id": str(uuid4()),
        "status": "completed" if payload.progress == 100 else "pending",
        "created_at": datetime.now(timezone.utc).isoformat(),
    })
    _apply_priority(task)
    _TASKS.append(task)
    return {"task": task}


@router.get("/{task_id}")
def get_task(task_id: str):
    return {"task": _find_task(task_id)}


@router.patch("/{task_id}")
def update_task(task_id: str, payload: TaskUpdate):
    task = _find_task(task_id)
    changes = payload.model_dump(exclude_unset=True)
    task.update(changes)
    if changes.get("status") == "completed":
        task["progress"] = 100
    elif task.get("progress") == 100:
        task["status"] = "completed"
    elif "progress" in changes and "status" not in changes:
        task["status"] = "in_progress" if task["progress"] > 0 else "pending"
    _apply_priority(task)
    return {"task": task}


@router.delete("/{task_id}")
def delete_task(task_id: str):
    task = _find_task(task_id)
    _TASKS.remove(task)
    return {"deleted": True, "id": task_id}


@router.post("/score")
def score_task(payload: TaskCreate):
    return calculate_priority(
        deadline=payload.deadline,
        importance=payload.importance,
        estimated_minutes=payload.estimated_minutes,
        progress=payload.progress,
        dependency_count=payload.dependency_count,
    )
