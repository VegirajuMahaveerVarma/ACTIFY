import httpx
from fastapi import HTTPException

from app.core.config import settings
from app.core.security import AuthContext


class SupabaseTaskRepository:
    """User-scoped PostgREST repository; RLS remains the final authorization layer."""

    def __init__(self, auth: AuthContext) -> None:
        if not settings.supabase_enabled or not auth.access_token:
            raise RuntimeError("A verified Supabase user session is required.")
        self.auth = auth

    def _request(self, method: str, *, params=None, payload=None) -> list[dict]:
        headers = {
            "apikey": settings.supabase_key,
            "Authorization": f"Bearer {self.auth.access_token}",
            "Content-Type": "application/json",
        }
        if method in {"POST", "PATCH", "DELETE"}:
            headers["Prefer"] = "return=representation"
        try:
            response = httpx.request(
                method,
                f"{settings.supabase_url}/rest/v1/tasks",
                headers=headers,
                params=params,
                json=payload,
                timeout=15.0,
            )
        except httpx.HTTPError as exc:
            raise HTTPException(
                status_code=503,
                detail="Task storage is temporarily unavailable.",
            ) from exc

        if response.status_code >= 400:
            raise HTTPException(
                status_code=502,
                detail="Task storage rejected the operation. Check database migrations and policies.",
            )
        if not response.content:
            return []
        try:
            data = response.json()
        except ValueError as exc:
            raise HTTPException(status_code=502, detail="Invalid task storage response.") from exc
        return data if isinstance(data, list) else []

    @staticmethod
    def _to_api(row: dict) -> dict:
        task = dict(row)
        task["priority_label"] = task.get("priority", "medium")
        task.pop("user_id", None)
        return task

    def list_tasks(self) -> list[dict]:
        rows = self._request(
            "GET",
            params={
                "select": "*",
                "user_id": f"eq.{self.auth.user_id}",
                "order": "created_at.asc",
            },
        )
        return [self._to_api(row) for row in rows]

    def create_task(self, task: dict) -> dict:
        columns = {
            "title", "description", "deadline", "priority", "priority_score",
            "priority_reason", "status", "estimated_minutes", "category", "source",
            "importance", "progress", "dependency_count",
        }
        row = {key: value for key, value in task.items() if key in columns}
        row["priority"] = task.get("priority_label", task.get("priority", "medium"))
        row["user_id"] = self.auth.user_id
        rows = self._request("POST", payload=row)
        if not rows:
            raise HTTPException(status_code=502, detail="Task storage returned no created task.")
        return self._to_api(rows[0])

    def get_task(self, task_id: str) -> dict | None:
        rows = self._request(
            "GET",
            params={
                "select": "*",
                "id": f"eq.{task_id}",
                "user_id": f"eq.{self.auth.user_id}",
                "limit": "1",
            },
        )
        return self._to_api(rows[0]) if rows else None

    def update_task(self, task_id: str, task: dict) -> dict:
        columns = {
            "title", "description", "deadline", "priority", "priority_score",
            "priority_reason", "status", "estimated_minutes", "category", "source",
            "importance", "progress", "dependency_count",
        }
        row = {key: value for key, value in task.items() if key in columns}
        row["priority"] = task.get("priority_label", task.get("priority", "medium"))
        rows = self._request(
            "PATCH",
            params={
                "id": f"eq.{task_id}",
                "user_id": f"eq.{self.auth.user_id}",
            },
            payload=row,
        )
        if not rows:
            raise HTTPException(status_code=404, detail="Task not found.")
        return self._to_api(rows[0])

    def delete_task(self, task_id: str) -> bool:
        rows = self._request(
            "DELETE",
            params={
                "id": f"eq.{task_id}",
                "user_id": f"eq.{self.auth.user_id}",
                "select": "id",
            },
        )
        return bool(rows)
