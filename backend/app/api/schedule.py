from datetime import datetime

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, Field, field_validator

from app.core.security import AuthContext, get_auth_context
from app.api.tasks import list_user_tasks
from app.services.replanning_service import replan
from app.services.scheduling_service import schedule_tasks

router = APIRouter()


class ScheduleRequest(BaseModel):
    start_at: datetime
    available_minutes: int = Field(ge=1, le=1440)

    @field_validator("start_at")
    @classmethod
    def start_must_include_timezone(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("start_at must include a timezone")
        return value


class ReplanRequest(ScheduleRequest):
    previous_schedule_ids: list[str] = Field(default_factory=list, max_length=200)


@router.get("/")
def get_schedule():
    return {
        "schedule": [],
        "unscheduled_tasks": [],
        "next_best_action": None,
        "message": "Generate a schedule with POST /api/schedule/generate.",
    }


@router.post("/generate")
def generate_schedule(
    payload: ScheduleRequest,
    auth: AuthContext = Depends(get_auth_context),
):
    result = schedule_tasks(
        tasks=list_user_tasks(auth),
        start=payload.start_at,
        available_minutes=payload.available_minutes,
    )
    schedule = result["schedule"]
    return {
        **result,
        "next_best_action": schedule[0] if schedule else None,
        "available_minutes": payload.available_minutes,
        "scheduled_minutes": sum(int(task["estimated_minutes"]) for task in schedule),
    }


@router.post("/replan")
def replan_schedule(
    payload: ReplanRequest,
    auth: AuthContext = Depends(get_auth_context),
):
    result = replan(
        tasks=list_user_tasks(auth),
        start=payload.start_at,
        available_minutes=payload.available_minutes,
        previous_schedule_ids=payload.previous_schedule_ids,
    )
    schedule = result["schedule"]
    return {
        **result,
        "next_best_action": schedule[0] if schedule else None,
        "available_minutes": payload.available_minutes,
        "scheduled_minutes": sum(int(task["estimated_minutes"]) for task in schedule),
    }


@router.get("/next-action")
def get_next_action(
    available_minutes: int = Query(default=60, ge=1, le=1440),
    auth: AuthContext = Depends(get_auth_context),
):
    now = datetime.now().astimezone()
    result = schedule_tasks(
        tasks=list_user_tasks(auth),
        start=now,
        available_minutes=available_minutes,
    )
    task = result["schedule"][0] if result["schedule"] else None
    return {
        "next_best_action": task,
        "reason": (
            task.get("priority_reason", "Selected using priority and deadline.")
            if task else "No unfinished task fits the available time."
        ),
        "available_minutes": available_minutes,
    }
