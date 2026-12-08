from uuid import uuid4

from fastapi import APIRouter
from pydantic import BaseModel, Field

from app.services.priority_service import calculate_priority

router = APIRouter()
_TASKS: list[dict] = []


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


@router.get("/")
def list_tasks():
    return {"tasks": _TASKS}


@router.post("/")
def create_task(payload: TaskCreate):
    priority = calculate_priority(
        deadline=payload.deadline,
        importance=payload.importance,
        estimated_minutes=payload.estimated_minutes,
        progress=payload.progress,
        dependency_count=payload.dependency_count,
    )
    task = payload.model_dump()
    task.update({
        "id": str(uuid4()),
        "priority_score": priority["score"],
        "priority_label": priority["label"],
        "priority_reason": priority["reason"],
        "status": "pending",
    })
    _TASKS.append(task)
    return {"task": task}


@router.post("/score")
def score_task(payload: TaskCreate):
    return calculate_priority(
        deadline=payload.deadline,
        importance=payload.importance,
        estimated_minutes=payload.estimated_minutes,
        progress=payload.progress,
        dependency_count=payload.dependency_count,
    )
