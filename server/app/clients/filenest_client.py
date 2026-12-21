"""Client for refer/bezs-filenest/backend (FileNest object storage API on port 8003)."""
from __future__ import annotations

from typing import Any

import httpx

from app.config import settings


class FileNestClient:
    def __init__(self, base_url: str | None = None, project_id: str | None = None) -> None:
        self.base_url = (base_url or settings.filenest_url).rstrip("/")
        self.project_id = project_id or settings.filenest_project_id

    async def health(self) -> dict[str, Any]:
        try:
            async with httpx.AsyncClient(timeout=2.0) as client:
                resp = await client.get(f"{self.base_url}/health")
                return {"reachable": resp.status_code == 200, "status_code": resp.status_code}
        except Exception as exc:
            return {"reachable": False, "error": str(exc)}

    async def init_and_upload(
        self,
        *,
        filename: str,
        content_type: str,
        content: bytes,
        token: str | None = None,
    ) -> dict[str, Any] | None:
        """
        Initiate upload via POST /v1/projects/{project_id}/files/upload,
        PUT bytes to presigned URL, and confirm upload.
        """
        headers: dict[str, str] = {}
        auth_token = token or settings.service_bearer_token
        if auth_token:
            headers["Authorization"] = f"Bearer {auth_token}"

        try:
            async with httpx.AsyncClient(timeout=settings.http_timeout_seconds) as client:
                init_resp = await client.post(
                    f"{self.base_url}/v1/projects/{self.project_id}/files/upload",
                    headers=headers,
                    json={
                        "filename": filename,
                        "content_type": content_type,
                        "size_bytes": len(content),
                    },
                )
                if init_resp.status_code not in (200, 201):
                    return None
                data = init_resp.json()
                upload_url = data.get("upload_url")
                file_id = data.get("file_id")
                if upload_url:
                    await client.put(
                        upload_url,
                        content=content,
                        headers={"Content-Type": content_type},
                    )
                if file_id:
                    await client.post(
                        f"{self.base_url}/v1/projects/{self.project_id}/files/{file_id}/confirm",
                        headers=headers,
                    )
                return {
                    "file_id": file_id,
                    "url": f"{self.base_url}/v1/projects/{self.project_id}/files/{file_id}/download",
                    "storage": "filenest",
                }
        except Exception:
            return None


filenest_client = FileNestClient()
