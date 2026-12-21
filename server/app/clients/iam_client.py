"""Client for refer/bezs-iam (BetterAuth IAM server on port 5001)."""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings


class IamClient:
    def __init__(self, base_url: str | None = None) -> None:
        self.base_url = (base_url or settings.iam_url).rstrip("/")

    async def health(self) -> dict[str, Any]:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(f"{self.base_url}/api/auth/ok")
                return {"reachable": resp.status_code < 500, "status_code": resp.status_code}
        except Exception as exc:
            return {"reachable": False, "error": str(exc)}

    async def sign_in_email(self, email: str, password: str) -> dict[str, Any] | None:
        """Attempt sign-in against bezs-iam BetterAuth email endpoint."""
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.post(
                    f"{self.base_url}/api/auth/sign-in/email",
                    json={"email": email, "password": password},
                )
                if resp.status_code == 200:
                    return resp.json()
        except Exception:
            return None
        return None

    async def sign_up_email(self, name: str, email: str, password: str) -> dict[str, Any] | None:
        """Attempt sign-up against bezs-iam BetterAuth email endpoint."""
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.post(
                    f"{self.base_url}/api/auth/sign-up/email",
                    json={"name": name, "email": email, "password": password},
                )
                if resp.status_code in (200, 201):
                    return resp.json()
        except Exception:
            return None
        return None

    async def get_session(self, bearer_token: str) -> dict[str, Any] | None:
        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                resp = await client.get(
                    f"{self.base_url}/api/auth/get-session",
                    headers={"Authorization": f"Bearer {bearer_token}"},
                )
                if resp.status_code == 200:
                    return resp.json()
        except Exception:
            return None
        return None


iam_client = IamClient()
