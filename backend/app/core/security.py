from dataclasses import dataclass

import httpx
from fastapi import Header, HTTPException

from app.core.config import settings


@dataclass(frozen=True)
class AuthContext:
    user_id: str
    access_token: str | None = None


def get_auth_context(
    authorization: str | None = Header(default=None),
) -> AuthContext:
    """Validate Supabase access tokens; allow a local-only identity in dev mode."""
    if not settings.supabase_enabled:
        if settings.environment == "production":
            raise HTTPException(
                status_code=503,
                detail="Supabase authentication is not configured.",
            )
        return AuthContext(user_id="local-development")

    if not authorization or not authorization.lower().startswith("bearer "):
        raise HTTPException(status_code=401, detail="Bearer access token required.")

    token = authorization.split(" ", 1)[1].strip()
    if not token:
        raise HTTPException(status_code=401, detail="Bearer access token required.")

    try:
        response = httpx.get(
            f"{settings.supabase_url}/auth/v1/user",
            headers={
                "apikey": settings.supabase_key,
                "Authorization": f"Bearer {token}",
            },
            timeout=10.0,
        )
    except httpx.HTTPError as exc:
        raise HTTPException(
            status_code=503,
            detail="Authentication provider is temporarily unavailable.",
        ) from exc

    if response.status_code != 200:
        raise HTTPException(status_code=401, detail="Invalid or expired access token.")

    try:
        user_id = response.json()["id"]
    except (ValueError, KeyError, TypeError) as exc:
        raise HTTPException(status_code=401, detail="Invalid authentication response.") from exc

    return AuthContext(user_id=str(user_id), access_token=token)
