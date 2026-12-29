import os
from dataclasses import dataclass

from dotenv import load_dotenv

# Load backend/.env for local development. Production should inject env vars.
load_dotenv()


@dataclass(frozen=True)
class Settings:
    gemini_api_key: str = os.getenv("GEMINI_API_KEY", "")
    gemini_model: str = os.getenv("GEMINI_MODEL", "gemini-2.5-flash")
    supabase_url: str = os.getenv("SUPABASE_URL", "").rstrip("/")
    # Use the Supabase publishable/anon key. Never put a service-role key in the app.
    supabase_key: str = os.getenv("SUPABASE_ANON_KEY", os.getenv("SUPABASE_KEY", ""))
    environment: str = os.getenv("ACTIFY_ENV", "development").lower()

    @property
    def supabase_enabled(self) -> bool:
        return bool(self.supabase_url and self.supabase_key)


settings = Settings()
