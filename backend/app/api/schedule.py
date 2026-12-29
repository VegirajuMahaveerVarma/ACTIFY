from datetime import datetime
from fastapi import APIRouter
from pydantic import BaseModel, Field, field_validator

from app.api.tasks import _TASKS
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


@router.get("/")
def get_schedule():
    return {"schedule": [], "next_best_action": None}


@router.post("/generate")
def generate_schedule(payload: ScheduleRequest):
    result = schedule_tasks(
        tasks=_TASKS,
        start=payload.start_at,
        available_minutes=payload.available_minutes,
    )
    schedule = result["schedule"]
    return {
        **result,
        "next_best_action": schedule[0] if schedule else None,
        "available_minutes": payload.available_minutes,
        "scheduled_minutes": sum(
            int(task["estimated_minutes"]) for task in schedule
        ),
    }
