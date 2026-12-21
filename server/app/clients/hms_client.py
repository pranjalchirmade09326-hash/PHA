"""Client for refer/bezs-hms (drgodly clinician/telemedicine platform on port 4000)."""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings


class HmsClient:
    def __init__(self, base_url: str | None = None) -> None:
        self.base_url = (base_url or settings.hms_url).rstrip("/")

    async def health(self) -> dict[str, Any]:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(self.base_url)
                return {"reachable": resp.status_code < 500, "status_code": resp.status_code}
        except Exception as exc:
            return {"reachable": False, "error": str(exc)}


hms_client = HmsClient()
